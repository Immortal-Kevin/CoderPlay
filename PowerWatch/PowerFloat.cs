sealed class PowerFloat:Form {
    readonly Form backdrop=new(){
        FormBorderStyle=FormBorderStyle.None,StartPosition=FormStartPosition.Manual,
        ShowInTaskbar=false,TopMost=true,Opacity=0.40,BackColor=Color.FromArgb(16,25,35)
    };
    readonly Label now,high,badge;
    readonly int compactHeight,expandedHeight;
    internal readonly Button RestoreButton,ExitButton;
    readonly ToolTip tips=new();
    public PowerFloat(Action restore,Action exit){
        FormBorderStyle=FormBorderStyle.None;
        TopMost=true;ShowInTaskbar=false;StartPosition=FormStartPosition.Manual;
        BackColor=Color.FromArgb(16,25,35);
        AutoScaleMode=AutoScaleMode.None;
        float scale=DeviceDpi/96f;
        int Px(int n)=>(int)Math.Round(n*scale);
        ClientSize=new Size(Px(278),Px(64));
        compactHeight=Height;expandedHeight=Px(83);
        void Drag(Control c){
            Point start=default;
            c.Cursor=Cursors.SizeAll;
            c.MouseDown+=(_,e)=>{if(e.Button==MouseButtons.Left)start=PointToClient(MousePosition);};
            c.MouseMove+=(_,e)=>{
                if(c.Capture && e.Button==MouseButtons.Left){
                    var p=MousePosition;
                    var area=Screen.FromPoint(p).WorkingArea;
                    Location=new Point(Math.Clamp(p.X-start.X,area.Left,Math.Max(area.Left,area.Right-Width)),
                        Math.Clamp(p.Y-start.Y,area.Top,Math.Max(area.Top,area.Bottom-Height)));
                }
            };
        }
        TransparencyKey=BackColor;
        Owner=backdrop;
        Drag(this);
        Drag(backdrop);
        LocationChanged+=(_,_)=>backdrop.Bounds=Bounds;
        SizeChanged+=(_,_)=>backdrop.Bounds=Bounds;
        VisibleChanged+=(_,_)=>{
            if(backdrop.IsDisposed)return;
            backdrop.Bounds=Bounds;
            backdrop.Visible=Visible;
            if(Visible)BringToFront();
        };
        backdrop.FormClosing+=(_,e)=>{
            if(e.CloseReason==CloseReason.UserClosing){e.Cancel=true;exit();}
        };
        Label Field(int x,int y,string text,int size,string color){
            var l=new Label{Text=text,Bounds=new Rectangle(Px(x),Px(y),Px(94),Px(size+10)),
                Font=new Font("Microsoft YaHei UI",Px(size),GraphicsUnit.Pixel),
                ForeColor=ColorTranslator.FromHtml("#"+color),TextAlign=ContentAlignment.MiddleLeft};
            Controls.Add(l);Drag(l);return l;
        }
        Field(12,4,"实时功耗",12,"A8BCD1");Field(108,4,"最高功耗",12,"A8BCD1");
        now=Field(12,25,"—",17,"68E5C0");high=Field(108,25,"—",17,"F4F8FF");
        badge=Field(12,54,"",12,"FFCD86");
        badge.Width=Px(254);badge.Visible=false;
        Button Make(int x,string icon,string name,Action action){
            var b=new Button{Text=icon,AccessibleName=name,Cursor=Cursors.Hand,
                Bounds=new Rectangle(Px(x),Px(17),Px(30),Px(30)),FlatStyle=FlatStyle.Flat,
                Font=new Font("Segoe MDL2 Assets",Px(13),GraphicsUnit.Pixel),
                BackColor=Color.FromArgb(33,49,67),ForeColor=Color.White};
            b.FlatAppearance.BorderSize=0;
            b.Click+=(_,_)=>action();tips.SetToolTip(b,name);Controls.Add(b);return b;
        }
        RestoreButton=Make(203,"\uE923","还原窗口",restore);
        ExitButton=Make(239,"\uE8BB","关闭软件",exit);
        ExitButton.FlatAppearance.MouseOverBackColor=Color.Firebrick;
        FormClosed+=(_,_)=>exit();
        Disposed+=(_,_)=>{tips.Dispose();backdrop.Dispose();};
    }
    public void Display(string a,string b,string settings){
        now.Text=a;high.Text=b;
        if(badge.Text==settings)return;
        badge.Text=settings;
        badge.Visible=settings.Length>0;
        Height=settings.Length>0?expandedHeight:compactHeight;
        var area=Screen.FromControl(this).WorkingArea;
        if(Bottom>area.Bottom)Top=Math.Max(area.Top,area.Bottom-Height);
    }
}
