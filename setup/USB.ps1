param([Parameter(Mandatory)][string]$Image,[switch]$VerifyOnly)
$ErrorActionPreference='Stop'
if ($Image -notmatch '^[a-zA-Z]:\\.*\.iso$' -or ![IO.File]::Exists($Image+'.sha256')) {throw 'Select a local MiniBook ISO with its .sha256 file.'}
$sum=([IO.File]::ReadAllText($Image+'.sha256') -split '\s+')[0]
if ($sum -notmatch '^[a-fA-F0-9]{64}$' -or (Get-FileHash -LiteralPath $Image).Hash -ne $sum) {throw 'ISO checksum mismatch.'}
$dir=Join-Path $env:LOCALAPPDATA 'MiniBook\USB'
$null=[IO.Directory]::CreateDirectory($dir)
$path=Join-Path $dir 'rufus-4.16p.exe'
if (![IO.File]::Exists($path)) {
    $tmp=Join-Path $dir ([guid]::NewGuid().ToString('N')+'.partial')
    try {
        & "$env:SystemRoot\System32\curl.exe" --fail --silent --show-error --proto '=https' --proto-redir '=https' -L --max-time 120 -o $tmp https://github.com/pbatard/rufus/releases/download/v4.16/rufus-4.16p.exe
        if ($LASTEXITCODE -or (Get-FileHash -LiteralPath $tmp).Hash -ne '8351a56c134aa6dd26a930d702cc3fd57f11ef90b17e55a8de960d5a73d46cfc') {throw 'Rufus download verification failed.'}
        Set-Content -LiteralPath $tmp -Stream Zone.Identifier -Encoding Ascii -Value @('[ZoneTransfer]','ZoneId=3')
        [IO.File]::Move($tmp,$path)
    } finally {if ([IO.File]::Exists($tmp)) {[IO.File]::Delete($tmp)}}
}
if ((Get-FileHash -LiteralPath $path).Hash -ne '8351a56c134aa6dd26a930d702cc3fd57f11ef90b17e55a8de960d5a73d46cfc' -or
    (Get-AuthenticodeSignature -LiteralPath $path).Status -ne 'Valid') {throw 'Rufus signature or hash failed.'}
if ($VerifyOnly) {return 'Verified ISO and signed Rufus. No disk operation.'}
Start-Process -FilePath $path -WorkingDirectory $dir -ArgumentList ('-i "'+$Image+'"')
