# Windows PowerShell 5.1. Read-only. Run locally on the affected laptop.
$ErrorActionPreference = 'Stop'
$model = (Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS').SystemProductName
Write-Output "Model: $model"
if ($model -ne 'Latitude E7470') { Write-Warning 'This case study covers the Latitude E7470 only.' }

$key = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceInstall\Restrictions'
$blocked = @()
if (Test-Path $key) {
    $policy = Get-ItemProperty $key
    Write-Output "DenyInstanceIDs: $($policy.DenyInstanceIDs) / Retroactive: $($policy.DenyInstanceIDsRetroactive)"
    if (Test-Path "$key\DenyInstanceIDs") {
        $list = Get-Item "$key\DenyInstanceIDs"
        $blocked = @($list.GetValueNames() | ForEach-Object { $list.GetValue($_) })
    }
} else { Write-Output 'No local device installation restrictions found.' }

$enum = 'HKLM:\SYSTEM\CurrentControlSet\Enum'
$paths = "$enum\ACPI\INT3400\*", "$enum\ACPI\INT3403\*", "$enum\PCI\VEN_8086&DEV_1903*\*"
$rows = @(foreach ($device in Get-Item -Path $paths) {
    $driver = $device.GetValue('Driver')
    if (!$driver) { continue }
    $id = ($device.Name -split '\\Enum\\', 2)[1]
    $info = Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$driver"
    [pscustomobject]@{
        Instance = $id
        Version = $info.DriverVersion
        INF = $info.InfPath
        Listed = $blocked -contains $id
    }
})
if (!$rows.Count) { Write-Warning 'No matching DPTF bindings found.' }
$rows | Format-Table -AutoSize -Wrap
