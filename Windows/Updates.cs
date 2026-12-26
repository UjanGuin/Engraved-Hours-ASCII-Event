using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

namespace EngravedHours {
    public sealed class Asset {public string name {get;set;} public string browser_download_url {get;set;}}
    public sealed class Release {
        public string tag_name {get;set;}
        public string body {get;set;}
        public Asset[] assets {get;set;}
    }
    internal static class Updates {
        const string Repository="UjanGuin/Engraved-Hours-ASCII-Event";
        const string SetupName="EngravedHours-Setup.exe";
        static readonly HttpClient Client=new HttpClient {Timeout=TimeSpan.FromMinutes(4)};
        static Updates(){Client.DefaultRequestHeaders.UserAgent.ParseAdd("EngravedHours-Launcher/1.0");}
        public static async Task<Release> Latest(CancellationToken token) {
            using(var response=await Client.GetAsync("https://api.github.com/repos/"+Repository+"/releases/latest",token)) {
                response.EnsureSuccessStatusCode();
                return new JavaScriptSerializer().Deserialize<Release>(await response.Content.ReadAsStringAsync());
            }
        }
        static Uri Link(Release release,string name) {
            var asset=(release.assets??new Asset[0]).SingleOrDefault(a=>a.name==name);
            var expected="https://github.com/"+Repository+"/releases/download/"+Uri.EscapeDataString(release.tag_name)+"/"+name;
            if(asset==null || asset.browser_download_url!=expected)throw new InvalidDataException("The release is missing its signed installer.");
            return new Uri(expected);
        }
        internal static bool Verify(string installer,byte[] signature) {
            using(var publisher=new X509Certificate2(X509Certificate.CreateFromSignedFile(System.Windows.Forms.Application.ExecutablePath)))
            using(var key=publisher.GetRSAPublicKey())
            using(var stream=File.OpenRead(installer)) {
                return key.VerifyData(stream,signature,HashAlgorithmName.SHA256,RSASignaturePadding.Pkcs1);
            }
        }
        internal static void Discard(string target) {
            try {
                File.Delete(target);
                Directory.Delete(Path.GetDirectoryName(target));
            } catch(IOException) {}
            catch(UnauthorizedAccessException) {}
        }
        public static async Task<string> Download(Release release,IProgress<int> progress,CancellationToken token) {
            var url=Link(release,SetupName);
            var sigUrl=Link(release,SetupName+".sig");
            string folder=Path.Combine(Path.GetTempPath(),"EngravedHours-"+Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(folder);
            var target=Path.Combine(folder,SetupName);
            try {
                using(var response=await Client.GetAsync(url,HttpCompletionOption.ResponseHeadersRead,token).ConfigureAwait(false)) {
                    response.EnsureSuccessStatusCode();
                    using(var input=await response.Content.ReadAsStreamAsync())
                    using(var output=new FileStream(target,FileMode.CreateNew,FileAccess.Write,FileShare.None,65536,true))
                    using(token.Register(input.Dispose)) {
                        byte[] buffer=new byte[65536]; int count; long total=0;
                        while((count=await input.ReadAsync(buffer,0,buffer.Length,token).ConfigureAwait(false))>0) {
                            await output.WriteAsync(buffer,0,count,token).ConfigureAwait(false); total+=count;
                            long? length=response.Content.Headers.ContentLength;
                            if(length>0)progress.Report((int)(100*total/length.Value));
                        }
                    }
                }
                using(var response=await Client.GetAsync(sigUrl,token)) {
                    response.EnsureSuccessStatusCode();
                    if(!Verify(target,await response.Content.ReadAsByteArrayAsync()))
                        throw new InvalidDataException("The installer signature does not match the publisher.");
                }
                token.ThrowIfCancellationRequested();
                return target;
            } catch {Discard(target);throw;}
        }
    }
}
