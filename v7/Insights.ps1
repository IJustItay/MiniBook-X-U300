param([ValidateSet('Battery','History','Security','Inventory','Network','Drivers','Devices','Pack','Updates','Thermal')][string]$View='Battery')
$ErrorActionPreference='Stop'
function Reading($label,[scriptblock]$read) {
    try {$value=& $read;if ($null -eq $value) {$value='Unavailable'}} catch {$value='Unavailable or restricted'}
    "$label    $value"
}
function Section($title,[scriptblock]$read) {
    "----  $title  ----"
    try {(& $read | Format-Table -AutoSize | Out-String -Width 180).Trim()} catch {"Unavailable. $($_.Exception.Message)"}
}
switch ($View) {
    Battery {
        $b=Get-CimInstance BatteryStatus -Namespace root/wmi | Where-Object Active | Select-Object -First 1
        if (!$b) {throw 'No active battery sensor.'}
        $w=if ($b.Discharging) {[double]$b.DischargeRate} else {-[double]$b.ChargeRate}
        if ([Math]::Abs($w) -gt 150000) {$w=$null}
        $mins=if ($w -gt 0 -and $b.RemainingCapacity -lt 150000) {[int](60*$b.RemainingCapacity/$w)}
        [pscustomobject]@{Watts=if($null -ne $w){$w/1000};Minutes=$mins;Remaining=$b.RemainingCapacity;AC=$b.PowerOnline}
    }
    History {
        $path=Join-Path ([IO.Path]::GetTempPath()) (([guid]::NewGuid().ToString('N'))+'.xml')
        try {
            & "$env:SystemRoot\System32\powercfg.exe" /batteryreport /xml /output $path | Out-Null
            if ($LASTEXITCODE) {throw 'Battery report unavailable.'}
            $doc=New-Object Xml.XmlDocument
            $doc.XmlResolver=$null
            $doc.Load($path)
            $b=$doc.GetElementsByTagName('Battery')[0]
            if (!$b -or $b.RelativeCapacity -ne '0') {throw 'Absolute capacity data unavailable.'}
            $design=[double]$b.DesignCapacity
            $full=[double]$b.FullChargeCapacity
            "Design  $design mWh     Full charge  $full mWh     Reported cycles  $($b.CycleCount)"
            if ($design -gt 0 -and $full -gt 0) {
                'Reported health  {0:P1}     Estimated wear  {1:P1}' -f ($full/$design),[Math]::Max(0.0,1-$full/$design)
            }
            'Battery firmware may round these values or omit cycle information.'
            'Recent battery sleep intervals over five minutes'
            $rows=foreach ($u in $doc.GetElementsByTagName('UsageEntry')) {
                if ($u.Ac -eq '0' -and $u.EntryType -in 'Suspend','ConnectedStandby','ModernStandby' -and [long]$u.Duration -ge 3000000000 -and $u.Discharge) {
                    $hours=[long]$u.Duration/36000000000
                    '{0}     {1:N1} h     {2} mWh     {3:N2} W' -f $u.LocalTimestamp,$hours,$u.Discharge,([double]$u.Discharge/1000/$hours)
                }
            }
            if ($rows) {$rows|Select-Object -Last 15} else {'No qualifying intervals recorded.'}
        } finally {if ([IO.File]::Exists($path)) {[IO.File]::Delete($path)}}
    }
    Thermal {
        Section 'Windows cooling devices' {Get-CimInstance Win32_Fan |Select-Object Name,Status,ActiveCooling,DesiredSpeed}
        Reading 'ACPI thermal zone' {
            $v=(Get-CimInstance MSAcpi_ThermalZoneTemperature -Namespace root/wmi | Select-Object -First 1).CurrentTemperature
            if ($v -gt 2300 -and $v -lt 4000) {'{0:N1} C (zone, not CPU)' -f ($v/10-273.15)}
        }
        'Blank speed fields mean Windows did not return a value. Use Fan Control for EC temperature and RPM.'
    }
    Security {
        Reading 'Defender real-time protection' {(Get-MpComputerStatus).RealTimeProtectionEnabled}
        Reading 'Secure Boot' {
            $v=(Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State').UEFISecureBootEnabled
            if ($null -ne $v) {[bool]$v}
        }
        Reading 'TPM ready' {(Get-Tpm).TpmReady}
        Section 'Firewall profiles' {Get-NetFirewallProfile |Select-Object Name,Enabled}
        'Status snapshot only. Review any warnings in Windows Security.'
    }
    Inventory {
        Section 'Startup' {Get-CimInstance Win32_StartupCommand|Select-Object Name,Location}
        Section 'Desktop apps' {
            Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
                Where-Object DisplayName|Sort-Object DisplayName|Select-Object DisplayName,Publisher,DisplayVersion
        }
        Section 'Packaged apps' {Get-AppxPackage|Sort-Object Name|Select-Object Name,Version}
        Section 'Non-Microsoft task folders' {Get-ScheduledTask |Where-Object TaskPath -notlike '\Microsoft\*'|Select-Object TaskPath,TaskName,State}
        Section 'Services' {Get-CimInstance Win32_Service |Sort-Object DisplayName |Select-Object DisplayName,StartMode,State}
    }
    Drivers {
        $hashes=@{}
        $csv="$PSScriptRoot\RP11D-manifest.csv"
        if (![IO.File]::Exists($csv)) {$csv="$PSScriptRoot\drivers.csv"}
        foreach($row in Import-Csv -LiteralPath $csv) {if($row.Path -like '*.inf'){$hashes[$row.SHA256]=$true}}
        $cache=@{}
        'Windows signature status and exact INF matches to the July RP11D pack. Other versions may be legitimate.'
        Section 'Installed drivers' {
            Get-CimInstance Win32_PnPSignedDriver |Where-Object DeviceName |ForEach-Object {
                $inf=$_.InfName
                if ($inf -match '^oem\d+\.inf$' -and !$cache.ContainsKey($inf)) {
                    try {$digest=(Get-FileHash -LiteralPath "$env:windir\INF\$inf").Hash
                        $cache[$inf]=if ($hashes[$digest]) {'Match'} else {'Other'}
                    } catch {$cache[$inf]='Unknown'}
                }
                [pscustomobject]@{Signed=$_.IsSigned;Pack=$cache[[string]$inf];INF=$inf;Version=$_.DriverVersion;Device=$_.DeviceName}
            } |Sort-Object Signed,Device
        }
    }
    Pack {
        if (!(Test-Path -LiteralPath "$PSScriptRoot\U300.zip")) {throw 'Offline driver pack available on custom ISO installations only.'}
        & "$PSScriptRoot\Drivers.ps1" -VerifyOnly
    }
    Network {
        Section 'Established TCP connections on this PC' {
            Get-NetTCPConnection -State Established |ForEach-Object {
                $p=Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
                [pscustomobject]@{Application=$p.ProcessName;PID=$_.OwningProcess;Remote=$_.RemoteAddress;Port=$_.RemotePort}
            } |Sort-Object Application
        }
    }
    Devices {
        Section 'Device status and reported faults' {
            Get-PnpDevice -PresentOnly | Where-Object {$_.Status -ne 'OK' -or $_.Class -in 'Camera','Media','AudioEndpoint','Sensor','Bluetooth','Net','Battery','Keyboard','Mouse','Display' -or $_.FriendlyName -match 'touch|fan|accelerometer'} |
                Sort-Object Status,Class |Select-Object Status,Class,FriendlyName
        }
    }
    Updates {
        $ProgressPreference='SilentlyContinue'
        $r=(Invoke-RestMethod 'https://raw.githubusercontent.com/IJustItay/MiniBook-X-U300/main/v7/Version.txt' -TimeoutSec 20).Trim()
        $current=Get-Content -LiteralPath "$PSScriptRoot\Version.txt"
        "Installed  $current     Published  $r"
        if ([version]$r -gt [version]$current) {'Update available. Download Setup and choose Control panel only.'} else {'Up to date.'}
        'Use Windows Update > Advanced options > Optional updates to review driver updates.'
    }
}
