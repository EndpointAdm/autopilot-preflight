# Autopilot Pre-Flight — Spec v0.1

Author: Farhan Qasim (The Endpoint Admin) · Started Dec 29, 2026 (Farhan approved starting ahead of the Jan 5, 2027 watch review)
Evidence: LinkedIn endpoint-post watch Dec 15–28, 2026, 185 posts logged. Top pain cluster: device_preparation_blockers (12 posts, 12 authors), then hybrid_offboarding (8/8), sccm_to_intune_migration (6/5). Pattern: admins need a read-only check *before* the change/enrollment, not another destructive GUI.

## What it is
A read-only PowerShell tool that answers, before a device hits OOBE:
"Will this device + this user actually enroll cleanly — and if not, exactly why?"

Output: Pass / Warn / Fail per check, plain-English reason, fix hint. Console + CSV/HTML report. **Changes nothing.** No write scopes requested, ever, in v0.1.

## Checks (v0.1)
### Device identity
1. Corporate identifier present for serial (Device Preparation path)
2. Identifier manufacturer/model/serial matches reported device values (the 13.8" vs 15" mismatch class, error 80180014 pattern)
3. Autopilot device identity registered (classic Autopilot path), profile assignment status
4. Stale-object collision: existing Entra device / Intune managed device with same serial

### User / login
5. Assigned user exists and account enabled
6. User licensed (Intune-capable service plan present)
7. User in the Device Prep / Autopilot target group (direct or nested)
8. Platform restriction would allow Windows corporate enrollment for this user
9. Conditional Access: flag policies targeting enrollment/MFA that commonly block first sign-in (report-only awareness, no evaluation claim)

### Profile / apps
10. Deployment profile (Autopilot) or Device Prep policy assigned to the device/user group
11. Naming template valid (length/characters/variables)
12. ESP / Device Prep required apps assigned, with detection rules present (Win32 detection-context cluster)

## Non-goals v0.1
- No remediation, no group edits, no identifier upload, no device deletion
- No offboarding actions (dry-run report is v0.2 candidate, hybrid_offboarding cluster)
- No SCCM workload changes (migration readiness report is v0.3 candidate)

## Permissions (least privilege, delegated, read-only)
- DeviceManagementManagedDevices.Read.All
- DeviceManagementServiceConfig.Read.All
- DeviceManagementConfiguration.Read.All
- User.Read.All
- GroupMember.Read.All
- Directory.Read.All (stale-object check)
Admin consent required once; tool prints exactly which scopes it requested and why.

## Modes
- `-Mock` — built-in synthetic tenant, demo-safe, no sign-in (LinkedIn/GitHub demo path)
- Live — Connect-MgGraph with the scopes above, `-SerialNumber`, `-UserPrincipalName`
- `-ReportPath` — CSV + HTML alongside console output

## Accuracy rules (Farhan, Dec 20, 2026)
Every Graph endpoint/property verified against Microsoft Learn before release; preview APIs labelled preview in code and README; unverifiable checks dropped, not guessed. Version-stamped reports.

## Distribution plan
GitHub: faqasim09 (Farhan's account — repo creation is Farhan's tap; nothing pushed without his go). MIT license proposed. LinkedIn launch post + The Endpoint Admin page after Farhan tests against a real or trial tenant. No endorsement claims until tested.

## Success bar for v0.1
An admin runs it against one serial + one UPN and gets a correct, explainable verdict in under a minute, with zero tenant changes.
