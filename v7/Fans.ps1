# Optional, separately downloaded upstream software. No EC access from this script.
param([ValidateSet('Inspect','Prepare','Open','Profile','Stage')][string]$Action='Inspect',
      [string]$Folder,[string]$Profile)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$bios=Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS'
$cpu=(Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString
$match=$bios.SystemManufacturer -like 'CHUWI*' -and $bios.SystemProductName.Trim() -eq 'MiniBook X' -and
    $cpu -match '\bU300\b' -and $bios.BIOSVersion -eq 'ZW.RP11D.26060101.009'
$parent=[Environment]::GetFolderPath('ProgramFiles')
$homeDir=Join-Path $parent 'MiniBook Fan V291'
$exe='FanControl.exe'
$dll='FanControl.MiniBookXU300.dll'
$files=@(
    @{Url='https://github.com/Rem0o/FanControl.Releases/releases/download/V291/FanControl_291_net_4_8.zip';Hash='718AF5B7424BE90A69B13AF0A7977EFF333467B14B002D7C21FDAA845FECB4BE'}
    @{Url='https://github.com/moneytoo/FanControl.MiniBookXU300/releases/download/v0.1/FanControl.MiniBookXU300.zip';Hash='117BEBEEDE4AE54DE7BCE9FFC8B20F593FFC87DFF549C45D92D19813E3323204'}
)
function Verify($path,$hash) {
    if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint -or
        (Get-FileHash -LiteralPath $path).Hash -ne $hash) {throw "Unexpected file. Check $path"}
}
function Verify-Install($dir) {
    foreach($item in $dir,"$dir\Plugins") {
        if ((Get-Item -LiteralPath $item -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {throw 'Unexpected folder link.'}
    }
    Verify "$dir\$exe" '21BE5BFE5F3ED63896C1EEA2E6EFFED19FB9D8A4ADD46B6B3D76856D3E46D193'
    Verify "$dir\Plugins\$dll" 'E6260B6D95B75C1F08A02BB60D520E253982774687BE458C0A38870834987C08'
}
$driver=Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Services\PawnIO'
$ready=$false
if (Test-Path -LiteralPath $homeDir) {Verify-Install $homeDir;$ready=$true}
if ($Action -eq 'Inspect') {
    return [pscustomobject]@{Compatible=$match;BIOS=$bios.BIOSVersion;Prepared=$ready;PawnIO=$driver;Running=[bool](Get-Process FanControl -ErrorAction SilentlyContinue)}
}
if (!$match) {throw 'Fan plugin restricted to the tested CHUWI MiniBook X U300 BIOS.'}
if ($Action -in 'Stage','Prepare') {
    if ($Action -eq 'Stage') {
        if (!$Folder -or ![IO.Path]::IsPathRooted($Folder)) {throw 'Choose a test folder.'}
        $homeDir=$Folder
        $parent=Split-Path $Folder
    } elseif ($ready) {return}
    if (Test-Path -LiteralPath $homeDir) {throw 'Destination already exists.'}
    $work=Join-Path $parent ('FanStage-'+[guid]::NewGuid().ToString('N'))
    $null=New-Item -Path $work -ItemType Directory
    try {
        foreach ($i in 0,1) {
            $zip="$work\$i.zip"
            Invoke-WebRequest -UseBasicParsing -Uri $files[$i].Url -OutFile $zip -TimeoutSec 150
            Verify $zip $files[$i].Hash
            $dest=if ($i) {"$work\App\Plugins"} else {"$work\App"}
            Expand-Archive -LiteralPath $zip -DestinationPath $dest
        }
        Verify-Install "$work\App"
        [IO.Directory]::Move("$work\App",$homeDir)
        'Verified Fan Control V291 and MiniBook plugin v0.1. Nothing was started.'
    } finally {
        if ((Split-Path $work -Parent) -eq $parent -and (Split-Path $work -Leaf) -match '^FanStage-[a-f0-9]{32}$' -and
            !((Get-Item -LiteralPath $work).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Remove-Item -LiteralPath $work -Recurse -Force
        }
    }
    return
}
if (!$ready -or !$driver) {throw 'Prepare the verified plugin and install PawnIO from its publisher first.'}
if (Get-Service -Name 'minibook-toolkit-hw','power-mode-hw' -ErrorAction SilentlyContinue | Where-Object Status -ne 'Stopped') {
    throw 'Stop the Toolkit hardware service before starting Fan Control.'
}
foreach ($other in Get-Process FanControl -ErrorAction SilentlyContinue) {
    if ($other.Path -ne "$homeDir\$exe") {throw 'Another Fan Control instance is running.'}
}
$argsText='-w'
if ($Action -eq 'Profile') {
    if ($Profile -notmatch '^[a-zA-Z0-9 _-]{1,60}\.json$' -or ![IO.File]::Exists("$homeDir\Configurations\$Profile")) {throw 'Select a saved Fan Control configuration.'}
    $argsText+=' -c "'+$Profile+'"'
}
Start-Process -FilePath "$homeDir\$exe" -WorkingDirectory $homeDir -ArgumentList $argsText
