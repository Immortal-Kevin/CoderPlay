// SPDX-License-Identifier: Apache-2.0
using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;

class Setup {
    [STAThread]
    static int Main(string[] args) {
        bool test = args.Length == 1 && args[0] == "/verify";
        string folder = test ? Path.Combine(Environment.CurrentDirectory,"install-test")
            : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","CoinPusher");
        try {
            if (!test && MessageBox.Show("安装 CoinPusher / Install CoinPusher?\n"+folder,"CoinPusher 1.0.1",MessageBoxButtons.OKCancel)!=DialogResult.OK) return 1;
            string root = Path.GetFullPath(folder) + Path.DirectorySeparatorChar;
            if (Directory.Exists(root) && Directory.GetFileSystemEntries(root).Length>0 && !File.Exists(Path.Combine(root,"CoinPusher.pck")))
                throw new IOException("非空目录 / Destination in use");
            using (Stream stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("portable"))
            using (ZipArchive zip=new ZipArchive(stream,ZipArchiveMode.Read)) {
                foreach (ZipArchiveEntry item in zip.Entries) {
                    string target=Path.GetFullPath(Path.Combine(root,item.FullName));
                    if (!target.StartsWith(root,StringComparison.OrdinalIgnoreCase)) throw new IOException("Invalid path");
                    Directory.CreateDirectory(Path.GetDirectoryName(target));
                    if (item.Name.Length>0) item.ExtractToFile(target,true);
                }
            }
            {
                dynamic shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
                dynamic link=shell.CreateShortcut(Path.Combine(test ? Environment.CurrentDirectory : Environment.GetFolderPath(Environment.SpecialFolder.Programs),"CoinPusher.lnk"));
                link.TargetPath=Path.Combine(folder,"CoinPusher.exe");
                link.WorkingDirectory=folder;
                link.Save();
                if (!test) MessageBox.Show("安装完成，请从开始菜单启动。\nInstalled. Launch from Start.\n"+folder,"CoinPusher");
            }
            return 0;
        } catch(Exception e) {
            if (!test) MessageBox.Show(e.Message,"安装失败 / Installation failed");
            else File.WriteAllText("install-error.txt",e.ToString());
            return 2;
        }
    }
}
