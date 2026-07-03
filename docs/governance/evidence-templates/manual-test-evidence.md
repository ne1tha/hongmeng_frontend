# Manual Test Run Evidence Template

> **Use this template** for any manual testing that cannot be automated (e.g., DevEco unavailable, exploratory testing, UX review). Fill in all fields honestly. "NOT ATTEMPTED" is acceptable when conditions aren't met.

## Run Info

| Field | Value |
|-------|-------|
| **Date/Time** | YYYY-MM-DD HH:MM TZ |
| **Tester** | name / role |
| **Environment** | e.g. DevEco emulator, real device, host-only, user-side evidence |
| **Test Type** | Manual / Semi-automated / User-side |
| **Project Commit** | `<commit hash>` |

## Test Cases

### Prepared

| # | Test Case ID | Description | Prerequisites | Expected Result |
|---|-------------|-------------|---------------|-----------------|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |

### Executed

| # | Test Case ID | Status (PASS/FAIL/SKIP) | Actual Result | Notes |
|---|-------------|------------------------|---------------|-------|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |

## Environment Details

### Toolchain

| Tool | Available? | Version |
|------|-----------|---------|
| hvigor | Y/N | |
| ohpm | Y/N | |
| hdc | Y/N | |
| DevEco Studio | Y/N | |

### Backend

| Property | Value |
|----------|-------|
| Backend URL | |
| Backend Status | RUNNING / NOT RUNNING / UNKNOWN |
| Auth Available | Y/N |

### Network

| Property | Value |
|----------|-------|
| Connectivity | FULL / LIMITED / NONE |
| TLS/Cert Valid | Y/N/UNKNOWN |

## Issues Found

| # | Severity | Description | Reproduction Steps | Screenshot/Log |
|---|----------|-------------|--------------------|----------------|
| 1 | | | | |
| 2 | | | | |

## Evidence Level

| Level | Claim | Requirements Met? |
|-------|-------|-------------------|
| `shape_validated` | Manual check confirms expected behavior | ⬜ |
| `locally_dogfooded` | Fresh neutral test environment, full test plan executed | ⬜ |
| `production_certified` | Production-like conditions with real data | ⬜ |

## Sign-off

| Role | Name | Date | Status |
|------|------|------|--------|
| Tester | | | |
| Reviewer (if applicable) | | | |

## Notes

- If test environment is host-only (no DevEco): mark emulator/device tests as SKIP with reason "DevEco not available"
- If backend is unavailable: mark integration tests as SKIP with reason "Backend not running"
- If user provides evidence (screenshots, build logs): reference paths under `evidence/`
- Do NOT claim PASS for untested cases — use SKIP or NOT ATTEMPTED honestly
