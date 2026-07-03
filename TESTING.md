# Testing Guide — HarmonyOS NEXT Frontend Migration

**Program**: harmonyos-next-frontend-migration-urgent
**Wave**: W0 (Foundation)
**Branch**: `program/harmonyos-full-parity/w0-repo-20260702-2330`
**Last updated**: 2026-07-02

> **Anti-scope-reduction marker**: All testing at this stage validates the communication shape and project structure. Runtime integration, emulator, and device testing are deferred to later waves. Do not claim "all tests pass" without coverage critique — see §5.

## 1. Test Hierarchy

```
Tier 1: Host Tests (TypeScript)        ← ALWAYS AVAILABLE, always required
Tier 2: Static File/Schema Checks      ← ALWAYS AVAILABLE, always required
Tier 3: ArkTS Unit Tests               ← NEEDS DEVECO (future: W1+)
Tier 4: Integration Tests              ← NEEDS DEVECO + BACKEND (future: W1+)
Tier 5: Emulator/Device Tests          ← NEEDS DEVECO + DEVICE (future: W1+)
```

**Current status (2026-07-02)**: Tiers 1-2 are operational and pass. Tiers 3-5 are deferred pending toolchain and backend availability.

## 2. Running Tests

### 2.1 Full Test Suite (Recommended)

```bash
bash scripts/run-poc-tests.sh
```

This runs all available tests (Tier 1 + Tier 2) and produces:
- `reports/test-results.json` — machine-readable results
- `reports/test-results.md` — human-readable results

Exit code 0 = all available tests pass. TOOLCHAIN_MISSING is reported truthfully and does NOT cause failure.

### 2.2 Host Tests Only (Tier 1)

```bash
cd /mnt/nvme/harmonyos-worktrees/w0-repo-20260702-2330
npx tsx host-tests/apiClient.ts
```

### 2.3 Static Checks Only (Tier 2)

The static checks validate:
- All 14 required HarmonyOS project files exist
- All 15 content markers are present (bundleName, INTERNET permission, @Entry, @Component, ApiClient import, ENDPOINTS, ERROR_UX_MAP, etc.)

Run as part of `run-poc-tests.sh` or manually inspect required files.

## 3. What the Tests Cover

### 3.1 Host Tests (`host-tests/apiClient.ts`)

| Test Group | Count | What It Validates |
|-----------|-------|-------------------|
| URL Construction | 5 | base+path joining, trailing slash stripping, empty-base error |
| Auth Header Construction | 4 | Bearer injection, null token, token clear, accept/content-type |
| Login Request Shape | 4 | URL path, email/password body fields, no auth header on login |
| Refresh Request Shape | 3 | URL path, refresh_token body, existing token carried |
| Register Request Shape | 4 | URL path, email/password/name/role body fields |
| Course & Task Requests | 3 | Courses URL, analytics URL, task submit URL |
| Streaming Endpoints | 3 | Tutor turn, QA query, QA query with stream=true |
| Dynamic Endpoint Construction | 6 | Course detail, KG status, socratic respond, learning path, xAPI statement, node proposal vote |
| Error Mapping | 10 | Exact error_code match, HTTP status fallback, tier/action/retry correctness |
| All 26 Error Codes | 26 | Every Phase0 error code has a complete mapping |
| Cross-Service Coverage | 9 | lms-core, community, lightrag, ai-tutor |
| Request Integrity | 9 | All authenticated requests carry Bearer; health check does not |
| **Total** | **~85** | |

### 3.2 Static Checks (`scripts/run-poc-tests.sh`)

- **14 required files**: AppScope/app.json5, build configs, hvigor files, module manifests, ArkTS source files, resource files
- **15 content markers**: bundleName, INTERNET permission, EntryAbility, loadContent, pages/Index, @Entry, @Component, ApiClient, ENDPOINTS, ERROR_UX_MAP, buildLoginRequest, normalizeError

## 4. Adding New Tests

### 4.1 Adding Host Tests

1. Identify the ArkTS logic you want to test
2. Mirror the relevant functions/types in `host-tests/apiClient.ts`
3. Add test cases following existing patterns:
   - `test(description, () => { ... })` wrapper
   - `assert(condition, message)` for assertions
   - `assertEq(actual, expected, message)` for equality checks
4. Run `bash scripts/run-poc-tests.sh`
5. If you changed ArkTS source, ensure the mirror is updated

### 4.2 Adding Static Checks

1. Add file to `REQUIRED_FILES` array in `scripts/run-poc-tests.sh`
2. Add content marker check with `check_marker` if needed
3. Run `bash scripts/run-poc-tests.sh`

### 4.3 Adding ArkTS Unit Tests (Future, W1+)

When DevEco is available:
1. Use `@ohos/hypium` test framework
2. Place tests in `entry/src/test/`
3. Configure test runner in `entry/build-profile.json5`

## 5. Known Test Limitations

This section MUST be updated when test coverage changes. Current limitations from `docs/test-critique.md`:

| Gap | Risk | Resolution Target |
|-----|------|-------------------|
| ArkTS compilation | Medium — syntax errors possible | W1-FOUNDATION (DevEco build) |
| UI rendering | Low — PoC scaffold | W1-FOUNDATION |
| Real HTTP calls | Medium — API shape mismatch possible | W1-FOUNDATION + backend |
| Streaming consumption | Medium — SSE/NDJSON complex | W4-WIDGETS |
| Token refresh single-flight | Medium — race conditions | W1-FOUNDATION |
| Multipart upload | Low — standard API | W3-ADMIN |
| Background/foreground lifecycle | Medium — HarmonyOS unique | W2 (real device) |
| Error recovery integration | Medium — UX quality | W2+ |
| Network conditions | Low — standard patterns | W5-PARITY |
| Permission denial at runtime | Low — standard model | W2 (real device) |
| Chinese localization | Medium — target market | W2+ |
| Accessibility | Low | W5-PARITY |
| JSBridge security | High — security gate | W0-ARCH decision |

## 6. Test Quality Gates per Wave

| Wave | Required Tests | Evidence Level |
|------|---------------|----------------|
| **W0** | Host tests + static checks pass | `shape_validated` |
| **W1** | + ArkTS unit tests (hypium), DevEco build | `locally_dogfooded` or user-evidenced |
| **W2** | + Integration tests with real backend | `locally_dogfooded` |
| **W3** | + Heavy widget tests (ArkWeb, streaming, upload) | `locally_dogfooded` |
| **W4** | + Full parity verification, coverage critique | `locally_dogfooded` + coverage critique |
| **W5** | + Release readiness, no untracked gaps | `production_certified` (requires real backend + emulator + coverage critique) |

## 7. Test Critique Policy

Every wave that adds or modifies tests MUST update `docs/test-critique.md` (or a wave-specific critique). The critique must:

1. State what IS tested (with counts)
2. State what is NOT tested (with reasons)
3. Rate coverage quality (Good/Adequate/Incomplete)
4. List known limitations
5. Recommend next-phase test additions

**Criticism-first**: State limits, omissions, and overclaims BEFORE praise.

## 8. Secret Safety in Tests

- Test data must use placeholder values: `test@example.com`, `password123`, `fake-token`
- Never hardcode real credentials, API keys, or auth tokens in test files
- `run-poc-tests.sh` does not read environment variables for secrets
- Test reports must not contain real token values

## DevEco Emulator Runtime Evidence

When running on a host where DevEco Studio, HarmonyOS SDK, `hvigor`, and `hdc` are visible, collect runtime evidence with:

```bash
node scripts/run-runtime-evidence.mjs --backend-base-url http://<backend-host>:<port> --sdk-home <sdk-home>
```

Required PASS evidence for Program W5/W6:

- `reports/runtime-evidence-report.json` has `evidence_level: emulator_runtime_smoke`.
- `runtime_evidence.hap_build`, `hdc_install`, `emulator_launch`, and `hot_start` are all true.
- Per-step logs under `reports/runtime-evidence-logs/` contain no credential values.
- A separate W6 review must still exercise student, teacher/classroom, admin, auth/public/onboarding, and widget flows against the real backend.
