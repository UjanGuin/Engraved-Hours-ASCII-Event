using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Reflection;
using System.Text.RegularExpressions;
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
        CancellationTokenSource pendingUpdate;
        readonly Panel content=new Panel();
        readonly Label status=new Label();
        readonly Preferences prefs=Preferences.Load();
        Release release;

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
            FormClosing+=delegate {CancelUpdate();};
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
        void CancelUpdate(){
            if(pendingUpdate==null)return;
            pendingUpdate.Cancel();
            pendingUpdate=null;
        }
        void BackFromNotes(object sender,EventArgs e){
            if(pendingUpdate!=null){
                CancelUpdate();
                status.Text="Update postponed. You can play now.";
            }
            Home();
        }
        void ClearPage(){while(content.Controls.Count>0)content.Controls[0].Dispose();}
        void Home(){
            ClearPage();
            LabelAt("WINDOWS  /  VERSION "+Program.InstalledVersion,15,26,9,gold);
            LabelAt("Engraved Hours",52,68,28,paper,true);
            LabelAt("Read the blade. Time your dash. Survive the next wave.",132,72,14,paper,true);
            ButtonAt("Play",0,226,414,Play,true);
            ButtonAt("Display settings",0,282,201,delegate{Settings();});
            ButtonAt("Release notes",211,282,203,delegate{Notes();});
        }
        void Play(object sender,EventArgs e) {
            CancelUpdate();
            try {
                var info=new ProcessStartInfo(Path.Combine(root,"EngravedHours.exe"),prefs.GameArguments(MonitorModes.Read(Screen.FromControl(this))));
                info.WorkingDirectory=root;Process.Start(info);Close();
            } catch(Exception ex){status.Text="Could not start the game. "+ex.Message;}
        }
        ComboBox Choice(int y) {
            var c=new NightComboBox{Bounds=new Rectangle(0,y,414,35),DropDownStyle=ComboBoxStyle.DropDownList,
                DrawMode=DrawMode.OwnerDrawFixed,ItemHeight=33,DropDownHeight=336,IntegralHeight=false,
                BackColor=Color.FromArgb(25,30,29),ForeColor=paper,FlatStyle=FlatStyle.Flat};
            c.DrawItem+=DrawChoice;
            content.Controls.Add(c);return c;
        }
        sealed class NightComboBox:ComboBox {
            protected override void WndProc(ref Message m) {
                base.WndProc(ref m);
                if(m.Msg!=0x000F||IsDisposed)return;
                int width=Math.Max(20,Height/2);
                var area=new Rectangle(Math.Max(0,Width-width+1),1,width-2,Math.Max(1,Height-2));
                using(var g=Graphics.FromHwnd(Handle)) {
                    using(var brush=new SolidBrush(BackColor))g.FillRectangle(brush,area);
                    using(var pen=new Pen(Color.FromArgb(221,180,115),1.6f)) {
                        float x=area.Left+area.Width/2f,y=area.Top+area.Height/2f;
                        g.DrawLine(pen,x-3,y-1,x,y+2);g.DrawLine(pen,x,y+2,x+3,y-1);
                    }
                }
            }
        }
        void DrawChoice(object sender,DrawItemEventArgs e) {
            if(e.Index<0)return;
            var combo=(ComboBox)sender;
            bool selected=(e.State&DrawItemState.Selected)!=0;
            var background=selected?Color.FromArgb(76,79,68):Color.FromArgb(25,30,29);
            using(var brush=new SolidBrush(background))e.Graphics.FillRectangle(brush,e.Bounds);
            TextRenderer.DrawText(e.Graphics,combo.Items[e.Index].ToString(),
                combo.Font,new Rectangle(e.Bounds.X+9,e.Bounds.Y,e.Bounds.Width-14,e.Bounds.Height),
                selected?gold:paper,TextFormatFlags.VerticalCenter|TextFormatFlags.EndEllipsis|TextFormatFlags.NoPadding);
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
            LabelAt("VSync follows your active Windows display setting.",275,40,10,Color.FromArgb(155,161,151));
            ButtonAt("Save",0,333,195,delegate{
                prefs.Fps=fps.SelectedIndex==0?0:rates[fps.SelectedIndex-1];
                prefs.Height=size.SelectedIndex==0?0:m.Sizes[size.SelectedIndex-1].Height;
                try{prefs.Save(m);Home();status.Text="Display settings saved.";}catch(IOException ex){status.Text=ex.Message;}
            },true);
            ButtonAt("←  Back",210,333,204,delegate{Home();},true);
        }
        void Notes() {
            ClearPage();LabelAt("Release notes",0,52,26,paper,true);
            var notes=new NotesText {Bounds=new Rectangle(0,67,396,246),ReadOnly=true,
                DetectUrls=false,BorderStyle=BorderStyle.None,Multiline=true,WordWrap=true,
                ScrollBars=RichTextBoxScrollBars.None,BackColor=Color.FromArgb(19,22,22),ForeColor=paper,
                Font=new Font("Segoe UI",10.5f),HideSelection=false,ShortcutsEnabled=false};
            string markdown=release==null
                ?"## Engraved Hours for Windows\r\n\r\nA lone swordsman, an endless ASCII arena, and a world drawn in letters.\r\n\r\n- **Swept sword contact** with a thin blade glint and a red mark at the hit.\r\n- A coat that moves with you, plus a **seven-second dash**.\r\n- A display-aware launcher with signed updates."
                :"# "+release.tag_name+"\r\n\r\n"+(release.body??"");
            notes.Rtf=MarkdownRtf(markdown);
            notes.BackColor=Color.FromArgb(19,22,22);notes.ForeColor=paper;notes.DeselectAll();
            content.Controls.Add(notes);
            var rail=new NotesRail{Bounds=new Rectangle(401,68,14,244)};
            rail.ScrollRequested+=delegate(int first){notes.GoToLine(first);};
            notes.ViewChanged+=delegate{rail.UpdateView(notes.FirstLine,notes.TotalLines,notes.VisibleLines);};
            content.Controls.Add(rail);
            notes.MeasurePage();
            ButtonAt("←  Back",0,333,165,BackFromNotes,true);
        }
        static string RtfText(string value) {
            var text=new StringBuilder();
            foreach(char ch in value) {
                if(ch=='\\'||ch=='{'||ch=='}')text.Append('\\').Append(ch);
                else if(ch=='\t')text.Append("\\tab ");
                else if(ch>=32&&ch<=126)text.Append(ch);
                else text.Append("\\u").Append(unchecked((short)ch)).Append('?');
            }
            return text.ToString();
        }
        static readonly Regex Inline=new Regex(@"(\*\*[^*\r\n]+\*\*|(?<!\*)\*[^*\r\n]+\*|\x60[^\x60\r\n]+\x60|~~[^~\r\n]+~~|\[[^\]\r\n]+\]\([^\s)]+\))",RegexOptions.Compiled);
        string InlineRtf(string line) {
            var result=new StringBuilder();int cursor=0;
            foreach(Match match in Inline.Matches(line)) {
                result.Append(RtfText(line.Substring(cursor,match.Index-cursor)));
                string token=match.Value,body=token;
                string style="";
                if(token.StartsWith("**")){body=token.Substring(2,token.Length-4);style="\\b ";}
                else if(token.StartsWith("*")){body=token.Substring(1,token.Length-2);style="\\i ";}
                else if(token.StartsWith("~~")){body=token.Substring(2,token.Length-4);style="\\strike ";}
                else if(token.StartsWith("\x60")){body=token.Substring(1,token.Length-2);style="\\f1\\highlight3\\cf2 ";}
                else if(token.StartsWith("[")){int close=token.IndexOf("](",StringComparison.Ordinal);body=token.Substring(1,close-1);style="\\ul\\cf2 ";}
                result.Append("{").Append(style).Append(RtfText(body)).Append("}");
                cursor=match.Index+match.Length;
            }
            result.Append(RtfText(line.Substring(cursor)));
            return result.ToString();
        }
        string MarkdownRtf(string markdown) {
            var rtf=new StringBuilder(@"{\rtf1\ansi\deff0{\fonttbl{\f0 Segoe UI;}{\f1 Consolas;}}{\colortbl;\red237\green228\blue209;\red221\green180\blue115;\red28\green33\blue31;}\viewkind4\uc1\pard\f0\fs21\cf1 ");
            bool added=false,pendingGap=false;
            foreach(string original in (markdown??"").Replace("\r","").Split('\n')) {
                string line=original.TrimEnd();
                if(line.Length==0){if(added)pendingGap=true;continue;}
                string heading="";
                int level=0;while(level<line.Length&&line[level]=='#')level++;
                if(level>0&&level<line.Length&&line[level]==' ')heading=line.Substring(level+1);
                bool bullet=line.StartsWith("- ")||line.StartsWith("* ");
                if(added)rtf.Append("\\par\\pard");
                int before=pendingGap?75:0;
                if(heading.Length>0) {
                    int size=heading=="Release notes"?30:(level==1?25:22);
                    rtf.Append("\\sb").Append(before).Append("\\sa45\\keepn\\b\\fs").Append(size).Append(' ').Append(InlineRtf(heading)).Append("\\b0\\fs21\\cf1 ");
                } else if(bullet) {
                    rtf.Append("\\sb").Append(before).Append("\\li260\\fi-200\\sa30 ").Append(RtfText("• ")).Append(InlineRtf(line.Substring(2)));
                } else {
                    rtf.Append("\\sb").Append(before).Append("\\sa30 ").Append(InlineRtf(line));
                }
                added=true;pendingGap=false;
            }
            rtf.Append("\\par}");return rtf.ToString();
        }
        bool GameRunning() {
            foreach(var process in Process.GetProcessesByName("EngravedHours")) {
                using(process) {
                    try {
                        if(String.Equals(process.MainModule.FileName,Path.Combine(root,"EngravedHours.exe"),StringComparison.OrdinalIgnoreCase))return true;
                    } catch(InvalidOperationException) { continue; }
                    catch(System.ComponentModel.Win32Exception) { return true; }
                }
            }
            return false;
        }

        static string PsQuote(string value){return "'"+(value??"").Replace("'","''")+"'";}
        void StartInstallerAfterExit(string installer){
            int parentId=Process.GetCurrentProcess().Id;
            string target=root.TrimEnd('\\');
            string script="$parentId="+parentId+"; $launcher=Get-Process -Id $parentId -ErrorAction SilentlyContinue; if($launcher){$launcher.WaitForExit()}"+
                "; $installer="+PsQuote(installer)+"; $target="+PsQuote(target)+
                "; $arguments='/SILENT /NORESTART /NOCLOSEAPPLICATIONS /LAUNCHERUPDATE=1 /DIR=' + [char]34 + $target + [char]34"+
                "; Add-Type -AssemblyName System.Windows.Forms; try{$setup=Start-Process -FilePath $installer -ArgumentList $arguments -WorkingDirectory (Split-Path -Parent $installer) -PassThru -Wait; if($setup.ExitCode -ne 0){[System.Windows.Forms.MessageBox]::Show('Installer exited with code '+$setup.ExitCode,'Engraved Hours',[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Error)} else {Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue; Remove-Item -LiteralPath (Split-Path -Parent $installer) -Force -Recurse -ErrorAction SilentlyContinue}} catch {[System.Windows.Forms.MessageBox]::Show($_.Exception.Message,'Engraved Hours update failed',[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Error)}";
            string encoded=Convert.ToBase64String(Encoding.Unicode.GetBytes(script));
            var runner=new ProcessStartInfo {
                FileName=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System),@"WindowsPowerShell\v1.0\powershell.exe"),
                Arguments="-NoProfile -NonInteractive -WindowStyle Hidden -EncodedCommand "+encoded,
                UseShellExecute=false,CreateNoWindow=true,WindowStyle=ProcessWindowStyle.Hidden
            };
            Process.Start(runner);
        }

        async Task Check() {
            var operation=new CancellationTokenSource();
            pendingUpdate=operation;
            var token=operation.Token;
            string installer=null;
            status.Text="Checking for updates…";
            try{
                var latest=await Updates.Latest(token);
                if(token.IsCancellationRequested || IsDisposed)return;
                release=latest;
                Version next;
                if(!Version.TryParse(release.tag_name.TrimStart('v'),out next))throw new InvalidDataException("Unrecognized release version.");
                if(next<=Program.InstalledVersion){status.Text="Up to date · "+release.tag_name;return;}
                Notes();status.Text="Update available · "+release.tag_name;
                // A portable ZIP must not silently register an installed application.
                if(!File.Exists(Path.Combine(root,"unins000.exe")) &&
                    MessageBox.Show(this,"Install "+release.tag_name+" as a Windows app in this folder?",Text,MessageBoxButtons.YesNo,MessageBoxIcon.Information)!=DialogResult.Yes)return;
                if(GameRunning()){status.Text="Update deferred until the game is closed.";return;}
                status.Text="Downloading update · "+release.tag_name;
                var progress=new Progress<int>(n=>{if(!token.IsCancellationRequested && !IsDisposed && pendingUpdate==operation)status.Text="Downloading update · "+n+"%";});
                installer=await Updates.Download(release,progress,token);
                if(token.IsCancellationRequested || IsDisposed)return;
                Version package;
                if(!Version.TryParse(FileVersionInfo.GetVersionInfo(installer).ProductVersion,out package)||package!=next)
                    throw new InvalidDataException("The installer version does not match the release.");
                if(GameRunning()){status.Text="Update deferred until the game is closed.";return;}
                status.Text="Installing update…";
                StartInstallerAfterExit(installer);
                installer=null;
                Close();
                Environment.Exit(0);
            }catch(OperationCanceledException){if(!token.IsCancellationRequested && !IsDisposed)status.Text="Update check timed out. You can still play.";}
            catch(Exception ex){if(!token.IsCancellationRequested && !IsDisposed)status.Text="Update unavailable. "+ex.Message;}
            finally{
                if(pendingUpdate==operation)pendingUpdate=null;
                operation.Dispose();
                if(installer!=null)Updates.Discard(installer);
            }
        }
    }

    internal sealed class NotesText:RichTextBox {
        private const int WM_MOUSEWHEEL=0x020A,EM_LINESCROLL=0x00B6,EM_GETLINECOUNT=0x00BA,EM_GETFIRSTVISIBLELINE=0x00CE;
        private int wheelRemainder;
        [System.Runtime.InteropServices.DllImport("user32.dll")]private static extern IntPtr SendMessage(IntPtr h,int m,IntPtr w,IntPtr l);
        public event EventHandler ViewChanged;
        public int FirstLine{get{return SendMessage(Handle,EM_GETFIRSTVISIBLELINE,IntPtr.Zero,IntPtr.Zero).ToInt32();}}
        public int TotalLines{get{return Math.Max(1,SendMessage(Handle,EM_GETLINECOUNT,IntPtr.Zero,IntPtr.Zero).ToInt32());}}
        public int VisibleLines{get;private set;}
        public void MeasurePage(){
            // Rich Edit accounts for wrapped lines, paragraph gaps and heading sizes.
            // Measure the actual bottom scroll position before the first paint.
            int previous=FirstLine;
            SendMessage(Handle,EM_LINESCROLL,IntPtr.Zero,(IntPtr)TotalLines);
            int lastPage=FirstLine;
            VisibleLines=Math.Max(1,TotalLines-lastPage);
            GoToLine(previous);
        }
        public void GoToLine(int line){line=Math.Max(0,Math.Min(Math.Max(0,TotalLines-VisibleLines),line));SendMessage(Handle,EM_LINESCROLL,IntPtr.Zero,(IntPtr)(line-FirstLine));RaiseView();}
        protected override void WndProc(ref Message m){
            if(m.Msg==WM_MOUSEWHEEL){
                int delta=unchecked((short)((m.WParam.ToInt64()>>16)&0xffff));wheelRemainder+=delta;
                int notches=wheelRemainder/120;
                if(notches!=0){wheelRemainder-=notches*120;int lines=SystemInformation.MouseWheelScrollLines;if(lines<1)lines=3;GoToLine(FirstLine-notches*lines);}
                m.Result=IntPtr.Zero;return;
            }
            base.WndProc(ref m);
        }
        protected override void OnVScroll(EventArgs e){base.OnVScroll(e);RaiseView();}
        protected override void OnKeyUp(KeyEventArgs e){base.OnKeyUp(e);RaiseView();}
        protected override void OnResize(EventArgs e){base.OnResize(e);if(IsHandleCreated && VisibleLines>0)MeasurePage();}
        private void RaiseView(){var handler=ViewChanged;if(handler!=null)handler(this,EventArgs.Empty);}
    }

    internal sealed class NotesRail:Control {
        public event Action<int> ScrollRequested;
        private int first,total=1,visible=1,dragOffset=-1,wheelRemainder;
        private Rectangle thumb;
        private readonly Color track=Color.FromArgb(34,40,38),handle=Color.FromArgb(94,103,96);
        public NotesRail(){SetStyle(ControlStyles.UserPaint|ControlStyles.AllPaintingInWmPaint|ControlStyles.OptimizedDoubleBuffer,true);Cursor=Cursors.Hand;}
        public void UpdateView(int current,int count,int page){first=current;total=Math.Max(1,count);visible=Math.Max(1,page);Visible=total>visible;Invalidate();}
        private int MaxFirst{get{return Math.Max(0,total-visible);}}

        protected override void OnPaint(PaintEventArgs e){
            base.OnPaint(e);e.Graphics.Clear(Color.FromArgb(19,22,22));
            var area=new Rectangle(4,3,6,Math.Max(1,Height-6));
            using(var b=new SolidBrush(track))e.Graphics.FillRectangle(b,area);
            int h=Math.Max(27,(int)((double)visible/total*area.Height));
            int y=area.Y+(MaxFirst==0?0:(area.Height-h)*first/MaxFirst);
            thumb=new Rectangle(3,y,8,Math.Min(area.Height,h));
            using(var b=new SolidBrush(hover?Color.FromArgb(155,151,130):handle))e.Graphics.FillRectangle(b,thumb);
        }
        private bool hover;
        protected override void OnMouseEnter(EventArgs e){hover=true;Invalidate();base.OnMouseEnter(e);}
        protected override void OnMouseLeave(EventArgs e){hover=false;Invalidate();base.OnMouseLeave(e);}
        protected override void OnMouseWheel(MouseEventArgs e){
            wheelRemainder+=e.Delta;int notches=wheelRemainder/120;
            if(notches==0)return;wheelRemainder-=notches*120;
            int lines=SystemInformation.MouseWheelScrollLines;if(lines<1)lines=3;
            var handler=ScrollRequested;if(handler!=null)handler(Math.Max(0,Math.Min(MaxFirst,first-notches*lines)));
        }

        protected override void OnMouseDown(MouseEventArgs e){
            base.OnMouseDown(e);if(e.Button!=MouseButtons.Left)return;
            Capture=true;
            if(thumb.Contains(e.Location)){dragOffset=e.Y-thumb.Y;return;}
            Jump(e.Y);
        }
        protected override void OnMouseMove(MouseEventArgs e){base.OnMouseMove(e);if(dragOffset>=0)Jump(e.Y-dragOffset+thumb.Height/2);}
        protected override void OnMouseUp(MouseEventArgs e){base.OnMouseUp(e);dragOffset=-1;Capture=false;}

        private void Jump(int y){
            int trackHeight=Math.Max(1,Height-6),thumbHeight=thumb.Height;
            int top=Math.Max(0,Math.Min(trackHeight-thumbHeight,y-3-thumbHeight/2));
            int line=MaxFirst==0?0:(int)Math.Round((double)top*MaxFirst/Math.Max(1,trackHeight-thumbHeight));
            var handler=ScrollRequested;if(handler!=null)handler(line);
        }
    }
}
