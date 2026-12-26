param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Iscc,
    [Parameter(Mandatory)][string]$SignTool,
    [Parameter(Mandatory)][string]$RcEdit,
    [string]$SigningThumbprint = '446F9F366BAEDA6BF9A2CAEF99099C7F1D647543',
    [string]$Version = '7.7.1'
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$out = Join-Path $repo 'release'
$app = Join-Path $out 'app'
$stage = Join-Path $env:TEMP ('engraved-build-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $stage,$app | Out-Null
function Run([string]$file,[string[]]$arguments) {
    & $file @arguments | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "$file exited with $LASTEXITCODE" }
}
function SignFile([string]$path) {
    Run $SignTool @('sign','/fd','SHA256','/sha1',$SigningThumbprint,$path)
}
$publisherThumbprint = '446F9F366BAEDA6BF9A2CAEF99099C7F1D647543'
if ($SigningThumbprint -ne $publisherThumbprint) {
    throw 'This project is pinned to its existing publisher certificate. Do not replace it for a routine release.'
}
$publicCertificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new((Join-Path $PSScriptRoot 'EngravedHours-Publisher.cer'))
if ($publicCertificate.Thumbprint -ne $publisherThumbprint) { throw 'The checked-in public publisher certificate does not match the pinned thumbprint.' }
$certificate = Get-Item "Cert:\CurrentUser\My\$publisherThumbprint" -ErrorAction SilentlyContinue
if (-not $certificate -or -not $certificate.HasPrivateKey) {
    throw 'The persistent publisher certificate is missing its private key. Restore the original certificate with its private key to CurrentUser\My; do not create a replacement.'
}
$game = Join-Path $app 'EngravedHours.exe'
$versionParts = $Version.Split('.')
if ($versionParts.Count -ne 3 -or $versionParts.Where({$_ -notmatch '^\d+$'}).Count -gt 0) { throw 'Version must look like 1.1.0.' }
$fileVersion = $Version + '.0'
$projectFile = Join-Path $repo 'Game/project.godot'
$originalProject = [IO.File]::ReadAllText($projectFile)
try {
    $updatedProject = [regex]::new('config/version="[^"]+"').Replace($originalProject,('config/version="'+$Version+'"'),1)
    [IO.File]::WriteAllText($projectFile,$updatedProject)
    Run $Godot @('--headless','--editor','--import','--path',(Join-Path $repo 'Game'))
    Run $Godot @('--headless','--quiet','--path',(Join-Path $repo 'Game'),'--export-release','Windows Desktop',$game)
} finally { [IO.File]::WriteAllText($projectFile,$originalProject) }
$versionedGame = Join-Path $stage 'EngravedHours.exe'
Copy-Item $game $versionedGame -Force
Run $RcEdit @($versionedGame,'--set-icon',(Join-Path $PSScriptRoot 'Hourglass.ico'),'--set-version-string','ProductName','Engraved Hours','--set-version-string','FileDescription','Engraved Hours','--set-product-version',$fileVersion,'--set-file-version',$fileVersion)
SignFile $versionedGame
Copy-Item $versionedGame $game -Force
Copy-Item (Join-Path $repo 'Game/Godot-licenses.txt') $app
Copy-Item (Join-Path $repo 'LICENSE') $app
Copy-Item "$PSScriptRoot/*.cs","$PSScriptRoot/Hourglass.ico","$PSScriptRoot/launcher.manifest","$PSScriptRoot/cover.jpg" $stage
Push-Location $stage
try {
    $launcherSource = Join-Path $stage 'Launcher.cs'
    $launcherCode = [IO.File]::ReadAllText($launcherSource).Replace('AssemblyVersion("1.0.0.0")',('AssemblyVersion("'+$fileVersion+'")')).Replace('AssemblyFileVersion("1.0.0.0")',('AssemblyFileVersion("'+$fileVersion+'")'))
    [IO.File]::WriteAllText($launcherSource,$launcherCode)
    Run "$env:windir/Microsoft.NET/Framework64/v4.0.30319/csc.exe" @('/nologo','/target:winexe','/platform:x64','/optimize+','/codepage:65001','/out:EngravedHoursLauncher.exe','/win32icon:Hourglass.ico','/win32manifest:launcher.manifest','/resource:cover.jpg,cover.jpg','/r:System.Net.Http.dll','/r:System.Web.Extensions.dll','Launcher.cs','Updates.cs','Display.cs')
    SignFile (Join-Path $stage 'EngravedHoursLauncher.exe')
    Copy-Item 'EngravedHoursLauncher.exe' $app
} finally { Pop-Location }
Export-Certificate -Cert $certificate -FilePath (Join-Path $app 'EngravedHours-Publisher.cer') -Force | Out-Null
$env:ENGRAVED_HOURS_VERSION = $Version
try {
    $innoSigner = '/SEHRelease=$q' + $SignTool + '$q sign /fd SHA256 /sha1 ' + $SigningThumbprint + ' $f'
    Run $Iscc @('/Qp',$innoSigner,(Join-Path $PSScriptRoot 'setup.iss'))
} finally { Remove-Item Env:ENGRAVED_HOURS_VERSION -ErrorAction SilentlyContinue }
$setup = Join-Path $out 'EngravedHours-Setup.exe'
$key = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($certificate)
$stream = [IO.File]::OpenRead($setup)
try {
    $proof = $key.SignData($stream,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)
    [IO.File]::WriteAllBytes("$setup.sig",$proof)
} finally { $stream.Dispose(); $key.Dispose() }
$zip = Join-Path $out 'EngravedHours-Windows-x64.zip'
$packageStage = Join-Path $stage 'portable'
New-Item -ItemType Directory -Path $packageStage | Out-Null
Copy-Item -Path "$app/*" -Destination $packageStage -Recurse -Force
Compress-Archive -Path "$packageStage/*" -DestinationPath $zip -Force
$hashes = foreach ($artifact in @($setup,"$setup.sig",$zip)) {
    '{0}  {1}' -f (Get-FileHash $artifact).Hash.ToLower(),(Split-Path $artifact -Leaf)
}
[IO.File]::WriteAllLines((Join-Path $out 'SHA256SUMS.txt'),[string[]]$hashes)
