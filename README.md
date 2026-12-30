# MiniBook X U300

Windows 11 setup tools and MiniBook Control for the **CHUWI MiniBook X U300 (RP11D)**. This community project includes battery profiles, privacy controls, driver repair, an optional app installer, dual-boot checks and a 50/60 Hz screen switch.

[Download v6](https://github.com/IJustItay/MiniBook-X-U300/releases/tag/v6) · [Setup guide](Start%20here%20v6.txt) · [Timing measurements](panel/Timing%20results.txt) · [Dual boot](Dual%20boot.txt)

> **Before installing**  
> The v6 answer file creates a local **MiniBook administrator with a blank password** and signs in once for setup. Anyone with physical access can use it. Set a password immediately after setup. Back up your files and recovery key first. This project is intended for the U300 model only.

## Choose your starting point

| Starting point | What to use |
| --- | --- |
| Existing MiniBook project v3, v4 or v5 installation | [v6 update ZIP](MiniBook-U300-Update-v6.zip). Extract it, close MiniBook Control and run Update.cmd as administrator. The updater verifies file hashes and backs up previous controls. It leaves the existing Windows account alone. |
| New installation | Follow the [local media instructions](#build-local-installation-media) below with your own Windows 11 installation files and matching drivers. |
| Linux or dual boot | Read the [dual-boot guide](Dual%20boot.txt) and review the [GNOME helper](linux/minibook-gnome.sh) before use. |
| Development | Start in [v6](v6). The older updates and guides are retained for reference. |

## Internal display

New installations start at **50 Hz**. Choose **Device → 60 Hz** in MiniBook Control with only the built-in panel connected. Keep the mode only if the picture stays clear. Press Esc or wait 35 seconds to cancel. After confirmation, a scheduled task checks and reapplies the timing at sign-in.

Choose **50 Hz** to remove the task, then restart Windows to reset the graphics driver fully. To cancel automatic switching, hold Esc at sign-in and through the first 25 seconds on the desktop.

The experimental switch checks the monitor data, BIOS ZW.RP11D.26060101.009 and Intel driver 32.0.101.7085. One U300 measured about 60 Hz at 165.920 MHz. Windows declined every higher candidate in the [validation results](panel/Timing%20validation.csv). No higher timing was applied. Physical panel limits remain unknown.

## Build local installation media

Windows, vendor drivers and activation keys are separate. Use PowerShell 7.2 or newer on Windows x64. Download and extract this project's source archive. Keep the original file bytes intact for the updater checks.

1. Obtain [Windows 11 x64](https://www.microsoft.com/software-download/windows11) and the matching CHUWI RP11D U300 driver package dated 2026-07-20. See the end of the [guide](Start%20here%20v6.txt) for the original input hashes. Use a Windows edition you are licensed to run.
2. Extract the driver package. If it contains nested archives, extract those into the same directory tree. The builder selects files by SHA-256 using [the driver manifest](bootstrap/drivers.csv). An existing project's verified U300.zip works directly.
3. From the project root, run the command below with a new output directory outside the repository.

~~~powershell
.\New-MiniBookMedia.ps1 -Drivers C:\Drivers\RP11D -Output C:\Build\MiniBook
~~~

This creates a setup overlay. Copy **the contents of Media** onto a prepared Windows 11 installer USB, merging the sources folder. Check that Autounattend.xml is at the drive root and no other answer file is present. The command never formats a USB or installs Windows.

For a local bootable ISO, mount the original Microsoft ISO and install the Windows ADK Deployment Tools. Supply the mounted drive and Oscdimg path, using a fresh output directory.

~~~powershell
.\New-MiniBookMedia.ps1 -Drivers C:\Drivers\RP11D -Output C:\Build\NewISO `
  -WindowsMedia D:\ -Oscdimg 'C:\Program Files (x86)\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe'
~~~

The local build preserves the source Windows image layout. Use a USB creation tool that handles large Windows image files. The historical [v6 image patcher](v6/Build-Iso.ps1) requires the exact private v3 ISO. The local builder above works independently. Its ISO hash will differ from the historical hashes in SHA256-v6.txt.

## Verification and scope

- Check release asset hashes against SHA256SUMS.txt in the release. The repository's SHA256-v*.txt files also record locally built ISOs.
- Run **v6/Test-Recovery.ps1** in a separate Windows PowerShell process for simulated cleanup checks. **v6/Test.ps1** also checks the real U300 hardware and loads the controls in validation mode.
- **v6/Check-Timings.ps1** needs the verified 60 Hz mode active. It validates timing candidates without applying them.
- The v6 controls and sign-in task were exercised on one PC. The original v6 ISO mounted successfully. The public builder's overlay was checked with the existing driver archive. The ADK build path and a fresh installation have not been tested.

This is an independent project. No Microsoft or CHUWI binaries are distributed here.
