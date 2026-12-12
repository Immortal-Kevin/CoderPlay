using LibreHardwareMonitor.Hardware;
using System.Diagnostics;
using System.Security.Principal;
using System.Text;

static class Program {
    [STAThread]
    static void Main(string[] args){
        ApplicationConfiguration.Initialize();
        if(args.Contains("--power-test")){
            Console.WriteLine(string.Join(", ",Topology.Read()));
            Console.WriteLine(PowerMode.Probe());
            if(args.Contains("--inactive-plan"))new PowerMode().TestInactive();
            if(PowerMode.Adjust(20,60,5)!=20 || PowerMode.Adjust(100,1,50)!=100 || PowerMode.Adjust(80,30,15)!=70 || PowerMode.Adjust(50,10,15)!=55)throw new Exception();
            using var panel=new PowerPanel(new PowerMode(),()=>18f);
            panel.Opacity=0;panel.Show();Application.DoEvents();
            Console.WriteLine($"outside={panel.Controls.Cast<Control>().Count(c=>!panel.ClientRectangle.Contains(c.Bounds))}");
            Console.WriteLine($"dpi={panel.DeviceDpi} size={panel.ClientSize}");
            foreach(Control c in panel.Controls.Cast<Control>().Concat(panel.Controls.OfType<FlowLayoutPanel>().Single().Controls.Cast<Control>())){
                if(c is Label or Button && c.Text!=""){
                    var size=TextRenderer.MeasureText(c.Text,c.Font);
                    if(size.Width>c.Width || size.Height>c.Height)Console.WriteLine($"clip {c.Text} {size} {c.Size}");
                }
            }
            using var overlay=new PowerFloat(()=>{},()=>{});
            var compact=overlay.Height;
            overlay.Display("12 W","32 W","活跃上限 100%  ·  节能  ·  目标 50 W");
            var badge=overlay.Controls.OfType<Label>().Single(l=>l.Text.Contains("目标"));
            if(overlay.Height<=compact || !overlay.ClientRectangle.Contains(badge.Bounds) || TextRenderer.MeasureText(badge.Text,badge.Font).Width>badge.Width)throw new Exception("badge clipped");
            overlay.Display("12 W","32 W","");
            if(overlay.Height!=compact)throw new Exception("badge collapse");
            panel.Close();return;
        }
        if(args.Contains("--test")){
            var reader=new Reader();
            try {
                reader.Sample();
                Thread.Sleep(1200);
                Console.WriteLine(string.Join(", ",reader.Sample().Select(x=>x?.ToString()??"--")));
                Console.WriteLine(reader.Report);
            } finally { reader.Close(); }
            return;
        }
        if(args.Contains("--resize-test")){
            using var window=new Dashboard();
            window.Opacity=0;
            window.Shown+=async (_,_)=>{
            await Task.Delay(300);
            foreach(var size in new[]{new Size(440,400),new Size(1500,1000),new Size(1000,850)}){
                window.Size=size;
                var controls=window.Controls.Cast<Control>().ToArray();
                Console.WriteLine($"{window.ClientSize} min={window.MinimumSize} outside={controls.Count(c=>!window.ClientRectangle.Contains(c.Bounds))} overlaps={controls.Count(c=>controls.Any(b=>b!=c && b.Bounds.IntersectsWith(c.Bounds)))}");
            }

            var initial=window.Bounds;
            window.WindowState=FormWindowState.Minimized;await Task.Delay(400);
            Console.WriteLine($"float={window.floating?.Visible} pinned={window.floating?.TopMost} background={window.floating?.Owner?.Opacity} foreground={window.floating?.Opacity} aligned={window.floating?.Owner?.Bounds==window.floating?.Bounds} main={window.Visible}");
            window.floating!.RestoreButton.PerformClick();await Task.Delay(400);
            Console.WriteLine($"{initial} {window.Bounds} {window.Visible} {window.WindowState} restored={window.Visible && !window.floating.Visible && initial==window.Bounds}");
            window.WindowState=FormWindowState.Minimized;await Task.Delay(400);
            window.floating.ExitButton.PerformClick();await Task.Delay(400);
            Console.WriteLine($"hidden={!window.floating.Visible}");
            await Task.Delay(2000);Application.ExitThread();
            };
            Application.Run(window);
            Console.WriteLine($"exited={window.IsDisposed}");
            return;
        }
        Application.Run(new Dashboard());
    }
}

class Reader {
    readonly Computer pc=new(){IsCpuEnabled=true,IsGpuEnabled=true,IsMotherboardEnabled=true,IsBatteryEnabled=true};
    bool open;
    public string Report="";
    public string TotalSource="";
    public void Close()=>pc.Close();
    public float?[] Sample(){
        if(!open){ pc.Open(); open=true; }
        var log=new StringBuilder();
        var data=new List<(string device,string name,float value)>();
        void Poll(IHardware h){
            log.AppendLine(h.Name);
            try{
                h.Update();
                foreach(var s in h.Sensors.Where(s=>s.SensorType==SensorType.Power ||
                    (s.SensorType==SensorType.Temperature && s.Name.Contains("Package")))){
                    log.AppendLine($"   {s.Name}   {s.Value:0.00}   {s.SensorType}");
                    if(s.Value is float v && float.IsFinite(v) && v>=0)
                        data.Add((h.HardwareType.ToString(),s.Name+(s.SensorType==SensorType.Temperature?" Temperature":""),v));
                }
            } catch(Exception e){log.AppendLine(e.Message);}
            foreach(var child in h.SubHardware) Poll(child);
        }
        foreach(var h in pc.Hardware) Poll(h);
        Report=log.ToString();
        float? Find(string type, params string[] names){
            foreach(var name in names)
                foreach(var d in data)
                    if(d.device.StartsWith(type) && d.name.Equals(name,StringComparison.OrdinalIgnoreCase))return d.value;
            return null;
        }
        var system=Find("", "System Power","Total System Power","System Total Power");
        bool offline=System.Windows.Forms.SystemInformation.PowerStatus.PowerLineStatus==PowerLineStatus.Offline;
        TotalSource=system!=null?"系统传感器":offline?"电池放电功率":"接电时缺少系统功率读数";
        return [
            system??(offline?Find("Battery","Discharge Rate"):null),
            Find("Cpu","CPU Package"),
            Find("Gpu","GPU Package","GPU Power","GPU Board Power","GPU Total Board Power","GPU Core")??Find("Cpu","CPU Graphics","GPU Graphics","GPU Cores"),
            Find("","Motherboard","Motherboard Power","Mainboard Power"),
            Find("Cpu","CPU Package Temperature")
        ];
    }
}

class Dashboard:Form {
    readonly PowerMode mode=new();
    readonly Reader reader=new();
    readonly bool admin=new WindowsPrincipal(WindowsIdentity.GetCurrent()).IsInRole(WindowsBuiltInRole.Administrator);
    readonly float?[] peak=new float?[5];
    float?[] current=new float?[5];
    readonly Label[] live=new Label[5],max=new Label[5];
    readonly Label status,source;
    readonly CancellationTokenSource stop=new();
    bool finished;
    static Color Ink(string hex)=>ColorTranslator.FromHtml("#"+hex);
    Label AddText(string value,int x,int y,int w,int size,string color,bool right=false){
        var l=new Label{Text=value,Bounds=new Rectangle(x,y,w,36),AutoSize=false,
            Font=new Font("Microsoft YaHei UI",size,FontStyle.Regular,GraphicsUnit.Pixel),
            ForeColor=Ink(color),TextAlign=right?ContentAlignment.MiddleRight:ContentAlignment.MiddleLeft};
        Controls.Add(l);return l;
    }
    void ActionButton(string title,int x,int width,Action action){
        var b=new Button{Text=title,Bounds=new Rectangle(x,412,width,36),FlatStyle=FlatStyle.Flat,
            BackColor=Ink("213143"),ForeColor=Color.White,Font=new Font("Microsoft YaHei UI",9)};
        b.FlatAppearance.BorderSize=0;
        b.Click+=(_,_)=>action();Controls.Add(b);
    }
    public Dashboard(){
        AutoScaleMode=AutoScaleMode.None;

        ClientSize=new Size(510,470);BackColor=Ink("101923");
        Text="功耗监测  ·  PowerWatch";FormBorderStyle=FormBorderStyle.Sizable;
        MaximizeBox=true;DoubleBuffered=true;StartPosition=FormStartPosition.CenterScreen;
        AddText("功耗监测",24,16,170,24,"F4F8FF");
        status=AddText("正在连接传感器…",200,16,282,13,"68E5C0",true);
        AddText("监测项目",26,65,160,14,"9DAFC4");
        AddText("实时",190,65,132,14,"9DAFC4",true);
        AddText("本次最高",340,65,142,14,"9DAFC4",true);
        string[] titles=["整机总功耗","CPU 封装功耗","GPU 功耗","主板功耗","CPU 封装温度"];
        for(int i=0;i<5;i++){
            int y=105+47*i;
            AddText(titles[i],26,y,164,16,"E0E8F3");
            live[i]=AddText("—",190,y,132,20,i==4?"FFBC79":"68E5C0",true);
            max[i]=AddText("—",340,y,142,19,"D1DCED",true);
        }
        source=AddText("",26,333,460,13,"A8BCD1");
        var controlButton=new Button{Text="核心与功耗",Bounds=new(26,371,456,34),FlatStyle=FlatStyle.Flat,BackColor=Ink("213143"),ForeColor=Ink("68E5C0")};
        controlButton.FlatAppearance.BorderSize=0;
        controlButton.Click+=(_,_)=>{using var panel=new PowerPanel(mode,()=>current[0]);panel.ShowDialog(this);};
        Controls.Add(controlButton);
        ActionButton("重置最高",26,100,()=>{Array.Copy(current,peak,5);Render();});
        ActionButton("传感器详情",137,109,()=>MessageBox.Show(this,reader.Report,"传感器详情"));
        var pin=new CheckBox{Text="置顶",Bounds=new Rectangle(263,412,70,36),ForeColor=Color.White};
        pin.CheckedChanged+=(_,_)=>TopMost=pin.Checked;Controls.Add(pin);
        if(!admin)ActionButton("以管理员身份重启",337,146,()=>{
            try{ Process.Start(new ProcessStartInfo(Environment.ProcessPath!){UseShellExecute=true,Verb="runas"});Close();}
            catch(Exception e){ MessageBox.Show(e.Message); }
        });
        else AddText("管理员模式",340,412,142,14,"68E5C0",true);
        EnableResize();
        Resize+=(_,_)=>SwitchMode();
        FormClosed+=(_,_)=>floating?.Dispose();
        Shown+=async (_,_)=>await Run();
        FormClosing+=(_,e)=>{if(!finished){e.Cancel=true;floating?.Hide();Hide();stop.Cancel();}};
    }
    internal PowerFloat? floating;
    FormWindowState previous=FormWindowState.Normal;
    void SwitchMode(){
        if(WindowState!=FormWindowState.Minimized){previous=WindowState;return;}
        BeginInvoke(()=>{
            if(stop.IsCancellationRequested || WindowState!=FormWindowState.Minimized)return;
            if(floating==null){
                floating=new PowerFloat(()=>{
                    floating!.Hide();
                    var target=previous;
                    Show();WindowState=target;Activate();
                },()=>{if(!stop.IsCancellationRequested)Close();});
                var area=Screen.FromRectangle(RestoreBounds).WorkingArea;
                floating.Location=new Point(area.Right-floating.Width-20,area.Top+20);
            }
            Hide();
            floating.Display(live[0].Text,max[0].Text,mode.Badge);
            floating.Show();
        });
    }
    void EnableResize(){
        var original=Controls.Cast<Control>().Select(c=>(control:c,rect:c.Bounds,font:c.Font)).ToArray();

        void Arrange(){
            if(WindowState==FormWindowState.Minimized)return;
            float x=ClientSize.Width/510f,y=ClientSize.Height/470f;
            float scale=Math.Min(x,y);
            SuspendLayout();
            foreach(var (c,r,f) in original){
                c.Bounds=new Rectangle((int)Math.Round(r.X*x),(int)Math.Round(r.Y*y),
                    (int)Math.Round(r.Width*x),(int)Math.Round(r.Height*y));
                float size=f.Size*(f.Unit==GraphicsUnit.Pixel?scale:scale/(DeviceDpi/96f));
                if(Math.Abs(c.Font.Size-size)<0.05f)continue;
                var old=c.Font;
                c.Font=new Font(f.FontFamily,size,f.Style,f.Unit);
                if(!ReferenceEquals(old,f))old.Dispose();
            }
            ResumeLayout();
        }
        Load+=(_,_)=>{
            float dpi=DeviceDpi/96f;
            MinimumSize=SizeFromClientSize(new Size((int)(440*dpi),(int)(400*dpi)));
            ClientSize=new Size((int)(510*dpi),(int)(470*dpi));
            ClientSizeChanged+=(_,_)=>Arrange();
            Arrange();
        };
    }
    void Render(){
        for(int i=0;i<5;i++){
            string Format(float? v)=>v==null?"—":i==4?$"{v:0.#} °C":$"{v:0.00} W";
            live[i].Text=Format(current[i]);max[i].Text=Format(peak[i]);
            if(i==0 && floating is {Visible:true})floating.Display(live[0].Text,max[0].Text,mode.Badge);
        }
    }
    async Task Run(){
        try{
            while(!stop.IsCancellationRequested){
                try{
                    current=await Task.Run(reader.Sample);
                    for(int i=0;i<5;i++)if(current[i] is float v && v>(peak[i]??-1))peak[i]=v;
                    status.Text=$"●  {DateTime.Now:HH:mm:ss}    每秒刷新";
                    source.Text="整机  ·  "+reader.TotalSource+(!admin?"    |    部分传感器需管理员权限":"");
                } catch(Exception e){current=new float?[5];status.Text="读取失败，正在重试";source.Text=e.Message;}
                mode.Sample(current[0]);
                if(mode.Running || mode.Error!="")source.Text=mode.Status;
                Render();
                await Task.Delay(1000,stop.Token);
            }
        } catch(OperationCanceledException){}
        finally{mode.Restore();if(mode.Error!="")MessageBox.Show(mode.Error);try{await Task.Run(reader.Close);}finally{finished=true;Close();}}
    }
}
