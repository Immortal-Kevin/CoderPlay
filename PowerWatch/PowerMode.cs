using System.Runtime.InteropServices;
using System.ComponentModel;
using Microsoft.Win32;

static class Topology {
    [DllImport("kernel32",SetLastError=true)]
    static extern bool GetSystemCpuSetInformation(byte[] data,int size,out int length,IntPtr process,int flags);
    public static string[] Read(){
        var data=new byte[65536];
        if(!GetSystemCpuSetInformation(data,data.Length,out int n,0,0))throw new Win32Exception();
        var cores=new Dictionary<(ushort,byte),(byte rank,byte cache)>();
        for(int i=0;i<n;i+=BitConverter.ToInt32(data,i)){
            if(BitConverter.ToInt32(data,i+4)!=0)continue;
            cores[(BitConverter.ToUInt16(data,i+12),data[i+15])]=(data[i+18],data[i+16]);
        }
        var model=Registry.GetValue(@"HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0","ProcessorNameString","") as string;
        var ranks=cores.Values.Select(c=>c.rank).Distinct().Order().ToArray();
        var high=cores.Values.Where(c=>c.rank==1).ToArray();
        // On 358H the four LP-E cores have a separate last-level cache.
        bool known=model?.Contains("358H")==true && cores.Count==16 && ranks.SequenceEqual(new byte[]{0,1})
            && high.Length==4 && high.All(c=>c.cache==high[0].cache)
            && cores.Values.Count(c=>c.cache!=high[0].cache)==4;
        return cores.Select(pair=>{
            var c=pair.Value;
            var type=known ? (c.rank==1?"P":c.cache==high[0].cache?"E":"LP-E")
                : model?.Contains("Intel")==true && ranks.Length==2 ? (c.rank==ranks[1]?"P":"E 系")
                : $"级别 {c.rank}";
            return $"{type}  {pair.Key.Item2}";
        }).ToArray();
    }
}

sealed class PowerMode {
    const string Lib="powrprof.dll";
    [DllImport(Lib)] static extern uint PowerGetActiveScheme(IntPtr root,out IntPtr ptr);
    [DllImport(Lib)] static extern uint PowerDuplicateScheme(IntPtr root,in Guid original,out IntPtr ptr);
    [DllImport(Lib)] static extern uint PowerSetActiveScheme(IntPtr root,in Guid plan);
    [DllImport(Lib)] static extern uint PowerDeleteScheme(IntPtr root,in Guid plan);
    [DllImport(Lib)] static extern uint PowerWriteACValueIndex(IntPtr root,in Guid plan,in Guid group,in Guid key,uint value);
    [DllImport(Lib)] static extern uint PowerWriteDCValueIndex(IntPtr root,in Guid plan,in Guid group,in Guid key,uint value);
    [DllImport(Lib)] static extern uint PowerReadACValueIndex(IntPtr root,in Guid plan,in Guid group,in Guid key,out uint value);
    [DllImport(Lib)] static extern uint PowerReadDCValueIndex(IntPtr root,in Guid plan,in Guid group,in Guid key,out uint value);
    [DllImport("kernel32")] static extern IntPtr LocalFree(IntPtr p);
    static readonly Guid cpu=new("54533251-82be-4824-96c1-47b60b740d00");
    static readonly Guid[] min=Keys("0cc5b647-c1df-4637-891a-dec35c31858","34");
    static readonly Guid[] max=Keys("ea062031-0e34-4ff1-9b6d-eb105933402","89");
    static readonly Guid[] speed=Keys("bc5038f7-23e0-4960-96da-33abaf5935e","cde");
    static Guid[] Keys(string prefix,string suffix)=>suffix.Select(x=>new Guid(prefix+x)).ToArray();
    static void Check(uint code){if(code!=0)throw new Win32Exception((int)code);}
    static Guid Take(IntPtr p){try{return Marshal.PtrToStructure<Guid>(p);}finally{LocalFree(p);}}
    static Guid Active(){Check(PowerGetActiveScheme(0,out var p));return Take(p);}
    Guid original,plan;
    public int? Target {get;private set;}
    public int Limit {get;private set;}=100;
    public int? Parking {get;private set;}
    public bool Eco {get;private set;}
    public string Error="";
    int missing,samples;
    float sum;
    public bool Running=>plan!=Guid.Empty;
    public string Badge=>Error!=""?"电源控制异常 · 还原查看":!Running?"":string.Join("  ·  ",new[]{
        Parking is int p?$"活跃上限 {p}%":null,Eco?"节能":null,
        Target is int w?$"目标 {w} W":null
    }.Where(s=>s!=null));
    public string Status=>Error!=""?Error:!Running?"使用系统电源计划":string.Join("   ·   ",new[]{
        Parking is int p?$"活跃上限 {p}%":null,Eco?"节能已开":null,
        Target is int w?$"整机目标 {w} W / CPU 上限 {Limit}%"+(Limit==20?"（已到下限）":""):null
    }.Where(x=>x!=null));
    static uint Read(Guid id,Guid key,bool dc){
        uint value;
        Check(dc?PowerReadDCValueIndex(0,id,cpu,key,out value):PowerReadACValueIndex(0,id,cpu,key,out value));
        return value;
    }
    public static string Probe()=>string.Join(",",min.Concat(max).Concat(speed).Select(k=>$"{Read(Active(),k,false)}/{Read(Active(),k,true)}"));
    void Write(Guid key,int value,bool dc){
        Check(dc?PowerWriteDCValueIndex(0,plan,cpu,key,(uint)value):PowerWriteACValueIndex(0,plan,cpu,key,(uint)value));
        if(Read(plan,key,dc)!=value)throw new InvalidOperationException("系统未接受设置");
    }
    [DllImport(Lib)] static extern uint PowerWriteFriendlyName(IntPtr root,in Guid plan,IntPtr group,IntPtr key,byte[] name,uint length);
    void CopyPlan(){
        original=Active();
        Check(PowerDuplicateScheme(0,original,out var p));
        plan=Take(p);
        var name=System.Text.Encoding.Unicode.GetBytes("PowerWatch · 临时计划\0");
        Check(PowerWriteFriendlyName(0,plan,0,0,name,(uint)name.Length));
    }
    internal void TestInactive(){
        try{
            CopyPlan();
            SetParking(40);
            SaveEnergy();
            SetLimit(60);
            if(Active()!=original)throw new InvalidOperationException();
        }finally{Restore();}
        if(Error!="")throw new InvalidOperationException(Error);
    }
    void Change(Action update){
        try{
            if(!Running){
                CopyPlan();
            }else if(Active()!=plan)throw new InvalidOperationException("系统已切换计划");
            update();
            var active=Active();
            if(active!=plan && active!=original)throw new InvalidOperationException("电源计划已改变");
            Check(PowerSetActiveScheme(0,plan));
            if(Active()!=plan)throw new InvalidOperationException("临时计划未生效");
            Error="";
        }catch(Exception e){Restore();Error="设置失败："+e.Message+" "+Error;}
    }
    public void Park(int percent)=>Change(()=>SetParking(percent));
    void SetParking(int percent){
        foreach(bool dc in new[]{true,false})
            for(int i=0;i<max.Length;i++){
                Write(min[i],Math.Min(percent,(int)Read(original,min[i],dc)),dc);
                Write(max[i],percent,dc);
            }
        Parking=percent;
    }
    void SaveEnergy(){
        foreach(bool dc in new[]{true,false}){
            Write(new("93b8b6dc-0698-4d1c-9ee4-0644e900c85d"),4,dc);
            Write(new("bae08b81-2d5e-4688-ad6a-13243356654b"),4,dc);
            Write(new("be337238-0d82-4146-a960-4f3749d470c7"),0,dc);
        }
        Eco=true;
    }
    public void Save()=>Change(SaveEnergy);
    public void Budget(int watts)=>Change(()=>{
        SaveEnergy();
        Target=watts; missing=samples=0; sum=0;
    });
    internal static int Adjust(int limit,float mean,int target)=>
        Math.Clamp(limit+(mean>target+0.5f?-10:mean<target-1?5:0),20,100);
    void SetLimit(int next){
        foreach(var key in speed)
            foreach(bool dc in new[]{true,false})
                Write(key,Math.Min(next,(int)Read(original,key,dc)),dc);
        Limit=next;
    }
    public void Sample(float? watts){
        if(!Running || Error!="")return;
        try{
            if(Active()!=plan){Restore();Error="计划已切换，停止控制。"+Error;return;}
            if(Target is not int target)return;
            if(watts is not >0 || !float.IsFinite(watts.Value)){
                if(++missing>=5){Restore();Error="整机读数中断，停止控制。"+Error;}
                return;
            }
            missing=0;
            sum+=watts.Value;
            if(++samples<4)return;
            int next=Adjust(Limit,sum/samples,target);
            samples=0;sum=0;
            if(next==Limit)return;
            Change(()=>SetLimit(next));
        }catch(Exception e){Restore();Error=e.Message+" "+Error;}
    }
    public void Restore(){
        try{
            if(Running){
                if(Active()==plan)Check(PowerSetActiveScheme(0,original));
                Check(PowerDeleteScheme(0,plan));
            }
            plan=Guid.Empty; Target=Parking=null; Eco=false; Limit=100; Error="";
        }catch(Exception e){Error="恢复失败："+e.Message;}
    }
}
