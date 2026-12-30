param([Parameter(Mandatory)][ValidateSet('Toolkit','Winhance','Setup')][string]$Package)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$path=Join-Path ([Environment]::GetFolderPath('UserProfile')) ('Downloads\MiniBook-'+[guid]::NewGuid().ToString('N').Substring(0,8))
$null=New-Item -ItemType Directory -Path $path
switch ($Package) {
    Toolkit {
        $url='https://github.com/geladons/minibook-toolkit/releases/download/v0.17.3/minibook-toolkit-0.17.3-setup.exe'
        $expected='9919c298a110d0842a847c5ca2e73e4453d9b3db3a8c3e54e7885f7055417772'
    }
    Winhance {
        $url='https://github.com/memstechtips/winhance/releases/download/v26.12.20/Winhance.Installer.exe'
        $expected='1007332698ca26afb558cf424a7c9fdb1a63acab7b75803a96ff315789d4c2e6'
    }
    Setup {
        $base='https://raw.githubusercontent.com/IJustItay/MiniBook-X-U300/main'
        $url="$base/downloads/MiniBook-Setup.zip"
        $expected=(Invoke-RestMethod "$base/downloads/MiniBook-Setup.sha256" -TimeoutSec 15).Trim()
        if ($expected -notmatch '^[0-9A-Fa-f]{64}$') {throw 'Invalid release checksum.'}
    }
}
$dest=Join-Path $path ([uri]$url).Segments[-1]
$tmp=$dest+'.partial'
try {
    & "$env:SystemRoot\System32\curl.exe" --silent --show-error --fail --location --proto '=https' --proto-redir '=https' --max-time 300 --output $tmp $url
    if ($LASTEXITCODE -or (Get-FileHash -LiteralPath $tmp).Hash -ne $expected) {throw 'Download failed or unexpected checksum.'}
    Set-Content -LiteralPath $tmp -Stream Zone.Identifier -Encoding Ascii -Value @('[ZoneTransfer]','ZoneId=3')
    [IO.File]::Move($tmp,$dest)
    "Verified SHA-256. Review the publisher before opening this file."
    $dest
} finally {if ([IO.File]::Exists($tmp)) {[IO.File]::Delete($tmp)}}
