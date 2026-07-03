# DevEco Build Evidence Template

> **Use this template** when DevEco Studio or hvigor CLI becomes available. Fill in all fields honestly. "NOT ATTEMPTED" is acceptable when toolchain is missing — do NOT fabricate evidence.

## Build Evidence

| Field | Value |
|-------|-------|
| **Date/Time** | YYYY-MM-DD HH:MM TZ |
| **Tester** | name / role |
| **DevEco Studio Version** | e.g. 5.0.3.200 |
| **HarmonyOS SDK Version** | e.g. API 12 |
| **hvigor Version** | e.g. 5.0.3 |
| **Build Command** | `hvigor assembleHap` or GUI build |
| **Project Commit** | `<commit hash>` |

## Build Result

| Field | Value |
|-------|-------|
| **Build Status** | PASS / FAIL / NOT ATTEMPTED |
| **Duration** | e.g. 45 seconds |
| **HAP Output Path** | `entry/build/default/outputs/default/entry-default-signed.hap` |
| **HAP Size** | e.g. 2.3 MB |

## Errors & Warnings

```
[Paste full build output here — stdout + stderr]
```

### Error Summary

| # | Error | File | Line | Resolution |
|---|-------|------|------|------------|
| 1 | | | | |
| 2 | | | | |

### Warning Summary

| # | Warning | File | Line | Severity |
|---|---------|------|------|----------|
| 1 | | | | |
| 2 | | | | |

## Screenshots

- [ ] Build success screen (DevEco Studio output panel or terminal)
- [ ] HAP file in output directory (file browser / `ls -la`)

**Screenshot paths**:
- `evidence/W0-REPO/deveco-build-{date}-{status}.png`

## Evidence Level

| Level | Claim | Requirements Met? |
|-------|-------|-------------------|
| `shape_validated` | Project structure is valid (static checks pass) | ✅ Always (host tests) |
| `locally_dogfooded` | DevEco build succeeds in fresh environment | ⬜ This template |
| `production_certified` | Signed HAP deployed to production devices | ⬜ Future |

## Notes

- If build FAILS: document the exact errors and whether they are fixable without architectural changes
- If DevEco is unavailable: write "NOT ATTEMPTED — DevEco Studio not installed on this host" and leave the rest blank
- Do NOT overclaim: "build succeeds" means the HAP file exists and `hvigor` exited 0
