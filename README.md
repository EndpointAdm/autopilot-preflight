# Autopilot Pre-Flight

**Will this device + this user actually enroll cleanly — and if not, exactly why?**

Read-only PowerShell check for Windows Autopilot / Device Preparation, run *before* OOBE. Pass / Warn / Fail per check, plain-English reason, fix hint. Changes nothing in your tenant.

By Farhan Qasim — [The Endpoint Admin](https://www.linkedin.com/in/farhanq102178/)

## Why
From a Dec 2026 watch of 185 endpoint-admin posts, the #1 recurring pain was Device Preparation / Autopilot enrollment blockers (12 authors): corporate identifier model mismatches treated as personal devices, unlicensed users, stale device objects colliding with re-enrollment, required Win32 apps with no detection rule hanging ESP. Every one is checkable *before* the user is standing at a login screen.

## Try the demo (no tenant, no sign-in)
```powershell
.\Test-AutopilotPreFlight.ps1 -Mock
```
Synthetic tenant with the classic failures baked in: identifier says "Surface Laptop 8th Ed 15", device reports "13.8"; user unlicensed; VPN Win32 app missing a detection rule; stale Entra object on the same serial.

Expected verdict: **8 pass, 1 warn, 3 fail** — do not hand this device to the user yet.

## Live mode (v0.1 prototype)
```powershell
.\Test-AutopilotPreFlight.ps1 -SerialNumber 5CG1234ABC -UserPrincipalName jane@contoso.com -ReportPath .\reports
```
v0.1 ships complete check logic + mock mode. Live Microsoft Graph collection is wired next, after every endpoint/property is verified against Microsoft Learn (preview APIs will be labelled preview). It will request only read-only delegated scopes:

- `DeviceManagementManagedDevices.Read.All`
- `DeviceManagementServiceConfig.Read.All`
- `DeviceManagementConfiguration.Read.All`
- `User.Read.All`
- `GroupMember.Read.All`
- `Directory.Read.All`

No write scopes. No remediation. The tool reports; the admin decides.

## Checks
Device identity (corporate identifier present + exact match, Autopilot registration/profile, stale-object collision) · User/login (exists, enabled, Intune-licensed, target-group membership, platform restriction) · Profile/apps (naming template, ESP/Device Prep required-app detection rules).

## Roadmap
- v0.2 — Hybrid offboarding dry-run report (what *would* happen across AD, groups, licenses, OneDrive, inbox rules; no changes)
- v0.3 — SCCM-to-Intune migration readiness report

## License
MIT (proposed for GitHub release).
