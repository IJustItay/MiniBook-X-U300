# CHUWI MiniBook X U300 — 50 Hz to 60 Hz on Windows 11

**Try 60 Hz on the built-in 1920 × 1200 screen.** MiniBook Control 7 gives the U300 an experimental refresh rate switch. On our test unit, Intel reported **60.0001 Hz** and Windows measured **16.68 ms** between refreshes. No BIOS flash was needed.

[**Download MiniBook Setup for Windows 11**](https://raw.githubusercontent.com/IJustItay/MiniBook-X-U300/main/downloads/MiniBook-Setup.zip) · [Choose a setup](#choose-your-starting-point) · [See the measurements](panel/Timing%20results.txt)

**New in v7** — [Fan control and cooling presets](v7/README.md#cooling-and-fan-control), battery health, sleep drain, privacy presets and a customizable ISO. [See all features and testing limits](v7/README.md).

Extract the ZIP and double-click **MiniBook Setup.cmd**. Pick **Control panel only** to try 60 Hz on your current Windows installation, or **Build a custom ISO** to prepare a clean Windows installer with drivers and MiniBook Control.

![Five 50 Hz refresh intervals versus six 60 Hz intervals in the same 100 milliseconds. Each interval takes 20 ms at 50 Hz or 16.67 ms at 60 Hz.](panel/refresh-intervals.svg)

At 60 Hz the screen gets an extra refresh every tenth of a second. Try scrolling a page or moving a window during the test to see the difference. Games still depend on how many frames the GPU can render.

## Try 60 Hz in MiniBook Control

**Check your model first.** Tested on one MiniBook X U300 (RP11D) with BIOS `ZW.RP11D.26060101.009` and Intel driver `32.0.101.7085`. The switch checks the panel data and these versions. Other MiniBook models are unverified. Leave the display at 50 Hz if the checks fail.

1. **Choose Control panel only.** Close MiniBook Control first. Setup can install the panel on factory Windows, upgrade v3–v6 or open an existing v7 installation. It leaves the display setting alone.
2. **Test the picture.** Disconnect external monitors and open **MiniBook Control 7 → Display → 60 Hz**. New installations start at 50 Hz. A brief blink can occur during the switch.
3. **Keep it only if the picture stays clear.** Look for lines, repeated flashing or color changes. Press Esc or wait 35 seconds to revert. If you confirm, a task checks and reapplies 60 Hz at sign-in.

> **Back to 50 Hz**  
> Choose **Display → 50 Hz** to remove the task, then restart Windows. The driver can report 50 Hz before the scan timing resets. To cancel automatic switching during sign-in, hold **Esc** as you sign in and for the first 25 seconds on the desktop.

<details>
<summary>How the switch works and why it stops at 60 Hz</summary>

The [display helper](v6/Files/Display.ps1) temporarily supplies a monitor timing when needed. It removes the override before requesting the mode and checks the Intel pixel clock and scan timing. The tested signal uses a 165.920 MHz pixel clock and 1272 × 2174 totals. The physical panel is mounted in portrait and Windows rotates it for landscape.

Windows declined all 319 distinct higher timing combinations in the [validation results](panel/Timing%20validation.csv). None was applied. The physical limit remains unknown. If battery runtime matters more than smoother motion, compare the two modes at the same brightness and workload.

</details>

## Fan settings for the U300

Choose **Cooling** for separate plugged-in and battery policies. Active and Passive change the Windows cooling preference. Silent and Ultra Saver reduce CPU limits. Performance restores a 100% limit and asks for active cooling. Restore original uses saved values for the selected power source. The dashboard shows the current settings.

**Direct fan curves are optional** and handled by [Fan Control](https://github.com/Rem0o/FanControl.Releases) with [moneytoo's U300 plugin](https://github.com/moneytoo/FanControl.MiniBookXU300) and PawnIO. [Read the setup and recovery notes](v7/README.md#direct-fan-curves-rpm-and-ec-temperature) before using them. The integration checks the tested BIOS. Live fan speed, EC temperature and curve response have not been tested here.

Control 7 adds a tray menu, optional refresh-rate prompts when AC changes, battery reports, temporary reading tints, touch layout, a local software audit, device diagnostics and checked downloads for MiniBook Toolkit and Winhance. See the [tools and security notes](v7/README.md#privacy-devices-and-software) before using third-party tools.

## A custom Windows 11 install for the U300

Build a **custom Windows 11 installation for the CHUWI MiniBook X U300 (RP11D)** from original Microsoft media. The installer removes selected bloatware, stages MiniBook drivers and adds MiniBook Control for battery life, privacy, display settings and maintenance.

[Setup guide](Start%20here%20v6.txt) · [Dual boot](Dual%20boot.txt)

> **Before installing**  
> By default, the v7 builder creates a local **MiniBook administrator with a blank password** and signs in once for setup. Anyone with physical access can use it. Choose **Customize installation → Account → Windows** for standard setup, or set a password immediately after setup. Back up your files and recovery key first. This project is intended for the U300 model only.

## Choose your starting point

Use [**MiniBook Setup**](https://raw.githubusercontent.com/IJustItay/MiniBook-X-U300/main/downloads/MiniBook-Setup.zip) on Windows 11 x64. The same small ZIP supports both paths. It includes the project scripts and driver manifest. Windows and the driver binaries are downloaded separately only for the ISO path.

| Choose | What happens |
| --- | --- |
| **Control panel only** on the U300 | Installs MiniBook Control with Start and desktop shortcuts. Keep your existing Windows installation, account, drivers and apps. Apply battery profiles, privacy settings or the 60 Hz test yourself. A new standalone installation omits offline driver repair. No ISO or driver download is needed. |
| **Build a custom ISO** on a trusted Windows 11 PC | [Build an installer](#build-local-installation-media) with the U300 drivers, offline repair, selected app removal, Everyday power profile and MiniBook Control. This creates a file. You decide when to make a USB and install Windows. |

**Check the ZIP before running it.** Compare `Get-FileHash .\MiniBook-Setup.zip` with this SHA-256 value. If Windows blocks the extracted scripts, review the [setup code](setup) first. If you trust it, open the ZIP's **Properties**, select **Unblock** if available and extract again to a new folder.

~~~text
CE46710461C6B6F9B6F2AB31D533D49C3AA3D0050F4BE5B80CCAEB535512EC0D
~~~

Existing v3–v5 installations can still use the [original v6 update](https://github.com/IJustItay/MiniBook-X-U300/releases/tag/v6). For Linux, see the [dual-boot guide](Dual%20boot.txt) and [GNOME helper](linux/minibook-gnome.sh).

## Why start with a clean installation?

The main reason for this project is to give MiniBook owners a way to **replace the factory Windows installation with a system they can inspect and build themselves**. If unfamiliar preinstalled software or the possibility of a backdoor concerns you, start with Microsoft installation media, choose the drivers explicitly and review the setup scripts before they run with administrator privileges.

**This project has no evidence of a CHUWI backdoor.** It does not scan the factory image for malware or audit firmware. A [clean Windows installation](https://support.microsoft.com/en-us/windows/deployment/install-upgrade/reinstall-windows-with-the-installation-media) replaces the previous Windows environment and can erase personal data. Installing the update ZIP alone leaves the existing OS and its software in place.

### What you still need to trust

- **Build computer and installation media.** If you distrust the current installation, prepare the USB on a different computer you trust. Get Windows directly from [Microsoft](https://www.microsoft.com/software-download/windows11) and check its SHA-256 against Microsoft's value for that exact download. Keep [Secure Boot](https://learn.microsoft.com/en-us/windows/security/trusted-boot) enabled for Windows.
- **Drivers and firmware.** The MiniBook needs model-specific drivers. The [builder](New-MiniBookMedia.ps1) checks 932 driver files against the [manifest](bootstrap/drivers.csv). A match identifies the expected bytes. It cannot establish that a driver is free of vulnerabilities or malicious code. The project leaves the BIOS, embedded controller and device firmware alone.
- **Project code.** Read the [answer file](v6/Autounattend.xml), [setup script](v7/FirstBoot.ps1) and the modules linked below. Compare downloads with the release checksums. Review any changes before granting administrator access.
- **Your first login.** Stay offline and keep the device with you during setup. Open **Settings → Accounts → Sign-in options → Password** and set a unique password before connecting to a network or leaving the computer unattended. Then run Windows Update, restart, check Windows Security and confirm that your recovery key is backed up.

## What the custom installation changes

### Windows setup and hardware

The builder adds an answer file and a folder of scripts to your Windows installer. You choose the destination disk in Windows Setup. During device setup, [RunSetup.cmd](bootstrap/RunSetup.cmd) starts the device privacy settings and driver installation. With default selections at first sign-in, Windows runs the user settings, creates desktop and Start shortcuts, applies the Everyday battery profile, removes selected apps and turns off temporary automatic sign-in. **The blank password remains until you change it.**

[Driver setup](v6/Files/Drivers.ps1) uses Windows PnPUtil to match packages to detected devices. The pack covers Intel platform components, graphics, sensors, audio, camera, Wi-Fi, Bluetooth and the SD reader. The goal is to keep the convertible useful after replacing the factory image. Test touch, tablet rotation, sound, camera, networking and sleep after installation. Use **Classic controls → Device → Repair drivers** to retry matching packages from the local archive, then restart. Check **Logs and files** for Drivers.log and Setup.log.

### Bloatware removal

At first sign-in, [Setup.ps1](v7/FirstBoot.ps1) targets six optional Windows packages. It tries to remove them for the first user and from the list Windows uses to provision future accounts.

| App | What disappears if removal succeeds |
| --- | --- |
| Clipchamp | Bundled video editor |
| Microsoft News | Standalone news reader |
| Microsoft Copilot | The packaged Copilot app |
| Microsoft Solitaire Collection | Bundled card games |
| Power Automate Desktop | Desktop automation app |
| Dev Home | Developer dashboard |

Windows may skip protected or unavailable packages. The cleanup leaves Defender, Windows Update, Microsoft Store, Edge, WebView2, OneDrive and the camera app in place. Reinstall wanted apps from the Store where available. Undoing privacy settings does not reinstall apps.

### Privacy and background activity

The [Strict privacy preset](v7/Preferences.ps1) requests required diagnostic data only, limits personalized offers, advertising ID use, typing and pen data, suggestions, search highlights and background game recording. It requests direct update downloads without peer sharing. Edge preferences turn off startup boost and background mode and let idle tabs sleep after five minutes. Edge may take longer to start and background notifications may stop when it closes.

**Device → Undo preferences** restores saved settings where the project value still applies. Windows editions, updates and existing policies can override settings. On the test machine, 20 of 22 stored values matched. Typing data and the Widgets button differed. The counter checks stored settings only. Windows still communicates with update, security and other services.

### Battery life and performance

[Power.ps1](v6/Files/Power.ps1) adjusts battery operation only. It saves the original values for each power plan. Shorter idle timeouts reduce time spent powering an unused screen. Earlier Energy Saver activation and a stronger CPU efficiency preference aim to reduce power use. Disabling CPU boost where supported can reduce heat during light work and slow demanding tasks.

| Mode | Screen off | Sleep | Energy Saver starts | CPU boost | Suggested use |
| --- | ---: | ---: | ---: | --- | --- |
| Everyday | 4 min | 8 min | 40% | Original | Default for mixed use |
| Endurance | 2 min | 5 min | 80% | Off | Travel or a long day away from power |
| Quiet | 5 min | 10 min | 50% | Off | Notes and light browsing |
| Reader | 10 min | 15 min | 60% | Off | Reading without frequent screen timeouts |
| Studio | 8 min | 20 min | 30% | Original | Drawing and editing |
| Responsive | 5 min | 12 min | 25% | Original | Faster response during short tasks |

Only Everyday is applied automatically. **Restore power settings** returns the active plan to its backed-up battery settings. Plugged-in values and automatic fan control stay unchanged. No battery-life gain has been measured. To compare modes, use **Battery report** after similar sessions at the same brightness, refresh rate and workload. A longer screen timeout or 60 Hz may use more power.

### Optional software and dual boot

[Apps](v6/Files/Apps.ps1) offers 19 optional tools. Nothing starts selected. Download installers for review or choose supported apps for installation with WinGet. The two ArtCraft downloads require manual installation. Review publishers, permissions and dependencies before installing anything.

[Dual boot](v6/Files/BootCheck.ps1) checks readiness and disk space, helps verify a CachyOS download and links to Advanced startup. It leaves partitioning and Linux installation to you. Read the [guide](Dual%20boot.txt) before changing boot settings, especially if retaining Windows security protections is your priority.

## Build local installation media

### Using MiniBook Setup

Expand **Customize installation** to save a preset, change account setup, choose power and privacy settings, or select apps. See [v7 ISO and USB options](v7/README.md#iso-options).

1. Extract [MiniBook Setup](https://raw.githubusercontent.com/IJustItay/MiniBook-X-U300/main/downloads/MiniBook-Setup.zip) and open **MiniBook Setup.cmd**. Choose **Build a custom ISO**. Use Windows 11 x64 with at least 36 GB free on an internal NTFS drive. The launcher uses built-in Windows PowerShell and the Windows image writer. No ADK or PowerShell 7 installation is needed.
2. Leave **Automatically download missing files** checked and both input fields empty. Setup checks its download cache and your Downloads folder for matching filenames first. It requests the English (US) x64 ISO from [Microsoft](https://www.microsoft.com/en-us/software-download/windows11) and the original RP11D U300 driver ZIP from [pCloud](https://u.pcloud.link/publink/show?code=XZePR5JZwEj1x9woIKhkO568B7AKp7RJayzk).
3. Choose the output folder and click **Build ISO**. If Microsoft requests browser confirmation, select the multi-edition x64 ISO, **English (United States)** and **64-bit Download**. Save it to Downloads. Setup watches for the finished file. Use **Select finished ISO** if you saved it elsewhere.
4. Find the finished `.iso` and `.iso.sha256` together in the output folder. Setup checks the boot entries before saving. It never writes a USB, changes partitions or starts a Windows install. Completed downloads are kept for reuse.

**Already have one or both files?** Browse to the original Windows ISO or paste a fresh Microsoft 64-bit download link. For drivers, select the unextracted ZIP or a supported original U300.zip. Turn off automatic downloads and choose both local files to build offline.

**Automatic download inputs** are Windows 11 x64 English (US) build `26300.9457` and the RP11D driver package dated 2026-07-20. The [builder](setup/Build.ps1) checks SHA-256 for both downloads. It [selects and verifies](setup/Media.cs) 932 driver files against the [manifest](bootstrap/drivers.csv). A newer Microsoft build or replaced driver ZIP will fail verification. For another original x64 build, select a local ISO and enter its published Microsoft SHA-256 under **Other build or language**.

**Before installing** back up your data and recovery key. Use a licensed Windows edition and a USB creation tool that supports large Windows images. Installation can erase data. By default the builder creates a **MiniBook administrator with a blank password**. Set a password immediately at first sign-in. The display starts at 50 Hz.

### Legacy v6 manual overlay or ADK build

Use PowerShell 7.2 or newer on Windows x64 for this alternative. Download and extract this project's source archive. Keep the original file bytes intact for the updater checks.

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

- Run `powershell.exe -NoProfile -STA -File .\setup\Setup.ps1 -ValidateOnly` to check both choices and invalid input handling. To recreate the small ZIP from source, run `.\setup\Package.ps1 -Destination .\MiniBook-Setup.zip` with a new filename.
- On the test PC, Microsoft required browser confirmation. Setup detected the completed ISO, downloaded the driver ZIP automatically and built a mountable image. We checked the BIOS and UEFI boot entries, all 977 source file sizes, the v7 payload and driver archive. The SHA-256 values for install.wim, boot.wim and bootx64.efi matched the Microsoft source. We validated standalone Control in a staging folder. The v6 to v7 upgrade was installed and verified. A clean installation and booting the new ISO remain untested.
- Check release asset hashes against SHA256SUMS.txt in the release. The repository's SHA256-v*.txt files also record locally built ISOs.
- Run **v6/Test-Recovery.ps1** in a separate Windows PowerShell process for simulated cleanup checks. **v6/Test.ps1** also checks the real U300 hardware and loads the controls in validation mode.
- **v6/Check-Timings.ps1** needs the verified 60 Hz mode active. It validates timing candidates without applying them.
- The v6 controls and sign-in task were exercised on one PC. The original v6 ISO mounted successfully. The public builder's overlay was checked with both a prepared driver archive and extracted driver files. The ADK build path and a fresh installation have not been tested.

This is an independent project. No Microsoft or CHUWI binaries are distributed here.
