$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
if ($identity.IsSystem) { throw 'ChitChat is per-user; run Chocolatey as the intended installing user, not SYSTEM.' }
if (-not [Environment]::Is64BitOperatingSystem) { throw 'ChitChat requires 64-bit Windows.' }
$ownerFile = Join-Path $env:ChocolateyInstall '.chitchat-installing-user.sid'
if ((Test-Path $ownerFile) -and (Get-Content $ownerFile -Raw).Trim() -ne $identity.User.Value) {
    throw 'Run ChitChat Chocolatey operations as the original installing user.'
}
$app = Join-Path $env:LOCALAPPDATA 'Programs\chitchat-sonnet'
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\chitchat-sonnet'
