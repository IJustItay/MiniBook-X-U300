# MiniBook Control 7.1

[Get the setup ZIP](https://raw.githubusercontent.com/IJustItay/MiniBook-X-U300/main/downloads/MiniBook-Setup.zip) and compare it with the [SHA-256](../downloads/MiniBook-Setup.sha256). Extract everything. Open **MiniBook Setup.cmd** and choose **Control panel only** or **Build a custom ISO**. The current installer needs Windows 11 x64. The panel checks for a CHUWI MiniBook X U300.

After an upgrade from v6, open **MiniBook Control 7** on the desktop or in Start. The previous shortcut opens the classic panel. On new installations, **MiniBook Control** opens the dashboard. Minimize to keep the tray menu active. Close to stop reminders, presentation mode and tints. Fan Control runs in its own process.

## Cooling and fan control

The first row changes the [Windows cooling policy](https://learn.microsoft.com/en-us/windows-hardware/drivers/kernel/passive-and-active-cooling-modes). Select battery, plugged in or both before choosing a preset. Windows can use different policies automatically as the power source changes. Firmware determines actual speed. The program reads back the policy values and saves originals by power plan and power source in your local MiniBook settings.

| Setting | Windows request | Maximum CPU state |
| --- | --- | --- |
| Passive | Reduce processor work before requesting more cooling | Unchanged |
| Active | Request cooling first | Unchanged |
| Ultra Saver | Passive | 50% |
| Silent | Passive | 70% |
| Performance | Active | 100% |
| Restore original | Return to backed-up settings for selected sources | Original |

CPU state percentages are Windows policy values. Fan noise, measured performance and runtime depend on workload and firmware. Use **Restore original** on the same plan and sources to undo. Classic battery presets have a separate backup.

### Embedded fan sessions

The Cooling page hosts [moneytoo’s U300 plugin](https://github.com/moneytoo/FanControl.MiniBookXU300/tree/v0.1) through the [V291 plugin interface](https://github.com/Rem0o/FanControl.Releases/releases/tag/V291) on BIOS ZW.RP11D.26060101.009. An isolated elevated helper displays results inside Control.

1. **Prepare sensor plugin** downloads the hash-checked upstream packages into Program Files. The helper checks the plugin and interface DLLs. No Fan Control window opens.
2. [PawnIO](https://pawnio.eu/) is a separate driver requirement. Review the driver before installation. Reopen Control afterward. Close other hardware controllers including Toolkit's hardware service.
3. **Live sensors** requests EC temperature and fan RPM for two minutes. **Boost for 30 s** requests full fan duty only with confirmed rotation and valid temperature. **Return to firmware** signals the helper to end the session. The helper requests reset on exit. A crash may interrupt cleanup. Initialization can clear a previous manual override.
4. Leave hardware sessions off if readings look wrong. Persistent curves and arbitrary low speeds are excluded. Windows policy restore applies only to Windows settings.

The interface and constructor were tested without initializing the controller. Live readings, fan response and hardware recovery remain unverified.

## Battery, display and convertible

- **Battery** shows a sample of current power and estimated remaining time. Long workloads can change the estimate quickly. Health and sleep uses Windows capacity reports. Firmware can round capacities or report zero cycles. A discharge test needs at least five minutes unplugged and a measurable drop. Compare the same workload and brightness.
- **Reminders** are optional while Control runs. The 80% alert prompts you to unplug. It cannot enforce a charge ceiling. The low battery offer asks before applying Ultra Saver. Presentation mode keeps Windows awake until disabled or the panel closes.
- **Display** keeps the v6 confirmation and recovery timer. Power-source changes can offer 60 Hz when plugged in and 50 Hz on battery. Confirmation is required because 50 Hz clears the saved 60 Hz setting and the physical scan timing can require a restart. Never keep a flickering picture. Press Escape during a trial or wait for rollback. Hold Escape during sign-in and the first 25 seconds to skip automatic switching.
- **Touch layout** enlarges the panel. Follow tablet posture uses the Windows hinge signal where supported. Cleaning mode covers the main screen for 20 seconds. Esc closes it early. It leaves the touch driver active. Reading and Night are reversible overlays. Windows handles calibration, color profiles, scaling, rotation and HDR availability. The app leaves keyboard firmware, input devices and backlight timing alone.

## Privacy, devices and software

**Basic** limits advertising, typing personalization and tips. **Recommended** adds diagnostic, background and suggestion changes. **Strict** also requests changes to Widgets, historical game capture, Edge preloading and background mode. Use **Undo** before moving to a lighter preset. Existing policies can take precedence. The classic panel and the new panel share the privacy backup.

Security, software inventory, startup, service, scheduled task, TCP and hardware reports are local snapshots. Windows may restrict some queries. Use Windows Security and functional tests to investigate. Driver checks show Windows signature metadata and compare OEM INF hashes with the RP11D pack. A different version can be legitimate. No report is uploaded.

## In-panel utilities

- **Overview** offers Windows power preferences and display brightness. **Customize** brings battery profiles into this interface. **Devices** retains offline driver repair on ISO installations.
- **Customize** can show extensions and hidden files, change Explorer's start location, align the taskbar left and hide Task View. Restore uses a per-user backup and skips later changes. Scan apps checks six optional packages. Removal affects the current account and may delete app data. Restore does not reinstall apps.
- **Licensing** reports Windows and compatible Office licensing records. Retry uses the installed Windows license. No keys are displayed. No activation scripts run.
- **Tools** checks version metadata and downloads the Setup ZIP for review on request.

These Windows features are independent implementations inspired by [MiniBook Toolkit](https://github.com/geladons/minibook-toolkit), [Winhance](https://github.com/memstechtips/winhance) and diagnostics from [MAS](https://github.com/massgravel/Microsoft-Activation-Scripts). Control does not launch those programs or open their repositories. Some device and calibration shortcuts still use native Windows tools.

## ISO options

Expand **Customize installation** before building. Save or import a JSON preset containing choices only. Choose the Windows account flow to avoid the blank-password administrator. The default MiniBook account signs in once and needs a password immediately. Windows account setup can require a network connection. You can leave power and privacy at Windows defaults, select each app removal, and choose optional WinGet apps to offer later under **Tools**. No additional app silently installs.

Alternate Windows builds and languages require a matching local original x64 ISO with install.wim and the published Microsoft SHA-256 for that exact image. Verify the hash independently before loading a shared preset. Language selection configures setup and does not translate an ISO. The automatic path uses the pinned English US build.

**USB with Rufus** checks the selected ISO against its adjacent checksum, downloads [Rufus 4.16 portable](https://github.com/pbatard/rufus/releases/tag/v4.16), checks its hash and Authenticode signature, then hands it the ISO path. Inspect the target device before starting. Writing replaces the contents of that device. Skip additional Rufus answer-file customizations to avoid conflicts.

## Test coverage

Run `powershell.exe -NoProfile -STA -File .\v7\Test.ps1 -Hardware` from the repository. It exercises setup, staging, preset validation, both account templates, dashboard loading, privacy inspection and power previews. The optional `Cooling.ps1 -Mode SelfTest` creates, tests and removes a temporary inactive copy of the power plan.

On the test U300, the installed v6 upgrade, tray, report worker, driver inventory, staged download hashes and policy restore passed. The v7 ISO mounted with both boot catalog entries, 977 matching source file sizes, the expected dashboard files and a verified 932-file driver archive. The Windows image, boot image and EFI loader matched the source by SHA-256. Fresh installation, USB writing, alternate media, physical inputs, third-party installations and actual fan curves were outside these tests.
