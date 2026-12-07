using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

[assembly:AssemblyTitle("Engraved Hours Launcher")]
[assembly:AssemblyProduct("Engraved Hours")]
[assembly:AssemblyVersion("1.0.0.0")]
[assembly:AssemblyFileVersion("1.0.0.0")]
namespace EngravedHours {
    internal static class Program {
        internal static readonly Version InstalledVersion=new Version(Assembly.GetExecutingAssembly().GetName().Version.ToString(3));
        [STAThread] static void Main(string[] args) {
            ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            if(args.Contains("--detect-display")){
                Preferences.Load().Save(MonitorModes.Read(Screen.FromPoint(Cursor.Position)));return;
            }
            Application.Run(new Launcher());
        }
    }
    internal sealed class Launcher:Form {
        readonly Color paper=Color.FromArgb(237,228,209), gold=Color.FromArgb(221,180,115);
        readonly string root=AppDomain.CurrentDomain.BaseDirectory;
        readonly CancellationTokenSource lifetime=new CancellationTokenSource();
        readonly Panel content=new Panel();
        readonly Label status=new Label();
        readonly Preferences prefs=Preferences.Load();
        Release release;
        bool downloading;
        public Launcher() {
            Text="Engraved Hours";Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            StartPosition=FormStartPosition.CenterScreen;ClientSize=new Size(820,494);
            FormBorderStyle=FormBorderStyle.FixedSingle;MaximizeBox=false;
            AutoScaleMode=AutoScaleMode.Dpi;BackColor=Color.FromArgb(19,22,22);ForeColor=paper;
            var art=new PictureBox {Bounds=new Rectangle(0,0,334,494),SizeMode=PictureBoxSizeMode.Zoom,BackColor=Color.FromArgb(7,9,11)};
            using(var stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("cover.jpg"))
            using(var source=Image.FromStream(stream))art.Image=new Bitmap(source);
            Controls.Add(art);
            content.Bounds=new Rectangle(366,28,426,394);Controls.Add(content);
            status.Bounds=new Rectangle(368,436,420,46);status.ForeColor=Color.Silver;Controls.Add(status);
            Font=new Font("Segoe UI",10);
            Home();Shown+=async delegate {await Check();};
            FormClosing+=delegate {lifetime.Cancel();};
        }
        Label LabelAt(string text,int y,int height,float size,Color color,bool serif=false) {
            var l=new Label {Text=text,Bounds=new Rectangle(0,y,423,height),ForeColor=color,
                Font=new Font(serif?"Georgia":"Segoe UI",size)};
            content.Controls.Add(l);return l;
        }
        Button ButtonAt(string text,int x,int y,int width,EventHandler click,bool primary=false){
            var b=new Button {Text=text,Bounds=new Rectangle(x,y,width,42),FlatStyle=FlatStyle.Flat,
                BackColor=primary?gold:BackColor,ForeColor=primary?Color.FromArgb(26,24,20):paper,Cursor=Cursors.Hand};
            b.FlatAppearance.BorderColor=primary?gold:Color.FromArgb(86,83,72);b.Click+=click;content.Controls.Add(b);return b;
        }
        void ClearPage(){while(content.Controls.Count>0)content.Controls[0].Dispose();}
        void Home(){
            ClearPage();
            LabelAt("WINDOWS  /  VERSION "+Program.InstalledVersion,15,26,9,gold);
            LabelAt("Engraved Hours",52,68,33,paper,true);
            LabelAt("Read the blade. Time your dash. Survive the next wave.",132,72,14,paper,true);
            ButtonAt("Play",0,226,414,Play,true);
            ButtonAt("Display settings",0,282,201,delegate{Settings();});
            ButtonAt("Release notes",211,282,203,delegate{Notes();});
        }
        void Play(object sender,EventArgs e) {
            if(downloading)return;
            try {
                var info=new ProcessStartInfo(Path.Combine(root,"EngravedHours.exe"),prefs.GameArguments(MonitorModes.Read(Screen.FromControl(this))));
                info.WorkingDirectory=root;Process.Start(info);Close();
            } catch(Exception ex){status.Text="Could not start the game. "+ex.Message;}
        }
        ComboBox Choice(int y) {
            var c=new ComboBox{Bounds=new Rectangle(0,y,414,33),DropDownStyle=ComboBoxStyle.DropDownList};
            content.Controls.Add(c);return c;
        }
        void Settings(){
            ClearPage();var m=MonitorModes.Read(Screen.FromControl(this));
            LabelAt("Display settings",0,50,26,paper,true);
            LabelAt(String.Format("{0} × {1}   /   {2} Hz active   /   {3} Hz supported",m.Width,m.Height,m.ActiveHz,m.MaximumHz),58,32,10,gold);
            LabelAt("Frame rate limit",105,25,11,paper);
            var fps=Choice(134);
            var rates=new[]{240,165,144,120,90,75,60,48,30}.Where(x=>x<m.MaximumHz).ToList();
            fps.Items.Add("Automatic · "+m.MaximumHz+" FPS");foreach(int rate in rates)fps.Items.Add(rate+" FPS");
            fps.SelectedIndex=rates.IndexOf(prefs.Fps)+1;
            LabelAt("Render resolution",194,25,11,paper);
            var size=Choice(224);
            size.Items.Add("Automatic · "+m.Width+" × "+m.Height);
            foreach(var s in m.Sizes)size.Items.Add(s.Width+" × "+s.Height);
            size.SelectedIndex=m.Sizes.FindIndex(s=>s.Height==prefs.Height)+1;
            LabelAt("VSync follows the active refresh rate set in Windows.",275,40,10,Color.Silver);
            ButtonAt("Save",0,333,195,delegate{
                prefs.Fps=fps.SelectedIndex==0?0:rates[fps.SelectedIndex-1];
                prefs.Height=size.SelectedIndex==0?0:m.Sizes[size.SelectedIndex-1].Height;
                try{prefs.Save(m);Home();status.Text="Display settings saved.";}catch(IOException ex){status.Text=ex.Message;}
            },true);
            ButtonAt("Back",210,333,204,delegate{Home();});
        }
        void Notes() {
            ClearPage();LabelAt("Release notes",0,52,26,paper,true);
            var notes=new TextBox {Bounds=new Rectangle(0,66,418,247),Multiline=true,ReadOnly=true,ScrollBars=ScrollBars.Vertical,
                BackColor=BackColor,ForeColor=paper,BorderStyle=BorderStyle.None};
            notes.Text=release==null?"1.0.0\r\n\r\nSwept sword contact, flowing coat, seven-second dash, display settings and signed updates.":release.tag_name+"\r\n\r\n"+(release.body??"").Replace("\r","").Replace("\n","\r\n");
            content.Controls.Add(notes);ButtonAt("Back",0,333,165,delegate{Home();});
        }
        async Task Check() {
            status.Text="Checking for updates…";
            try{
                release=await Updates.Latest(lifetime.Token);
                if(IsDisposed)return;
                Version next;
                if(!Version.TryParse(release.tag_name.TrimStart('v'),out next))throw new InvalidDataException("Unrecognized release version.");
                if(next<=Program.InstalledVersion){status.Text="Up to date · "+release.tag_name;return;}
                Notes();status.Text="Update available · "+release.tag_name;
                if(MessageBox.Show(this,"Download and install "+release.tag_name+"?\n\n"+release.body,Text,MessageBoxButtons.YesNo,MessageBoxIcon.Information)!=DialogResult.Yes)return;
                downloading=true;content.Enabled=false;
                var progress=new Progress<int>(n=>{if(!IsDisposed)status.Text="Downloading update · "+n+"%";});
                var installer=await Updates.Download(release,progress,lifetime.Token);
                if(IsDisposed)return;
                Process.Start(installer,"/SILENT /NORESTART /LAUNCHERUPDATE=1 /DIR=\""+root.TrimEnd('\\')+"\"");
                Close();
            }catch(OperationCanceledException){if(!IsDisposed)status.Text="Update check timed out. You can still play.";}
            catch(Exception ex){if(!IsDisposed)status.Text="Update unavailable. "+ex.Message;}
            finally{if(!IsDisposed){downloading=false;content.Enabled=true;}}
        }
    }
}
