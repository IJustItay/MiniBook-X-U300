param([ValidateSet(64,96,128,192)][int]$GiB=96,[switch]$NoPause)
$ErrorActionPreference='Stop'
$drive=$env:SystemDrive.Substring(0,1)
function Read-Machine {
    $v=@{UEFI='Unknown';Secure='Unknown';Crypto='Unknown';Hibernation='Unknown';Fast='Unknown';Style='Unknown';Disk='Unknown';Free=$null;Extent=$null;Shrink=$null;ESP='Unknown';Target='Unknown'}
    try {
        $cpu=[Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0','ProcessorNameString','')
        if ($cpu -match '\bU300\b') {$v.Target='Intel U300'} else {$v.Target='Check model'}
    } catch {}
    try {
        if (-not ('MiniBook.Firmware' -as [type])) {
            Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
namespace MiniBook {
  public static class Firmware {
    [DllImport("kernel32.dll")] public static extern bool GetFirmwareType(out uint kind);
  }
}
'@
        }
        [uint32]$kind=0
        if ([MiniBook.Firmware]::GetFirmwareType([ref]$kind)) {
            if ($kind -eq 2) {$v.UEFI='UEFI'} elseif ($kind -eq 1) {$v.UEFI='Legacy'}
        }
    } catch {}
    try {
        $flag=Confirm-SecureBootUEFI -ErrorAction Stop
        if ($null -ne $flag) { $v.Secure=if ($flag) {'On'} else {'Off'} }
    } catch {}
    try {
        $osPart=Get-Partition -DriveLetter $drive -ErrorAction Stop
        $disk=Get-Disk -Number $osPart.DiskNumber -ErrorAction Stop
        $v.Disk="$($disk.Number)   $([math]::Round($disk.Size/1GB)) GiB"
        $v.Style=[string]$disk.PartitionStyle
        if ($null -ne $disk.LargestFreeExtent) {$v.Extent=[math]::Floor($disk.LargestFreeExtent/1MB)}
        $efi=@(Get-Partition -DiskNumber $disk.Number | Where-Object { $_.GptType -eq '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}' })
        $v.ESP=if ($efi.Count) {(($efi | ForEach-Object { "partition $($_.PartitionNumber) ($([math]::Round($_.Size/1MB)) MiB)" }) -join ', ')} else {'Not found on this disk'}
        $range=Get-PartitionSupportedSize -DriveLetter $drive -ErrorAction Stop
        if ($range.SizeMin -gt 0 -and $range.SizeMin -le $osPart.Size) {$v.Shrink=[math]::Floor(($osPart.Size-$range.SizeMin)/1MB)}
    } catch {}
    try { $v.Free=[math]::Floor(([IO.DriveInfo]::new($env:SystemDrive+'\')).AvailableFreeSpace/1MB) } catch {}
    try {
        $enc=Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop
        if ($enc.VolumeStatus) {$v.Crypto=[string]$enc.VolumeStatus}
        if ([string]$enc.VolumeStatus -eq 'FullyDecrypted') {$v.Crypto='FullyDecrypted'}
    } catch {
        try {
            $vol=Get-CimInstance -Namespace 'root/CIMV2/Security/MicrosoftVolumeEncryption' -Class Win32_EncryptableVolume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction Stop
            if ($null -ne $vol.ConversionStatus) {
                $v.Crypto=if ($vol.ConversionStatus -eq 0) {'FullyDecrypted'} else {'Encrypted or in transition'}
            }
        } catch {}
    }
    try {
        $hib=[Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Power','HibernateEnabled',$null)
        $file=Test-Path -LiteralPath ($env:SystemDrive+'\hiberfil.sys') -PathType Leaf -ErrorAction Stop
        if ($file -or $hib -eq 1){$v.Hibernation='On'} elseif ($hib -eq 0) {$v.Hibernation='Off'}
        $fast=[Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager\Power','HiberbootEnabled',$null)
        if($v.Hibernation -eq 'Off' -or $fast -eq 0) {$v.Fast='Off'} elseif ($fast -eq 1) {$v.Fast='On'}
    } catch {}
    return $v
}
function Format-Plan($v,[int]$Size) {
    $mb=$Size*1024
    $hold=@()
    foreach ($test in @(@('UEFI','UEFI'),@('Style','GPT'),@('Secure','Off'),@('Crypto','FullyDecrypted'),@('Hibernation','Off'),@('Fast','Off'),@('Target','Intel U300'))) {
        if ($v[$test[0]] -ne $test[1]) { $hold+=$test[0] }
    }
    'MINIBOOK X   /   Windows + CachyOS GNOME'
    'Read-only review. This tool does not change drives or boot settings.'
    ''
    "CPU                  $($v.Target)"
    "Firmware             $($v.UEFI)     Secure Boot   $($v.Secure)"
    "OS disk              $($v.Disk)     $($v.Style)"
    "Existing EFI         $($v.ESP)    Preserve all existing partitions."
    "Windows encryption   $($v.Crypto)"
    "Hibernation          $($v.Hibernation)     Fast Startup   $($v.Fast)"
    'Unknown means not verified. A suspended BitLocker volume is still encrypted.'
    ''
    foreach ($item in @(@('Free','Free space within Windows'),@('Shrink','Reported shrink limit'),@('Extent','Largest unallocated region'))) {
        $num=$v[$item[0]]
        $value=if ($null -ne $num) {"$num MiB"} else {'Unknown'}
        '{0,-29} {1}' -f $item[1],$value
    }
    ''
    if ($v.ESP -notmatch '^partition \d+ \(\d+ MiB\)$') { $hold+='EFI layout' }
    if ($null -ne $v.Extent -and $v.Extent -ge $mb) {
        "Check the existing $Size GiB or larger unallocated region before shrinking anything."
        if ($null -eq $v.Free -or $v.Free -lt 30720) { $hold+='Windows reserve' }
    } elseif ($null -ne $v.Shrink -and $null -ne $v.Free -and $v.Shrink -ge $mb -and ($v.Free-$mb) -ge 30720) {
        "Potential shrink amount in Disk Management for $Size GiB = $mb MB."
        'This estimate keeps at least 30 GiB free on Windows. Recheck before changes.'
    } else {
        $hold+='Space'
        'The plan cannot confirm sufficient space with a 30 GiB Windows reserve.'
        'Check Disk Management or select a smaller target. Do not force a resize.'
    }
    if ($hold.Count) { 'STOP and review before proceeding - '+($hold -join ', ') }
    else {'Readings match the guide. Confirm backups and the partition map yourself.'}
    ''
    "Suggested layout only in new unallocated space ($Size GiB total)"
    '  4096 MiB     FAT32   /boot   boot flag   new Linux EFI partition'
    "  Remaining    Btrfs   /       about $($Size-4) GiB for GNOME and files"
    '  UEFI / Limine / GNOME only. Never format a Windows partition.'
    ''
    'Read the Dual boot guide first. Back up Windows and its recovery key.'
    'This check cannot verify backups, hidden partitions, CSM, USB media or Linux drivers.'
}
Format-Plan (Read-Machine) $GiB
if (!$NoPause) { $null=Read-Host 'Press Enter to close' }
