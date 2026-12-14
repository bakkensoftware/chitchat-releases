. "$PSScriptRoot/account.ps1"
if (Test-Path "$app/uninstall.exe") {
    Uninstall-ChocolateyPackage -PackageName chitchat -FileType exe -SilentArgs '/S' -File "$app/uninstall.exe" -ValidExitCodes @(0)
    $deadline = (Get-Date).AddSeconds(30)
    while (((Test-Path $key) -or (Test-Path "$app/uninstall.exe")) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 200 }
    if ((Test-Path $key) -or (Test-Path "$app/uninstall.exe")) { throw 'ChitChat removal did not finish.' }
}
if (Test-Path $ownerFile) { Remove-Item -LiteralPath $ownerFile }
