<#
.SYNOPSIS
    Autopilot Pre-Flight v0.1 — read-only readiness check for Windows Autopilot /
    Device Preparation enrollment. Changes nothing in the tenant.

.DESCRIPTION
    Answers before OOBE: will this device + this user enroll cleanly, and if not, why?
    Checks: corporate identifier presence/match, Autopilot registration, stale-object
    collision, user exists/enabled/licensed, group membership, platform restriction,
    deployment profile assignment, naming template, ESP/Device Prep app detection rules.

    READ-ONLY by design. Requests only *.Read.All delegated scopes. No write calls
    exist in this script.

.PARAMETER SerialNumber
    Device serial number to check.

.PARAMETER UserPrincipalName
    Assigned user's UPN (the login that will enroll).

.PARAMETER Mock
    Run against built-in synthetic data. No sign-in, no tenant. Demo-safe.

.PARAMETER ReportPath
    Optional folder for CSV + HTML report output.

.EXAMPLE
    .\Test-AutopilotPreFlight.ps1 -Mock

.EXAMPLE
    .\Test-AutopilotPreFlight.ps1 -SerialNumber 5CG1234ABC -UserPrincipalName jane@contoso.com

.NOTES
    Author: Farhan Qasim — The Endpoint Admin
    Version: 0.1.0 (Dec 29, 2026) — prototype; verify against Microsoft Learn before
    production use. Graph beta endpoints, where used, are labelled PREVIEW in output.
#>
[CmdletBinding()]
param(
    [string]$SerialNumber,
    [string]$UserPrincipalName,
    [switch]$Mock,
    [string]$ReportPath
)

$script:Results = [System.Collections.Generic.List[object]]::new()

function Add-Result {
    param(
        [Parameter(Mandatory)][string]$Area,
        [Parameter(Mandatory)][string]$Check,
        [Parameter(Mandatory)][ValidateSet('Pass','Warn','Fail')][string]$Status,
        [Parameter(Mandatory)][string]$Detail,
        [string]$FixHint = ''
    )
    $script:Results.Add([pscustomobject]@{
        Area    = $Area
        Check   = $Check
        Status  = $Status
        Detail  = $Detail
        FixHint = $FixHint
    })
}

function Get-MockData {
    # Synthetic tenant for demo mode. Mirrors the failure classes seen in the
    # Dec 2026 endpoint-post watch (identifier model mismatch, unlicensed user,
    # stale device object, Win32 app without detection rule).
    @{
        SerialNumber       = '5CG1234ABC'
        UserPrincipalName  = 'jane.doe@contoso.com'
        CorporateIdentifier = @{
            Manufacturer = 'Microsoft Corporation'
            Model        = 'Surface Laptop 8th Ed 15'
            SerialNumber = '5CG1234ABC'
        }
        ReportedDevice = @{
            Manufacturer = 'Microsoft Corporation'
            Model        = 'Surface Laptop 8th Ed 13.8'
            SerialNumber = '5CG1234ABC'
        }
        AutopilotDevice = @{ Registered = $true; ProfileAssigned = $true; ProfileName = 'AP-UserDriven-EntraJoin' }
        StaleObjects    = @(@{ Source = 'Entra ID'; DisplayName = 'LAPTOP-OLD01'; SerialNumber = '5CG1234ABC' })
        User            = @{ Exists = $true; AccountEnabled = $true; Licensed = $false; InTargetGroup = $true }
        PlatformRestriction = @{ WindowsCorporateAllowed = $true }
        NamingTemplate  = @{ Template = 'CORP-%SERIAL%'; Valid = $true }
        RequiredApps    = @(
            @{ Name = 'Company Portal'; HasDetectionRule = $true }
            @{ Name = 'VPN Client (Win32)'; HasDetectionRule = $false }
        )
    }
}

function Invoke-PreFlightChecks {
    param([Parameter(Mandatory)][hashtable]$Data)

    # --- Device identity -----------------------------------------------------
    if ($Data.CorporateIdentifier) {
        Add-Result 'Device' 'Corporate identifier present' 'Pass' `
            "Identifier found for serial $($Data.SerialNumber)."
        $ci = $Data.CorporateIdentifier; $rd = $Data.ReportedDevice
        if ($ci.Manufacturer -eq $rd.Manufacturer -and $ci.Model -eq $rd.Model -and $ci.SerialNumber -eq $rd.SerialNumber) {
            Add-Result 'Device' 'Identifier matches reported device' 'Pass' `
                'Manufacturer, model and serial all match.'
        } else {
            Add-Result 'Device' 'Identifier matches reported device' 'Fail' `
                "Mismatch: identifier says '$($ci.Manufacturer) / $($ci.Model)' but device reports '$($rd.Manufacturer) / $($rd.Model)'. Device Preparation will treat this as personal (80180014 pattern)." `
                'Re-upload the corporate identifier with the exact manufacturer/model strings the device reports.'
        }
    } else {
        Add-Result 'Device' 'Corporate identifier present' 'Warn' `
            'No corporate identifier found. Fine for classic Autopilot; Device Preparation will treat the device as personal.' `
            'Upload a corporate identifier if using Device Preparation.'
    }

    if ($Data.AutopilotDevice.Registered) {
        $status = if ($Data.AutopilotDevice.ProfileAssigned) { 'Pass' } else { 'Fail' }
        Add-Result 'Device' 'Autopilot registration + profile' $status `
            "Registered; profile assigned: $($Data.AutopilotDevice.ProfileAssigned) ($($Data.AutopilotDevice.ProfileName))." `
            'Assign a deployment profile to the device group and wait for assignment status to flip.'
    } else {
        Add-Result 'Device' 'Autopilot registration + profile' 'Warn' `
            'Not registered in Autopilot. Expected if this is a Device Preparation-only flow.'
    }

    if ($Data.StaleObjects.Count -gt 0) {
        $names = ($Data.StaleObjects | ForEach-Object { "$($_.Source): $($_.DisplayName)" }) -join '; '
        Add-Result 'Device' 'Stale-object collision' 'Warn' `
            "Existing object(s) with same serial: $names. Can collide with new enrollment." `
            'Review and retire stale device objects before re-enrolling this serial.'
    } else {
        Add-Result 'Device' 'Stale-object collision' 'Pass' 'No existing device object with this serial.'
    }

    # --- User / login --------------------------------------------------------
    if (-not $Data.User.Exists) {
        Add-Result 'User' 'Assigned user exists' 'Fail' "User $($Data.UserPrincipalName) not found." `
            'Confirm the UPN; check for hybrid sync / guest account confusion.'
    } else {
        Add-Result 'User' 'Assigned user exists' 'Pass' "User $($Data.UserPrincipalName) found."
        if ($Data.User.AccountEnabled) {
            Add-Result 'User' 'Account enabled' 'Pass' 'Account is enabled.'
        } else {
            Add-Result 'User' 'Account enabled' 'Fail' 'Account is disabled; enrollment sign-in will fail.' `
                'Enable the account or assign a different user.'
        }
        if ($Data.User.Licensed) {
            Add-Result 'User' 'Intune license' 'Pass' 'Intune-capable license present.'
        } else {
            Add-Result 'User' 'Intune license' 'Fail' 'No Intune-capable license assigned; enrollment will be blocked.' `
                'Assign an Intune / Microsoft 365 license before OOBE.'
        }
        if ($Data.User.InTargetGroup) {
            Add-Result 'User' 'Target group membership' 'Pass' 'User is in the Device Prep / Autopilot target group.'
        } else {
            Add-Result 'User' 'Target group membership' 'Fail' 'User is not in the target group; profile/apps will not apply.' `
                'Add the user (or their group) to the assignment group.'
        }
    }

    if ($Data.PlatformRestriction.WindowsCorporateAllowed) {
        Add-Result 'User' 'Platform restriction' 'Pass' 'Windows corporate enrollment allowed for this user.'
    } else {
        Add-Result 'User' 'Platform restriction' 'Fail' 'Platform restriction blocks Windows corporate enrollment for this user.' `
            'Review Device platform restrictions assignment and priority.'
    }

    # --- Profile / apps ------------------------------------------------------
    if ($Data.NamingTemplate.Valid) {
        Add-Result 'Profile' 'Naming template' 'Pass' "Template '$($Data.NamingTemplate.Template)' is valid."
    } else {
        Add-Result 'Profile' 'Naming template' 'Fail' "Template '$($Data.NamingTemplate.Template)' is invalid (length/characters/variables)." `
            'Fix the device naming template in the deployment profile.'
    }

    foreach ($app in $Data.RequiredApps) {
        if ($app.HasDetectionRule) {
            Add-Result 'Apps' "Detection rule: $($app.Name)" 'Pass' 'Detection rule present.'
        } else {
            Add-Result 'Apps' "Detection rule: $($app.Name)" 'Fail' `
                'Required app has no detection rule; ESP/Device Prep can hang or false-fail.' `
                'Add a detection rule (file/registry/script) before making the app required during enrollment.'
        }
    }
}

# --- Main --------------------------------------------------------------------
if ($Mock) {
    Write-Host 'Autopilot Pre-Flight v0.1 — MOCK MODE (synthetic data, no tenant touched)' -ForegroundColor Cyan
    $data = Get-MockData
    Invoke-PreFlightChecks -Data $data
} else {
    if (-not $SerialNumber -or -not $UserPrincipalName) {
        throw 'Live mode needs -SerialNumber and -UserPrincipalName (or use -Mock for the demo).'
    }
    # Live mode is intentionally a guarded stub in v0.1 prototype: the check logic
    # above is complete; Graph data collection lands after endpoint verification
    # against Microsoft Learn (accuracy rule). Scopes it will request, read-only:
    $scopes = @(
        'DeviceManagementManagedDevices.Read.All'
        'DeviceManagementServiceConfig.Read.All'
        'DeviceManagementConfiguration.Read.All'
        'User.Read.All'
        'GroupMember.Read.All'
        'Directory.Read.All'
    )
    Write-Host 'Live mode: would Connect-MgGraph with read-only scopes:' -ForegroundColor Yellow
    $scopes | ForEach-Object { Write-Host "  $_" }
    Write-Host 'Graph collection not wired in v0.1 prototype — run -Mock to see full check output.'
    return
}

$script:Results | Format-Table Area, Check, Status, Detail -AutoSize -Wrap

$fail = @($script:Results | Where-Object Status -eq 'Fail').Count
$warn = @($script:Results | Where-Object Status -eq 'Warn').Count
$pass = @($script:Results | Where-Object Status -eq 'Pass').Count
Write-Host "`nVerdict: $pass pass, $warn warn, $fail fail." -ForegroundColor $(if ($fail) { 'Red' } elseif ($warn) { 'Yellow' } else { 'Green' })
if ($fail) { Write-Host 'Do not hand this device to the user yet — fix the Fail items first.' }

if ($ReportPath) {
    if (-not (Test-Path $ReportPath)) { New-Item -ItemType Directory -Path $ReportPath | Out-Null }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $script:Results | Export-Csv (Join-Path $ReportPath "preflight-$stamp.csv") -NoTypeInformation
    $script:Results | ConvertTo-Html -Title 'Autopilot Pre-Flight Report' |
        Out-File (Join-Path $ReportPath "preflight-$stamp.html")
    Write-Host "Report written to $ReportPath"
}
