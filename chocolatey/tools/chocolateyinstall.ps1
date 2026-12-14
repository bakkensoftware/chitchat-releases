. "$PSScriptRoot/account.ps1"
if ($env:chocolateyInstallArguments -or $env:chocolateyInstallOverride -eq 'true') { throw 'Custom installer arguments are unsupported by this per-user package.' }
if (((Test-Path $app) -or (Test-Path $key)) -and -not (Test-Path $ownerFile)) { throw 'An existing ChitChat installation uses another channel; remove that application before installing this package. Retained user data is safe.' }
Install-ChocolateyPackage -PackageName chitchat -FileType exe -SilentArgs '/S' -ValidExitCodes @(0) `
    -Url64bit 'https://github.com/bakkensoftware/chitchat-releases/releases/download/v__VERSION__/chitchat-setup-__VERSION__.exe' `
    -Checksum64 '__SHA256__' -ChecksumType64 sha256
if ((Get-ItemProperty $key).DisplayVersion -ne '__VERSION__.0') { throw 'Installed ChitChat version does not match the package.' }
Set-Content $ownerFile $identity.User.Value -Encoding ascii
