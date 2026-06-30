# Test Critique — HarmonyOS NEXT Minimal Frontend PoC

- **Task**: task-002-minimal-harmonyos-poc-20260630
- **Timestamp**: 2026-06-30T08:30:00Z

## 1. What the Tests Cover

### Host-side TypeScript tests (`host-tests/apiClient.ts`)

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
| Cross-Service Coverage | 9 | lms-core (auth, courses, tasks, analytics, SRS), community (resources), lightrag (KG, QA), ai-tutor (turn) |
| Request Integrity | 9 | All authenticated requests carry Bearer; health check does not |
| **Total** | **~85** | |

### Static file/schema checks (`scripts/run-poc-tests.sh`)

| Check Type | Count | What It Validates |
|-----------|-------|-------------------|
| File existence | 14 | All required HarmonyOS project files exist |
| Content markers | 15 | Key strings present: bundleName, INTERNET permission, EntryAbility, loadContent, pages/Index, @Entry, @Component, ApiClient import, ENDPOINTS, ERROR_UX_MAP, buildLoginRequest, normalizeError |

## 2. What the Tests Do NOT Cover

| Gap | Why It's Not Covered | Risk |
|-----|---------------------|------|
| **ArkTS compilation** | No hvigor/DevEco on this host | Medium — syntax errors possible despite looking correct |
| **UI rendering** | No previewer/emulator | Low — PoC scaffold; UI is not production |
| **Real HTTP calls** | `sendHttpRequest` is a placeholder | Medium — API shape mismatch possible |
| **Streaming consumption** | No streaming server | Medium — SSE/NDJSON parsing is complex |
| **Token refresh single-flight** | Logic not yet implemented in ApiClient | Medium — race conditions possible in prod |
| **Multipart upload** | `uploadFile` not tested; no file to upload | Low — standard API |
| **Background/foreground lifecycle** | No device | Medium — HarmonyOS lifecycle is unique |
| **Error recovery integration** | Only mapping tested; not recovery actions (re-login, backoff, queue) | Medium — UX quality depends on recovery |
| **Network conditions** | No latency/loss/jitter simulation | Low — standard mobile network patterns apply |
| **Permission denial at runtime** | Permission declared but not runtime-tested | Low — standard HarmonyOS permission model |
| **Chinese localization** | Error messages in English only | Medium — target market is Chinese-speaking |
| **Accessibility** | No accessibility testing | Low — HarmonyOS accessibility APIs not exercised |
| **Security boundary** | JSBridge, cookie isolation, mixed content not tested | High — security is the hardest gate in harness architecture |

## 3. Known Test Limitations

### 3.1 TypeScript Mirror Divergence Risk

The host test file (`host-tests/apiClient.ts`) is a manual mirror of `entry/src/main/ets/common/ApiClient.ets`. If one file is updated without the other, tests pass but the ArkTS code is wrong (or vice versa). This is an inherent limitation of testing ArkTS logic in TypeScript.

**Mitigation**: The ENPOINTS constants, ERROR_UX_MAP, and ApiClient method signatures are the single source of truth. Future iterations should consider code generation from a shared schema rather than manual mirroring.

### 3.2 Placeholder HTTP Layer

`sendHttpRequest` returns `null` and every test acknowledges this is a placeholder. Tests validate request *construction* but not request *execution*. This is by design — the PoC scope is feasibility, not integration.

**Mitigation**: When DevEco becomes available, add integration tests that replace `sendHttpRequest` with rcp and test against a running backend.

### 3.3 No Streaming Parser Tests

SSE and NDJSON parsing is deferred because streaming requires a live server. The PoC documents the expected wire format and HarmonyOS API equivalents but does not test actual parsing.

**Mitigation**: Add streaming parser tests once backend streaming endpoints are reachable.

### 3.4 All Error Codes Tested, But Not All HTTP Status Branches

The error mapping tests cover `error_code`-based routing and status-based fallback for 401/403/404/429/5xx, but not every permutation. For example, 422 with a missing error_code that falls through to the unknown handler.

**Mitigation**: Acceptable for PoC. Production should add fuzz testing of the normalizeError function.

## 4. Test Quality Assessment

| Dimension | Rating | Notes |
|-----------|--------|-------|
| **Coverage of logic surface** | Good | Request building and error mapping are the critical logic paths; both are tested |
| **Edge cases** | Adequate | Trailing slash, empty base, null token, null body, unknown error code all tested |
| **Contract fidelity** | Good | All endpoints from Phase0 matrix have constants; all error codes have mappings |
| **Readability** | Good | Tests are self-documenting; PASS/FAIL output is clear |
| **Maintainability** | Adequate | Mirror risk noted; future code-gen would improve |
| **Completeness** | Intentionally incomplete | Runtime/device/integration tests deferred by design |

## 5. Recommendations for Next Test Phase

When DevEco Studio and/or a real device become available, add:

1. **ArkTS unit tests** using HarmonyOS test framework (`@ohos/hypium`)
2. **Integration test**: `sendHttpRequest` → rcp → real backend health endpoint
3. **Auth flow test**: login → extract token → call authenticated endpoint → refresh → logout
4. **Streaming test**: SSE consumption from AI tutor endpoint
5. **Error recovery test**: 401 → refresh → retry; 429 → backoff → retry
6. **Lifecycle test**: background → foreground → resume SSE/upload
7. **JSBridge security test** (if ArkWeb lane): wrong origin, malformed input, post-logout
