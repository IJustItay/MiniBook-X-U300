# MiniBook Control 7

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

### Direct fan curves, RPM and EC temperature

The optional [moneytoo U300 plugin](https://github.com/moneytoo/FanControl.MiniBookXU300/tree/v0.1) is restricted here to BIOS `ZW.RP11D.26060101.009`. The builder includes the integration code. Third-party software stays outside the ISO and project ZIP.

1. Leave automatic firmware control in place unless you need manual curves. Close any other fan controller. Avoid running the MiniBook Toolkit hardware service alongside this plugin. The launcher checks the current and legacy service names.
2. **Cooling → Prepare Fan Control** downloads the [.NET Framework build of Fan Control V291](https://github.com/Rem0o/FanControl.Releases/releases/tag/V291) and [plugin v0.1](https://github.com/moneytoo/FanControl.MiniBookXU300/releases/tag/v0.1) to a new folder in Program Files. The [helper](Fans.ps1) checks both archives and the main executable and plugin hashes. It leaves the hardware alone.
3. This plugin needs a separately installed system driver. Review [PawnIO](https://pawnio.eu/) and its publisher before installing. Upstream tested 2.2.0. Reopen Control afterward. **Open fan controls** starts Fan Control, which may load a saved configuration.
4. Confirm that **MiniBook X EC** and **MiniBook X Fan** give plausible, changing readings. If either reading is unavailable, leave the fan under firmware control. Avoid fan-stop or fixed low speeds. The plugin can request manual fan duty. A software crash or sleep transition can interrupt normal recovery.
5. Configure and save your own temperature-based curve in the [Fan Control editor](https://getfancontrol.com/docs/). **Apply saved curve** accepts a configuration in the prepared program's Configurations folder. Disable the control in Fan Control to release manual control, then exit Fan Control normally. Windows policy Restore does not reset a third-party fan curve.

There is no built-in fan override at login. Staging and hash checks were tested. The actual driver, EC readings, curve application, fault recovery and physical fan response still need hardware testing.

## Battery, display and convertible

- **Battery** shows a sample of current power and estimated remaining time. Long workloads can change the estimate quickly. Health and sleep uses Windows capacity reports. Firmware can round capacities or report zero cycles. A discharge test needs at least five minutes unplugged and a measurable drop. Compare the same workload and brightness.
- **Reminders** are optional while Control runs. The 80% alert prompts you to unplug. It cannot enforce a charge ceiling. The low battery offer asks before applying Ultra Saver. Presentation mode keeps Windows awake until disabled or the panel closes.
- **Display** keeps the v6 confirmation and recovery timer. Power-source changes can offer 60 Hz when plugged in and 50 Hz on battery. Confirmation is required because 50 Hz clears the saved 60 Hz setting and the physical scan timing can require a restart. Never keep a flickering picture. Press Escape during a trial or wait for rollback. Hold Escape during sign-in and the first 25 seconds to skip automatic switching.
- **Touch layout** enlarges the panel. Follow tablet posture uses the Windows hinge signal where supported. Cleaning mode covers the main screen for 20 seconds. Esc closes it early. It leaves the touch driver active. Reading and Night are reversible overlays. Windows handles calibration, color profiles, scaling, rotation and HDR availability. Keyboard remapping opens the PowerToys guide. The app leaves keyboard firmware, input devices and backlight timing alone.

## Privacy, devices and software

**Basic** limits advertising, typing personalization and tips. **Recommended** adds diagnostic, background and suggestion changes. **Strict** also requests changes to Widgets, historical game capture, Edge preloading and background mode. Use **Undo** before moving to a lighter preset. Existing policies can take precedence. The classic panel and the new panel share the privacy backup.

Security, software inventory, startup, service, scheduled task, TCP and hardware reports are local snapshots. Windows may restrict some queries. Use Windows Security and functional tests to investigate. Driver checks show Windows signature metadata and compare OEM INF hashes with the RP11D pack. A different version can be legitimate. No report is uploaded.

**Tools** checks the project version and can download the current setup ZIP for review. Run the extracted setup manually. The optional [MiniBook Toolkit](https://github.com/geladons/minibook-toolkit/releases/tag/v0.17.3) and [Winhance](https://github.com/memstechtips/winhance/releases/tag/v26.12.20) downloads use pinned release hashes. Avoid overlapping hardware and Windows policy tools. **MAS repository** opens the [project page](https://github.com/massgravel/Microsoft-Activation-Scripts) only. No activation code or license key is bundled. Use Windows Activation for your license.

In testing, the Toolkit 0.17.3 installer was unsigned. Winhance and Fan Control had valid Authenticode signatures. A matching release hash checks file identity only. Review each publisher before running a download.

## ISO options

Expand **Customize installation** before building. Save or import a JSON preset containing choices only. Choose the Windows account flow to avoid the blank-password administrator. The default MiniBook account signs in once and needs a password immediately. Windows account setup can require a network connection. You can leave power and privacy at Windows defaults, select each app removal, and choose optional WinGet apps to offer later under **Tools**. No additional app silently installs.

Alternate Windows builds and languages require a matching local original x64 ISO with install.wim and the published Microsoft SHA-256 for that exact image. Verify the hash independently before loading a shared preset. Language selection configures setup and does not translate an ISO. The automatic path uses the pinned English US build.

**USB with Rufus** checks the selected ISO against its adjacent checksum, downloads [Rufus 4.16 portable](https://github.com/pbatard/rufus/releases/tag/v4.16), checks its hash and Authenticode signature, then hands it the ISO path. Inspect the target device before starting. Writing replaces the contents of that device. Skip additional Rufus answer-file customizations to avoid conflicts.

## Test coverage

Run `powershell.exe -NoProfile -STA -File .\v7\Test.ps1 -Hardware` from the repository. It exercises setup, staging, preset validation, both account templates, dashboard loading, privacy inspection and power previews. The optional `Cooling.ps1 -Mode SelfTest` creates, tests and removes a temporary inactive copy of the power plan.

On the test U300, the installed v6 upgrade, tray, report worker, driver inventory, staged download hashes and policy restore passed. The v7 ISO mounted with both boot catalog entries, 977 matching source file sizes, the expected dashboard files and a verified 932-file driver archive. The Windows image, boot image and EFI loader matched the source by SHA-256. Fresh installation, USB writing, alternate media, physical inputs, third-party installations and actual fan curves were outside these tests.
