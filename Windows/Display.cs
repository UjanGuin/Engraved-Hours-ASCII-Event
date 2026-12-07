using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Web.Script.Serialization;
using System.Windows.Forms;

namespace EngravedHours {
    internal sealed class MonitorModes {
        [DllImport("user32.dll", CharSet=CharSet.Unicode)]
        private static extern bool EnumDisplaySettings(string device, int index, [In, Out] byte[] mode);
        public int Width, Height, ActiveHz, MaximumHz, Index;
        public readonly List<Size> Sizes = new List<Size>();
        public static MonitorModes Read(Screen screen) {
            var result = new MonitorModes();
            result.Index = Math.Max(0, Array.FindIndex(Screen.AllScreens, s => s.DeviceName == screen.DeviceName));
            byte[] mode = new byte[220];
            mode[68] = 220;
            if (EnumDisplaySettings(screen.DeviceName, -1, mode)) {
                result.Width = BitConverter.ToInt32(mode,172);
                result.Height = BitConverter.ToInt32(mode,176);
                result.ActiveHz = BitConverter.ToInt32(mode,184);
            } else {
                result.Width = screen.Bounds.Width; result.Height = screen.Bounds.Height;
            }
            if (result.ActiveHz < 10) result.ActiveHz = 60;
            result.MaximumHz = result.ActiveHz;
            for (int i=0; EnumDisplaySettings(screen.DeviceName,i,mode); i++) {
                int w=BitConverter.ToInt32(mode,172), h=BitConverter.ToInt32(mode,176);
                if (w==result.Width && h==result.Height)
                    result.MaximumHz=Math.Max(result.MaximumHz,BitConverter.ToInt32(mode,184));
            }
            foreach (int height in new[]{1440,1080,900,720,540}) {
                if (height>=result.Height) continue;
                int width=(int)Math.Round(height*(double)result.Width/result.Height/2)*2;
                result.Sizes.Add(new Size(width,height));
            }
            return result;
        }
    }
    public sealed class Preferences {
        public int Fps {get;set;}
        public int Height {get;set;}
        public int DetectedWidth {get;set;}
        public int DetectedHeight {get;set;}
        public int ActiveHz {get;set;}
        public int MaximumHz {get;set;}
        private static readonly string Folder=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Engraved Hours");
        private static string FilePath {get{return Path.Combine(Folder,"display.json");}}
        internal static Preferences Load() {
            try {return new JavaScriptSerializer().Deserialize<Preferences>(File.ReadAllText(FilePath)) ?? new Preferences();}
            catch (IOException) {return new Preferences();}
            catch (ArgumentException) {return new Preferences();}
            catch (InvalidOperationException) {return new Preferences();}
        }
        internal void Save(MonitorModes monitor) {
            DetectedWidth=monitor.Width; DetectedHeight=monitor.Height; ActiveHz=monitor.ActiveHz; MaximumHz=monitor.MaximumHz;
            Directory.CreateDirectory(Folder);
            string temp=Path.Combine(Folder,Guid.NewGuid().ToString("N")+".tmp");
            File.WriteAllText(temp,new JavaScriptSerializer().Serialize(this));
            try {if(File.Exists(FilePath))File.Replace(temp,FilePath,null);else File.Move(temp,FilePath);}
            finally {if(File.Exists(temp))File.Delete(temp);}
        }
        internal string GameArguments(MonitorModes m) {
            int fps=Fps<=0?m.MaximumHz:Math.Min(Fps,m.MaximumHz);
            Size size=m.Sizes.FirstOrDefault(v=>v.Height==Height);
            if(size.IsEmpty)size=new Size(m.Width,m.Height);
            return String.Format("--screen {0} -- --eh-size={1}x{2} --eh-fps={3}",m.Index,size.Width,size.Height,fps);
        }
    }
}
