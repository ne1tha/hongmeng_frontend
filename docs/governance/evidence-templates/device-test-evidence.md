# Device / Emulator Test Evidence Template

> **Use this template** when a HarmonyOS emulator or real device is available. Fill in all fields honestly. "NOT ATTEMPTED" is acceptable when no device/emulator is available — do NOT fabricate evidence.

## Environment

| Field | Value |
|-------|-------|
| **Date/Time** | YYYY-MM-DD HH:MM TZ |
| **Tester** | name / role |
| **Device Type** | Emulator / Real Device |
| **Device Model** | e.g. Mate 60 Pro, P60 Pro, Emulator (API 12) |
| **HarmonyOS Version** | e.g. NEXT 5.0.0.120 |
| **hdc Version** | e.g. 5.0.3 |

## Test Scope

| Field | Value |
|-------|-------|
| **Test Target** | e.g. ApiClient HTTP integration, Auth flow, UI rendering |
| **Test Cases Planned** | N |
| **Test Cases Executed** | N |
| **Test Cases Passed** | N |
| **Test Cases Failed** | N |

## Deployment

| Field | Value |
|-------|-------|
| **HAP Path** | `entry/build/default/outputs/default/entry-default-signed.hap` |
| **Install Command** | `hdc install <hap-path>` |
| **Install Result** | SUCCESS / FAIL |
| **Launch Command** | `hdc shell aa start -a EntryAbility -b <bundleName>` |

## Test Results

### Passed

| # | Test Case | Expected Behavior | Actual Behavior | Notes |
|---|-----------|-------------------|-----------------|-------|
| 1 | | | | |
| 2 | | | | |

### Failed

| # | Test Case | Expected Behavior | Actual Behavior | Error Log |
|---|-----------|-------------------|-----------------|-----------|
| 1 | | | | |
| 2 | | | | |

## Logs

### hdc logcat / hilog (relevant excerpts)

```
[Paste relevant logs here]
```

### Crash / ANR Reports

- [ ] No crashes observed
- [ ] Crashes observed — paths to crash logs:

## Screenshots

- [ ] App main screen
- [ ] Key test case screens
- [ ] Error states (if any)

**Screenshot paths**:
- `evidence/W0-REPO/device-test-{date}-{test-case}.png`

## Evidence Level

| Level | Claim | Requirements Met? |
|-------|-------|-------------------|
| `shape_validated` | Project structure is valid | ✅ Always |
| `locally_dogfooded` | App runs on emulator/device with test evidence | ⬜ This template |
| `production_certified` | App deployed to production with monitoring | ⬜ Future |

## Notes

- If emulator unavailable: write "NOT ATTEMPTED — no HarmonyOS emulator or device available"
- If install fails: document exact error; determine if fixable or architectural
- If app crashes: capture full stack trace; cross-reference with `ApiClient.ets`
- Do NOT overclaim: "app runs" means the main screen renders and basic interaction works
