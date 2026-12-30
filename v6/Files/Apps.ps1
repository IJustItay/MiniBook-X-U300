param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('Catalog','Plan','Download','Install','Linux','Verify','CheckFile')][string]$Mode,
    [string]$Pick='',
    [string]$Path=''
)
$ErrorActionPreference='Stop'
# Package identities and publisher release assets form a closed list.
function New-Tool($Name,$Group,$Id,$Hint) {
    [pscustomobject]@{Name=$Name;Group=$Group;Id=$Id;Hint=$Hint}
}
$apps=@(
    New-Tool 'ArtCraft Launcher' 'Creative' 'launcher' 'Craft apps including PhotoCraft, VectorCraft and PdfCraft'
    New-Tool 'ArtCraft Studio' 'Creative' 'studio' 'AI images and video. Online features can require an account or credits.'
    New-Tool 'Krita' 'Creative' 'KDE.Krita' 'Drawing and painting'
    New-Tool 'Inkscape' 'Creative' 'Inkscape.Inkscape' 'Vector illustration'
    New-Tool 'GIMP' 'Creative' 'GIMP.GIMP.3' 'Photo editing'
    New-Tool 'Blender' 'Creative' 'BlenderFoundation.Blender' '3D modeling. Heavy scenes may be slow on integrated graphics.'
    New-Tool 'Audacity' 'Creative' 'Audacity.Audacity' 'Record and edit audio'
    New-Tool 'ShareX' 'Creative' 'ShareX.ShareX' 'Screenshots and screen recording'
    New-Tool 'Firefox' 'Daily' 'Mozilla.Firefox' 'Web browser'
    New-Tool 'VLC' 'Daily' 'VideoLAN.VLC' 'Local video and audio'
    New-Tool 'SumatraPDF' 'Daily' 'SumatraPDF.SumatraPDF' 'Light PDF and ebook reader'
    New-Tool 'LibreOffice' 'Daily' 'TheDocumentFoundation.LibreOffice' 'Documents, presentations and spreadsheets'
    New-Tool 'Obsidian' 'Daily' 'Obsidian.Obsidian' 'Local notes and Markdown'
    New-Tool 'LocalSend' 'Daily' 'LocalSend.LocalSend' 'Transfer files over a local network'
    New-Tool '7-Zip' 'Tools' '7zip.7zip' 'Archives'
    New-Tool 'PowerToys' 'Tools' 'Microsoft.PowerToys' 'Windows productivity utilities'
    New-Tool 'VS Code' 'Tools' 'Microsoft.VisualStudioCode' 'Code editor'
    New-Tool 'Everything' 'Tools' 'voidtools.Everything' 'Fast file name search'
    New-Tool 'Rufus' 'Tools' 'Rufus.Rufus' 'Create bootable USB media. Writing erases the selected USB.'
)
$direct=@{
    launcher=@('https://github.com/storytold/craft-launcher/releases/download/v0.21.3/artcraft-launcher-0.21.3-windows-x64.msi','acac44bfcac1bd668ce1951666647fd84309200db480e382e20004b49d9d3d9b')
    studio=@('https://github.com/storytold/artcraft/releases/download/artcraft-v0.41.1/ArtCraft_0.41.1_x64-setup.exe','fb80cad705a182fdd7bbc17bb2bd34f1bd74561c539d97e69ba6143b616ab038')
    linux=@('https://mirror.cachyos.org/ISO/desktop/261123/cachyos-desktop-linux-261123.iso','bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec')
}
$older='959f6577f45e25ee9fd8c220fd221b08e4ea79412c7315c0f922dd6d86d5e33c'
function Test-Image([string]$File) {
    if ([IO.Path]::GetExtension($File) -ne '.iso' -or !(Test-Path -LiteralPath $File -PathType Leaf)) {throw 'Select a desktop ISO file.'}
    $sum=(Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash
    if ($sum -eq $direct.linux[1]) {return 'Verified CachyOS Desktop 261123 against the built-in SHA-256.'}
    if ($sum -eq $older) {return 'Verified CachyOS Desktop 260809. Consider the newer image for hardware support.'}
    return "Unknown image. No match for 261123 or 260809. Compare with the publisher before use. SHA-256 = $sum"
}
function Get-Release([string]$Id,[string]$Folder) {
    $pair=$direct[$Id]
    $name=([uri]$pair[0]).Segments[-1]
    $dest=Join-Path $Folder $name
    $tmp=$dest+'.partial'
    & "$env:SystemRoot\System32\curl.exe" --proto '=https' --proto-redir '=https' --fail --location --retry 2 --connect-timeout 20 --output $tmp $pair[0]
    if ($LASTEXITCODE -ne 0) { throw 'Download failed. Check the connection or use the official website.' }
    if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne $pair[1]) {throw 'Checksum mismatch. Discard the partial file.'}
    if ($Id -ne 'linux') { Set-Content -LiteralPath $tmp -Stream Zone.Identifier -Value @('[ZoneTransfer]','ZoneId=3') -Encoding Ascii }
    [IO.File]::Move($tmp,$dest)
    Write-Host "Verified $name" -ForegroundColor Green
}
if ($Mode -eq 'Catalog') {return $apps}
if ($Mode -eq 'CheckFile') {return Test-Image $Path}
if ($Mode -eq 'Verify') {
    Add-Type -AssemblyName PresentationFramework
    $dialog=New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Filter='Disk images (*.iso)|*.iso'
    if ($dialog.ShowDialog()) {
        Write-Host 'Checking the selected file locally...'
        Write-Host (Test-Image $dialog.FileName)
        $null=Read-Host 'Press Enter to close'
    }
    return
}
if ($Mode -eq 'Linux') {
    $queue=@(New-Tool 'CachyOS Desktop 261123' 'Linux' 'linux' '')
} else {
    if ($Pick -notmatch '^\d{1,2}(,\d{1,2})*$') { throw 'Select apps in MiniBook Control.' }
    $indexes=@($Pick.Split(',') | ForEach-Object {[int]$_} | Sort-Object -Unique)
    if ($indexes[-1] -ge $apps.Count) {throw 'App is not in this catalog.'}
    $queue=@($apps[$indexes])
}
if ($Mode -eq 'Plan') { return $queue }
$needsFolder=$Mode -ne 'Install' -or @($queue | Where-Object { $direct.ContainsKey($_.Id) }).Count -gt 0
if ($needsFolder) {
    $downloads=Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Downloads'
    $folder=Join-Path $downloads ('MiniBook-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,5))
    $null=New-Item -ItemType Directory -Path $folder
    Write-Host "Downloads go to $folder"
}
$failed=@()
foreach ($item in $queue) {
    try {
        Write-Host "`n$($item.Name)" -ForegroundColor Cyan
        if ($direct.ContainsKey($item.Id)) {
            Get-Release $item.Id $folder
            continue
        }
        $winget=Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (!(Test-Path -LiteralPath $winget)) {throw 'WinGet unavailable. Install or update App Installer from the Microsoft Store.'}
        if ($Mode -eq 'Install') {
            & $winget install --id $item.Id --exact --source winget --no-upgrade
        } else {
            & $winget download --id $item.Id --exact --source winget --download-directory $folder
        }
        if ($LASTEXITCODE -ne 0) {throw "WinGet returned $LASTEXITCODE. Check its message above."}
    } catch {
        $failed+=$item.Name
        Write-Warning $_.Exception.Message
    }
}
if ($needsFolder) {Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList ('"'+$folder+'"')}
if ($failed.Count) {Write-Warning ('Review these items before retrying - '+($failed -join ', '))}
else {Write-Host 'Finished. Downloaded installers are not run automatically.'}
$null=Read-Host 'Press Enter to close'
