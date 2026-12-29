# Autopilot Pre-Flight — Beta Testers + Runbook Plan
Farhan direction, Dec 29, 2026: get LinkedIn admins / followers / peers we comment with to test on their end; their recommendations become guidance. Then a runbook: troubleshooting steps, how to install, and so on.

## Tester recruitment (no mass DM — Farhan's standing rule)
1. **Public invite post** on LinkedIn + The Endpoint Admin when live mode is wired and Farhan has tested mock + one real/trial tenant: "I built a read-only Autopilot pre-flight check. Looking for 5–10 admins to run it against a serial + UPN in a test tenant and tell me what it misses." Blog link in first comment, pricing-on-request CTA, no rates.
2. **Handful of personal invites** only to peers already in conversation about this exact pain (cordial, one-to-one, Farhan approves each name):
   - Timmothy Green — his Device Prep 80180014 identifier mismatch is check #2
   - Scott Sliwinski — tool builder, governance/dry-run questions on his own launch
   - Rudy Ooms — agent/version authority, commented Dec 29
   - Ossama Hashim — filters/update-rings, credited on blog sheets
   - Jayram Dhawal — daily series, licensing checks
   - Krishna D — kiosk/dedicated-use, commented Dec 29
   - Michael Morten Sonne — Validate-MDEState.ps1, read-only validation peer, commented Dec 29
   - Muneeb Nabi — PSADT packaging, detection-rule angle
   - Elvis Odihiri — Remote Lock / maintenance windows threads
3. **GitHub Issues** as the feedback channel once repo exists: templates for Bug / Missing check / False verdict. Testers report verdict vs reality; every false Pass/Fail becomes a check fix or a documented limit.

## Tester ask (keep it small)
- Run `-Mock` first (2 minutes, no tenant)
- Then one serial + one UPN in a test tenant, read-only scopes only
- Report: verdict correct? check missing? wording unclear? permissions concern?
- No production tenant required, no data leaves their tenant — report file stays local, they share only what they choose

## Runbook (to build alongside live mode)
Title: **Autopilot Pre-Flight Runbook — install, run, troubleshoot**
1. Prerequisites: PowerShell 7 / Windows PowerShell 5.1, Microsoft.Graph module, Intune admin role for consent
2. Install: clone/download from GitHub, unblock file, execution policy note
3. First run: `-Mock` walkthrough with expected output
4. Live run: scopes explained one by one (why each, read-only), consent screen, serial + UPN, report output
5. Reading the verdict: Pass/Warn/Fail meaning, fix-hint table per check
6. Troubleshooting table: consent denied, module missing, identifier not found, user not in group (nested group delay), platform restriction priority, ESP app detection false-fail, stale object cleanup order
7. Limits, honestly: what it does not check (network/proxy to enrollment endpoints, TPM attestation, hybrid join connector health — candidates for later versions, labelled as such)
8. Feedback loop: GitHub Issues link, tester credits (with permission) on blog + README

Runbook publishes on The Endpoint Admin + in repo `/docs`, cross-linked. LinkedIn standalone post for runbook needs Farhan approval (standing approval covers comments/replies only).

## Sequence
Live Graph wiring (Learn-verified) → Farhan tests → runbook draft → Farhan approves invite post + tester names → public invite + personal invites → feedback into v0.2.
