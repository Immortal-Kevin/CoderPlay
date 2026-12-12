sealed class PowerPanel:Form {
    readonly PowerMode mode;
    readonly Func<float?> read;
    readonly Label state,measurement;
    readonly Button start;
    readonly System.Windows.Forms.Timer timer=new(){Interval=700};
    public PowerPanel(PowerMode mode,Func<float?> read){
        SuspendLayout();
        this.mode=mode;this.read=read;
        Text="核心与功耗  ·  PowerWatch";
        BackColor=Color.FromArgb(16,25,35); ForeColor=Color.White;
        Font=new Font("Microsoft YaHei UI",9);
        AutoScaleDimensions=new SizeF(96,96);
        AutoScaleMode=AutoScaleMode.Dpi;
        ClientSize=new(500,538);FormBorderStyle=FormBorderStyle.FixedDialog;
        MaximizeBox=MinimizeBox=false;StartPosition=FormStartPosition.CenterParent;
        Label Line(string s,int y,int width=454,int x=22){
            var l=new Label{Text=s,Bounds=new(x,y,width,28),TextAlign=ContentAlignment.MiddleLeft};
            Controls.Add(l);return l;
        }
        Button Act(string s,int x,int y,int width,Action action){
            var b=new Button{Text=s,Bounds=new(x,y,width,34),FlatStyle=FlatStyle.Flat,BackColor=Color.FromArgb(33,55,74)};
            b.FlatAppearance.BorderSize=0;
            b.Click+=(_,_)=>{action();RefreshState();};Controls.Add(b);return b;
        }
        Line("物理核心   /   P 性能核    E 能效核    LP-E 低功耗能效核",10);
        var grid=new FlowLayoutPanel{Bounds=new(20,44,460,136),AutoScroll=true};
        Controls.Add(grid);
        try{
            foreach(var name in Topology.Read()){
                var color=name.StartsWith("LP-E")?Color.FromArgb(26,88,80):name.StartsWith("P")?Color.FromArgb(59,67,120):Color.FromArgb(32,65,91);
                grid.Controls.Add(new Label{Text=name,Size=new(70,29),Margin=new(2),BackColor=color,TextAlign=ContentAlignment.MiddleCenter});
            }
        }catch(Exception e){grid.Controls.Add(new Label{Text=e.Message,AutoSize=true});}
        var parking=Line("",182);
        var slider=new TrackBar{AutoSize=false,Minimum=5,Maximum=100,Value=mode.Parking??100,TickFrequency=5,Bounds=new(16,215,330,44)};
        void UpdateValue()=>parking.Text=$"核心停放   /   最大活跃比例  {slider.Value}%   ·   由系统调度";
        slider.ValueChanged+=(_,_)=>UpdateValue();UpdateValue();Controls.Add(slider);
        Act("应用比例",352,215,124,()=>mode.Park(slider.Value));
        Act("一键节能   ·   优先能效核，禁用睿频",22,264,454,mode.Save);
        measurement=Line("",309);
        var watts=new NumericUpDown{Minimum=5,Maximum=50,Value=mode.Target??15,Bounds=new(22,346,80,30)};
        Controls.Add(watts);Line("W   /   5–50 W",343,135,112);
        start=Act("启用整机功耗目标",256,340,220,()=>{if(read() is >0)mode.Budget((int)watts.Value);});
        Line("按整机读数调节 CPU，含节能模式。无法保证瞬时或最低功耗。",380);
        Line("临时计划同时作用于插电和电池。退出程序时自动恢复。",408);
        state=Line("",440);state.Height=45;state.ForeColor=Color.FromArgb(104,229,192);
        Act("恢复原电源计划",22,491,454,mode.Restore);
        timer.Tick+=(_,_)=>RefreshState();timer.Start();RefreshState();
        ResumeLayout(true);
        FormClosed+=(_,_)=>timer.Dispose();
    }
    void RefreshState(){
        state.Text=mode.Status;
        var w=read();
        start.Enabled=w is >0 && float.IsFinite(w.Value);
        measurement.Text=start.Enabled?$"整机实时  {w:0.0} W   /   功耗软目标":"暂无整机功耗读数，无法启用瓦数模式";
    }
}
