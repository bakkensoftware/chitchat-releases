param([ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$api = 'https://api.github.com/repos/bakkensoftware/chitchat-releases/releases'
$release = Invoke-RestMethod $(if ($Version) { "$api/tags/v$Version" } else { "$api/latest" })
$Version = $release.tag_name -replace '^v',''
if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw 'Expected a stable release version.' }
$asset = @($release.assets | Where-Object name -eq "chitchat-setup-$Version.exe")
if ($asset.Count -ne 1 -or $asset[0].digest -notmatch '^sha256:([a-fA-F0-9]{64})$') { throw 'Expected one checksummed official installer.' }
$hash = $Matches[1].ToUpperInvariant()
$out = Join-Path $root 'out/chocolatey'
New-Item -ItemType Directory -Path "$out/package/tools" -Force | Out-Null
foreach ($file in Get-ChildItem "$root/chocolatey" -Recurse -File) {
    $relative = [IO.Path]::GetRelativePath("$root/chocolatey", $file.FullName)
    $text = (Get-Content $file.FullName -Raw).Replace('__VERSION__',$Version).Replace('__SHA256__',$hash)
    Set-Content (Join-Path "$out/package" $relative) $text -Encoding utf8NoBOM
}
choco pack "$out/package/chitchat.nuspec" --output-directory $out
if ($LASTEXITCODE) { throw 'Chocolatey pack failed.' }
Set-Content "$out/version.txt" $Version
