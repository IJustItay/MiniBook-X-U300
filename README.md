# CHUWI MiniBook X U300 — 50 Hz to 60 Hz on Windows 11

**Try 60 Hz on the built-in 1920 × 1200 screen.** MiniBook Control v6 gives the U300 an experimental refresh rate switch. On our test unit, Intel reported **60.0001 Hz** and Windows measured **16.68 ms** between refreshes. No BIOS flash was needed.

[**Download v6**](https://github.com/IJustItay/MiniBook-X-U300/releases/tag/v6) · [See the measurements](panel/Timing%20results.txt) · [Build a clean Windows installer](#build-local-installation-media)

![Five 50 Hz refresh intervals versus six 60 Hz intervals in the same 100 milliseconds. Each interval takes 20 ms at 50 Hz or 16.67 ms at 60 Hz.](panel/refresh-intervals.svg)

At 60 Hz the screen gets an extra refresh every tenth of a second. Try scrolling a page or moving a window during the test to see the difference. Games still depend on how many frames the GPU can render.

## Try 60 Hz in MiniBook Control

**Check your model first.** Tested on one MiniBook X U300 (RP11D) with BIOS `ZW.RP11D.26060101.009` and Intel driver `32.0.101.7085`. The switch checks the panel data and these versions. Other MiniBook models are unverified. Leave the display at 50 Hz if the checks fail.

1. **Get v6.** Already running this project's v3–v5? Use the [update ZIP](https://github.com/IJustItay/MiniBook-X-U300/releases/download/v6/MiniBook-U300-Update-v6.zip) without reinstalling Windows. On factory Windows, the updater requires a previous project installation. Read the [installation options](#choose-your-starting-point) first.
2. **Test the picture.** Disconnect external monitors and open **MiniBook Control → Device → 60 Hz**. New installations start at 50 Hz. A brief blink can occur during the switch.
3. **Keep it only if the picture stays clear.** Look for lines, repeated flashing or color changes. Press Esc or wait 35 seconds to revert. If you confirm, a task checks and reapplies 60 Hz at sign-in.

> **Back to 50 Hz**  
> Choose **Device → 50 Hz** to remove the task, then restart Windows. The driver can report 50 Hz before the scan timing resets. To cancel automatic switching during sign-in, hold **Esc** as you sign in and for the first 25 seconds on the desktop.

<details>
<summary>How the switch works and why it stops at 60 Hz</summary>

The [display helper](v6/Files/Display.ps1) temporarily supplies a monitor timing when needed. It removes the override before requesting the mode and checks the Intel pixel clock and scan timing. The tested signal uses a 165.920 MHz pixel clock and 1272 × 2174 totals. The physical panel is mounted in portrait and Windows rotates it for landscape.

Windows declined all 319 distinct higher timing combinations in the [validation results](panel/Timing%20validation.csv). None was applied. The physical limit remains unknown. If battery runtime matters more than smoother motion, compare the two modes at the same brightness and workload.

</details>

## A custom Windows 11 install for the U300

Build a **custom Windows 11 installation for the CHUWI MiniBook X U300 (RP11D)** from original Microsoft media. The installer removes selected bloatware, stages MiniBook drivers and adds MiniBook Control for battery life, privacy, display settings and maintenance.

[Setup guide](Start%20here%20v6.txt) · [Dual boot](Dual%20boot.txt)

> **Before installing**  
> The v6 answer file creates a local **MiniBook administrator with a blank password** and signs in once for setup. Anyone with physical access can use it. Set a password immediately after setup. Back up your files and recovery key first. This project is intended for the U300 model only.

## Choose your starting point

| Starting point | What to use |
| --- | --- |
| Existing MiniBook project v3, v4 or v5 installation | [v6 update ZIP](MiniBook-U300-Update-v6.zip). Extract it, close MiniBook Control and run Update.cmd as administrator. The updater verifies file hashes and backs up previous controls. It leaves the existing Windows account alone. |
| New installation | Follow the [local media instructions](#build-local-installation-media) below with your own Windows 11 installation files and matching drivers. |
| Linux or dual boot | Read the [dual-boot guide](Dual%20boot.txt) and review the [GNOME helper](linux/minibook-gnome.sh) before use. |
| Development | Start in [v6](v6). The older updates and guides are retained for reference. |

## Why start with a clean installation?

The main reason for this project is to give MiniBook owners a way to **replace the factory Windows installation with a system they can inspect and build themselves**. If unfamiliar preinstalled software or the possibility of a backdoor concerns you, start with Microsoft installation media, choose the drivers explicitly and review the setup scripts before they run with administrator privileges.

**This project has no evidence of a CHUWI backdoor.** It does not scan the factory image for malware or audit firmware. A [clean Windows installation](https://support.microsoft.com/en-us/windows/deployment/install-upgrade/reinstall-windows-with-the-installation-media) replaces the previous Windows environment and can erase personal data. Installing the update ZIP alone leaves the existing OS and its software in place.

### What you still need to trust

- **Build computer and installation media.** If you distrust the current installation, prepare the USB on a different computer you trust. Get Windows directly from [Microsoft](https://www.microsoft.com/software-download/windows11) and check its SHA-256 against Microsoft's value for that exact download. Keep [Secure Boot](https://learn.microsoft.com/en-us/windows/security/trusted-boot) enabled for Windows.
- **Drivers and firmware.** The MiniBook needs model-specific drivers. The [builder](New-MiniBookMedia.ps1) checks 932 driver files against the [manifest](bootstrap/drivers.csv). A match identifies the expected bytes. It cannot establish that a driver is free of vulnerabilities or malicious code. The project leaves the BIOS, embedded controller and device firmware alone.
- **Project code.** Read the [answer file](v6/Autounattend.xml), [setup script](v6/Files/Setup.ps1) and the modules linked below. Compare downloads with the release checksums. Review any changes before granting administrator access.
- **Your first login.** Stay offline and keep the device with you during setup. Open **Settings → Accounts → Sign-in options → Password** and set a unique password before connecting to a network or leaving the computer unattended. Then run Windows Update, restart, check Windows Security and confirm that your recovery key is backed up.

## What the custom installation changes

### Windows setup and hardware

The builder adds an answer file and a folder of scripts to your Windows installer. You choose the destination disk in Windows Setup. During device setup, [RunSetup.cmd](bootstrap/RunSetup.cmd) starts the device privacy settings and driver installation. At first sign-in, Windows runs the user settings, creates desktop and Start shortcuts, applies the Everyday battery profile, removes selected apps and turns off temporary automatic sign-in. **The blank password remains until you change it.**

[Driver setup](v6/Files/Drivers.ps1) uses Windows PnPUtil to match packages to detected devices. The pack covers Intel platform components, graphics, sensors, audio, camera, Wi-Fi, Bluetooth and the SD reader. The goal is to keep the convertible useful after replacing the factory image. Test touch, tablet rotation, sound, camera, networking and sleep after installation. Use **Device → Repair drivers** to retry matching packages from the local archive, then restart. Check **Logs and files** for Drivers.log and Setup.log.

### Bloatware removal

At first sign-in, [Setup.ps1](v6/Files/Setup.ps1) targets six optional Windows packages. It tries to remove them for the first user and from the list Windows uses to provision future accounts.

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

[Privacy.ps1](v6/Files/Privacy.ps1) requests required diagnostic data only, limits personalized offers, advertising ID use, typing and pen data, suggestions, search highlights and background game recording. It requests direct update downloads without peer sharing. Edge preferences turn off startup boost and background mode and let idle tabs sleep after five minutes. Edge may take longer to start and background notifications may stop when it closes.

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
- The v6 controls and sign-in task were exercised on one PC. The original v6 ISO mounted successfully. The public builder's overlay was checked with both a prepared driver archive and extracted driver files. The ADK build path and a fresh installation have not been tested.

This is an independent project. No Microsoft or CHUWI binaries are distributed here.
