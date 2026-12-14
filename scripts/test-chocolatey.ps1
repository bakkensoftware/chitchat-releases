param([switch]$Lifecycle, [switch]$Community)
$ErrorActionPreference = 'Stop'
function Check($Ok, $Name) { if (-not $Ok) { throw $Name }; Write-Host "PASS: $Name" }
$root = Split-Path -Parent $PSScriptRoot
Check (Test-Path "$root/chocolatey/tools/chocolateyinstall.ps1") 'Package installation script exists'
if (-not $Lifecycle) { return }
Check ($env:GITHUB_ACTIONS -eq 'true' -and $env:RUNNER_ENVIRONMENT -eq 'github-hosted') 'Disposable hosted runner only'
$app = "$env:LOCALAPPDATA/Programs/chitchat-sonnet"
$settings = "$env:APPDATA/chitchat-sonnet"
$data = "$env:LOCALAPPDATA/chitchat-sonnet"
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\chitchat-sonnet'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Check (-not (Test-Path $app) -and -not (Test-Path $key) -and -not (Test-Path $settings) -and -not (Test-Path $data)) 'Clean installing-user profile'
$ownerFile = Join-Path $env:ChocolateyInstall '.chitchat-installing-user.sid'
Check (-not (Test-Path $ownerFile)) 'No existing package owner'
$rejected = $false
try {
    $env:chocolateyInstallArguments = '/D=C:\custom-chitchat'
    try { & "$root/out/chocolatey/package/tools/chocolateyinstall.ps1" } catch { $rejected = $_.Exception.Message -like '*Custom installer arguments*' }
    Check $rejected 'Reject custom installer path before installing'
} finally { Remove-Item Env:chocolateyInstallArguments }
try {
    New-Item $key -Force | Out-Null
    New-ItemProperty $key -Name InstallLocation -Value 'C:\custom-chitchat' | Out-Null
    $rejected = $false
    try { & "$root/out/chocolatey/package/tools/chocolateyinstall.ps1" } catch { $rejected = $_.Exception.Message -like '*another channel*' }
    Check $rejected 'Reject another-channel registration outside default path'
} finally { Remove-Item -LiteralPath $key -Recurse }
$version = (Get-Content "$root/out/chocolatey/version.txt").Trim()
$source = "$root/out/chocolatey;https://community.chocolatey.org/api/v2/"
if ($Community) {
    [xml]$entry = (Invoke-WebRequest "https://community.chocolatey.org/api/v2/Packages(Id='chitchat',Version='$version')").Content
    $approved = $entry.SelectSingleNode("/*[local-name()='entry']/*[local-name()='properties']/*[local-name()='IsApproved']")
    Check ($approved.InnerText -eq 'true') 'Community version is approved before catalog installation'
    $source = 'https://community.chocolatey.org/api/v2/'
}
choco install chitchat --version $version --source $source -y --no-progress
Check ($LASTEXITCODE -eq 0) 'Real Chocolatey installation with dependencies'
$cc = "$app/chitchat.exe"
Check ((Get-ItemProperty $key).DisplayVersion -eq "$version.0") 'HKCU installed .0 version'
Check ((Get-ItemProperty $runKey).'chitchat-sonnet' -eq ('"' + "$env:LOCALAPPDATA\Programs\chitchat-sonnet\chitchatd.exe" + '"')) 'Startup belongs to installing user'
Check (-not (Test-Path 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\chitchat-sonnet')) 'No machine-wide app registration'
Check ((& $cc version) -match [regex]::Escape($version)) 'Installed executable version'
Check ((Get-Content $ownerFile -Raw).Trim() -eq [Security.Principal.WindowsIdentity]::GetCurrent().User.Value) 'Package ownership matches executing user SID'
$bytes = [IO.File]::ReadAllBytes($cc)
$pe = [BitConverter]::ToInt32($bytes,0x3c)
Check ([BitConverter]::ToUInt16($bytes,$pe+4) -eq 0x8664) 'Installed payload is x64'
$originalOwner = Get-Content $ownerFile -Raw
try {
    Set-Content $ownerFile 'S-1-5-18'
    $rejected = $false
    try { & "$root/out/chocolatey/package/tools/account.ps1" } catch { $rejected = $_.Exception.Message -like '*original installing user*' }
    Check $rejected 'Cross-account package operation rejected before application changes'
} finally { Set-Content $ownerFile $originalOwner -NoNewline }
$uv = Get-ChildItem "$env:ChocolateyInstall/lib/uv" -Recurse -Filter uv.exe | Select-Object -First 1
Check ([bool]$uv) 'Chocolatey uv dependency delivered'
$env:PATH = "$($uv.DirectoryName);$env:PATH"
& $cc setup
Check ($LASTEXITCODE -eq 0) 'Actual local speech setup'
$fixture = "$root/out/chocolatey/fixture.wav"
$env:CHITCHAT_CHOCOLATEY_FIXTURE = $fixture
@'
Add-Type -AssemblyName System.Speech
$voice = New-Object System.Speech.Synthesis.SpeechSynthesizer
$format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(16000, [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, [System.Speech.AudioFormat.AudioChannel]::Mono)
$voice.SetOutputToWaveFile($env:CHITCHAT_CHOCOLATEY_FIXTURE, $format)
$voice.Speak('The quick brown fox jumps over the lazy dog. This is a test of local speech recognition.')
$voice.Dispose()
'@ | powershell.exe -NoProfile -NonInteractive -Command -
Check ($LASTEXITCODE -eq 0) 'Synthetic speech fixture'
$text = (& $cc transcribe $fixture | Out-String)
Check ($LASTEXITCODE -eq 0 -and $text -match 'quick brown fox' -and $text -match 'local speech recognition') 'Real installed local transcription'
$text | Set-Content "$root/out/chocolatey/transcript.txt"
New-Item -ItemType Directory "$data/history" -Force | Out-Null
'retained history' | Set-Content "$data/history/chocolatey.txt"
$config = "$settings/config.json"
if (-not (Test-Path $config)) { New-Item -ItemType Directory $settings -Force | Out-Null; '{}' | Set-Content $config }
$configHash = (Get-FileHash $config).Hash
choco install chitchat --version $version --source $source --force -y --no-progress
Check ($LASTEXITCODE -eq 0) 'Real package reinstall'
Check ((Get-FileHash $config).Hash -eq $configHash -and (Get-Content "$data/history/chocolatey.txt") -eq 'retained history') 'Reinstall retains data'
choco uninstall chitchat -y --no-progress
Check ($LASTEXITCODE -eq 0) 'Real package uninstall'
Check (-not (Test-Path $app) -and -not (Test-Path $key)) 'Uninstall removes binaries and HKCU registration'
Check (-not (Test-Path $ownerFile)) 'Uninstall removes package ownership marker'
Check (-not (Get-ItemProperty $runKey -Name chitchat-sonnet -ErrorAction SilentlyContinue)) 'Uninstall removes startup'
Check ((Get-FileHash $config).Hash -eq $configHash -and (Get-Content "$data/history/chocolatey.txt") -eq 'retained history') 'Uninstall retains data'
Check (Test-Path "$data/phonon/venv/Scripts/fermion.exe") 'Uninstall retains downloaded engine'
