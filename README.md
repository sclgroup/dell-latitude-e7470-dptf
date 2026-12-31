# Dell Latitude E7470 · Intel DPTF thermal shutdowns

**[Dell DPTF 8.2.10900.330 A03 download and SHA-256 verification → GitHub Release v1.0.0](https://github.com/sclgroup/dell-latitude-e7470-dptf/releases/tag/v1.0.0)**

Dell hosts the installer. The release includes the official download link and a PowerShell command to verify the file.

A troubleshooting guide for Windows users investigating **Kernel-Power Event ID 86** after an Intel Dynamic Platform and Thermal Framework (DPTF) update. It covers how to check the driver version, retain a working release on selected devices and undo the restriction later.

> **Check cooling first.** Stop workloads that trigger shutdowns. Inspect the fan and heatsink, check temperature readings and leave thermal protection enabled. A driver rollback cannot repair a cooling fault.

## Interpret the event

Open Event Viewer → Windows Logs → System and filter for **Kernel-Power**. Alternatively, run this query in an elevated PowerShell window.

```powershell
Get-WinEvent -FilterHashtable @{
    LogName = 'System'
    ProviderName = 'Microsoft-Windows-Kernel-Power'
    Id = 86, 41
} -MaxEvents 20 | Format-List TimeCreated, Id, Message
```

[Event 86](https://learn.microsoft.com/windows-hardware/design/device-experiences/examples--requirements-and-diagnostics) records a critical thermal shutdown. [Event 41](https://learn.microsoft.com/troubleshoot/windows-client/performance/event-id-41-restart) alone only indicates an unclean shutdown.

If the thermal zone names Intel DPTF, check the reported threshold. For example, `_CRT = 373 K` means the shutdown threshold is about 100 °C. The [ACPI specification](https://uefi.org/htmlspecs/ACPI_Spec_6_4_html/11_Thermal_Management/thermal-objects.html) defines the current temperature separately as `_TMP`. The threshold alone cannot establish the CPU temperature or prove a driver defect.

On the E7470, press **F2** at the Dell logo and check **System Logs → Thermal Events**. See the [Dell owner's manual](https://dl.dell.com/topicspdf/latitude-e7470-ultrabook_Owners-Manual_en-us.pdf#page=48).

## Compare driver versions

| Dell release | Considerations |
|---|---|
| [8.2.10900.330 A03](https://www.dell.com/support/home/en-ie/drivers/driversdetails?driverid=nwwr5) | Older release to consider only if previously stable on your computer. |
| [8.3.10209.6897 A12](https://www.dell.com/support/home/en-ie/drivers/driversdetails?driverid=74p16) | Includes a fix for CVE-2019-0134. Rolling back may leave this vulnerability unpatched. |

Check compatibility with your model and operating system before installing anything. No drivers or private backups are included.

Run the [read-only inventory script](Inspect-Dptf.ps1) from the repository folder in Windows PowerShell.

```powershell
powershell.exe -NoProfile -File .\Inspect-Dptf.ps1
```

The script reads local registry bindings for DPTF Manager, Generic Participant and Processor Participant devices. Registry entries may include disconnected devices. Confirm present devices in Device Manager. The **Listed** column indicates membership in the instance deny list. Check the policy flags separately. The script makes no changes and does not transmit data. Redact instance paths before sharing output.

## Retain a working driver on selected devices

1. **Back up the drivers.** Run `pnputil /enum-drivers` in an elevated terminal. Match the provider, version and original INF names (`dptf_acpi.inf`, `dptf_cpu.inf`, `esif_manager.inf`). Use `pnputil /export-driver oemNN.inf D:\DriverBackup` for each matching package. Substitute the actual published name and an existing backup directory. Verify the exported files.
2. **Restore the working version first.** Use Device Manager → Properties → Driver → Roll Back Driver where available, or select a compatible signed package from your backup. Restart and check each DPTF device. Resolve any device errors or unexpected version differences before continuing.
3. **Record each full device instance path** under Device Manager → Properties → Details. Use only the affected DPTF devices. Record existing policy settings for recovery. Consult your administrator on managed systems.
4. **Restrict only those instances.** On editions with Local Group Policy Editor, open `gpedit.msc` → Computer Configuration → Administrative Templates → System → Device Installation → Device Installation Restrictions. Enable **Prevent installation of devices that match any of these device instance IDs**. Click **Show** and add the full paths. Leave the option to apply the policy to already installed devices **unchecked**. Preserve all unrelated entries. See [Microsoft's device installation guide](https://learn.microsoft.com/windows/client-management/client-tools/manage-device-installation-with-group-policy).
5. **Verify after restart and Windows Update.** Run the inventory again. Check for the intended version, `DenyInstanceIDs: 1`, `Retroactive: 0` and `Listed = True` on each target. Confirm device status and check for new thermal events. If shutdowns recur, investigate the cooling system before further testing.

### Optional Driver Store cleanup

Only if you have verified backups and identified an unused package, run `pnputil /delete-driver oemNN.inf` with its locally verified published name. OEM numbers vary between installations. Stop if Windows reports the package is in use. Avoid forced removal.

## Undo the restriction

The policy can also block manual driver updates. Before reinstalling or updating DPTF, remove only the entries you added and restore the previous policy state. If you enabled a previously unconfigured policy solely for this workaround, set it back to **Not Configured**. Leave other policies intact.

Removing the restriction allows updates again. It does not reinstall removed packages. Restore the desired signed package separately and check every affected device.
