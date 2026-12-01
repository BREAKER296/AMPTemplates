# Open2077 AMP helper (Windows)
#   open2077-tools.ps1 install <download-url or empty>
#   open2077-tools.ps1 access  <invite codes, comma separated> <applications true|false>
# Part of https://github.com/BREAKER296/AMPTemplates
param([string]$Mode, [string]$Arg1 = '', [string]$Arg2 = '')

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-Location -Path $PSScriptRoot

function Install-Server([string]$URL) {
    $VER = ''
    if (-not $URL) {
        Write-Output 'No download URL set - looking up latest stable build on open2077.net/host...'
        $ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
        foreach ($p in 'https://open2077.net/host', 'https://open2077.net/en/host', 'https://open2077.net/de/host') {
            try { $h = (Invoke-WebRequest -UseBasicParsing -UserAgent $ua -Uri $p).Content } catch { $h = '' }
            $h = $h.Replace('/', '/').Replace('/', '/').Replace('\/', '/').Replace('&#43;', '+').Replace('%2B', '+').Replace('%2b', '+')
            $m = [regex]::Match($h, 'https://cdn[.]open77[.]dev/server/[^"<> ]+-win-x64[.]zip')
            if ($m.Success) { $URL = $m.Value; break }
            Write-Output "  ${p}: $($h.Length) bytes received, no Windows build link found"
        }
        if ($URL) { Write-Output "Latest build: $URL" } else { Write-Output 'Could not detect latest build automatically' }
    }
    if ($URL) {
        $VER = Split-Path (Split-Path $URL -Parent) -Leaf
        $cur = ''
        if (Test-Path '.open77-version') { $cur = (Get-Content '.open77-version' -Raw).Trim() }
        if ((Test-Path 'Open77.Server.exe') -and ($cur -eq $VER)) {
            Write-Output "Open77 server $VER is already installed - skipping download"
        } else {
            Write-Output "Downloading Open77 server $VER..."
            try { Invoke-WebRequest -UseBasicParsing -Uri $URL -OutFile 'open77-server.zip' -ErrorAction Stop }
            catch { Write-Output 'Download failed - check the Windows Download URL'; exit 1 }
        }
    }
    $a = Get-ChildItem -Filter *.zip | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $a) {
        if (Test-Path 'Open77.Server.exe') { exit 0 }
        Write-Output 'No server found. Set the Windows Download URL or upload the server .zip to the serverfiles folder.'; exit 1
    }
    Write-Output "Extracting $($a.Name)..."
    Expand-Archive -Path $a.FullName -DestinationPath . -Force
    Remove-Item $a.FullName -Force
    if (-not (Test-Path 'Open77.Server.exe')) {
        $e = Get-ChildItem -Recurse -Depth 3 -Filter Open77.Server.exe | Select-Object -First 1
        if ($e) { $d = $e.DirectoryName; Copy-Item -Path (Join-Path $d '*') -Destination . -Recurse -Force; Remove-Item $d -Recurse -Force }
    }
    if ($VER) { Set-Content -Path '.open77-version' -Value $VER }
    if (Test-Path 'Open77.Server.exe') { Write-Output "Open77 server installed" } else { Write-Output 'Open77.Server.exe not found after extraction'; exit 1 }
}

function Set-Access([string]$Codes, [string]$Apps) {
    $F = 'resources/system/open77_preflight/config.lua'
    if (-not (Test-Path $F)) { Write-Output "$F not found - invite codes not applied"; exit 0 }
    $list = ($Codes -replace '[^A-Za-z0-9,_-]', '').Split(',') | Where-Object { $_ } | ForEach-Object { '"' + $_ + '"' }
    $appsLua = if ($Apps -match '^(?i:true|1)$') { 'true' } else { 'false' }
    $lines = Get-Content $F
    $out = New-Object System.Collections.Generic.List[string]
    $skip = $false
    foreach ($l in $lines) {
        if ($l -like '*AMP-MANAGED-BEGIN*' -and $l -like '*AMP-MANAGED-END*') { continue }
        if ($l -like '*AMP-MANAGED-BEGIN*') { $skip = $true; continue }
        if ($skip) { if ($l -like '*AMP-MANAGED-END*') { $skip = $false }; continue }
        $out.Add($l)
    }
    $out.Add('-- AMP-MANAGED-BEGIN (set in AMP: Open2077 > Access)')
    $out.Add('PreflightConfig = PreflightConfig or {}')
    $out.Add('PreflightConfig.whitelist = PreflightConfig.whitelist or {}')
    $out.Add("PreflightConfig.whitelist.inviteCodes = { $($list -join ',') }")
    $out.Add("PreflightConfig.whitelist.applications = $appsLua")
    $out.Add('-- AMP-MANAGED-END')
    Set-Content -Path $F -Value $out
    Write-Output "Invite codes applied to $F (codes: $(@($list).Count), applications: $appsLua)"
}

switch ($Mode) {
    'install' { Install-Server $Arg1 }
    'access'  { Set-Access $Arg1 $Arg2 }
    default   { Write-Output 'usage: open2077-tools.ps1 install <url> | access <codes> <true|false>'; exit 1 }
}
