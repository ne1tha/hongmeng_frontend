# Feasibility Report — HarmonyOS NEXT Minimal Frontend PoC

- **Task**: task-002-minimal-harmonyos-poc-20260630
- **Workspace**: `/mnt/nvme/harmonyos-next-minimal-poc`
- **Timestamp**: 2026-06-30T08:30:00Z
- **degraded_memory**: `ambient_preflight_skipped_unbounded; reason=terminal_bounded_no_hard_timeout`

## 1. Executive Summary

**Feasibility assessment: CONDITIONAL PASS.** The backend communication shape is compatible with HarmonyOS NEXT APIs. The request construction, auth header injection, and error normalization logic can be built and tested incrementally. The primary blockers are not technical infeasibility but missing inputs: production frontend source, DevEco Studio / real device access, and backend contract resolution items from Phase0.

## 2. What Is Proven (host tests / static checks)

| Claim | Evidence | Confidence |
|-------|----------|------------|
| Endpoint constants cover all 7 backend services | `host-tests/apiClient.ts` tests pass; static marker checks confirm `ENDPOINTS` constant exists in `ApiClient.ets` | **High** — Phase0 contract-derived |
| Auth header construction is correct | Tests validate Bearer token injection, null token handling, and auth-free health check | **High** — standard JWT pattern |
| Login/refresh/register payload shapes match backend contract | Tests validate body shapes for all three auth endpoints | **High** — contract-derived |
| Error code → UX mapping is comprehensive | Tests validate all 26 error codes have tier, message, and retry behavior | **High** |
| URL joining handles trailing slashes and throws on empty base | Dedicated edge-case tests pass | **High** |
| Static HarmonyOS project structure is valid | All 14 required files exist; all 15 content markers match | **High** — structural only |
| API adapter is structure-replaceable with real HTTP module | `sendHttpRequest` is a named placeholder; `ApiClient` methods are pure request building | **High** — by design |

## 3. What Is NOT Proven (needs DevEco / HarmonyOS SDK build)

| Claim | Why Not Proven | What's Needed |
|-------|---------------|---------------|
| Compilation under ArkTS/ArkUI | No hvigor or DevEco Studio on this host | DevEco Studio installation; `hvigor assembleHap` |
| ArkTS type-checking passes | `@kit.AbilityKit`, `@kit.PerformanceAnalysisKit`, `@Entry`, `@Component`, etc. are DevEco-synthetic; syntax looks correct but no compiler ran | DevEco build |
| UI renders correctly on device | `Index.ets` UI is scaffolding only; no previewer/emulator available | DevEco Previewer or real device |
| HTTP calls work on real device | `sendHttpRequest` is a placeholder returning null; no rcp / `@ohos.net.http` runtime | Replace with rcp, test against running backend |
| Module resolution works | `import { ApiClient } from '../common/ApiClient'` not tested with ArkTS resolver | DevEco build |
| Resource references resolve | `$string:`, `$media:`, `$color:`, `$profile:` references not validated | DevEco build |

## 4. What Is NOT Proven (needs real device / emulator)

| Claim | Why Not Proven | What's Needed |
|-------|---------------|---------------|
| TLS/certificate validation | No device certificate store to test against | Physical HarmonyOS device + backend TLS setup |
| Network latency / timeout behavior | No real network calls | Device + running backend |
| Streaming (SSE/NDJSON) consumption | No streaming server to connect to | Backend running with AI tutor / lightrag |
| Push notification registration | No Huawei Push Kit integration on either side | Backend Push Kit integration + device |
| Background/foreground lifecycle | No app lifecycle events | Real device testing |
| Secure storage (HUKS) for tokens | No HUKS API testing | Real device |
| `ohos.permission.INTERNET` at runtime | Permission declaration exists in `module.json5` but not runtime-tested | Real device |

## 5. Blocked by External Dependencies

| Blocker | Impact | Resolution Path |
|---------|--------|-----------------|
| Production frontend source unavailable | Cannot map real screens/APIs/dependencies to ArkTS or ArkWeb lanes | `FRONTEND_PENDING` — user must provide frontend |
| WSS active usage unconfirmed | Cannot decide whether to implement native WSS client | Backend owner must confirm (Phase0 gap #1) |
| Push Kit not in backend | Background notifications have no server side | Backend owner must integrate Push Kit (Phase0 gap #2) |
| No file size/MIME limits from backend | Upload client validation uses guesswork placeholders | Backend owner must document limits (Phase0 gap #3) |
| DevEco Studio not on this host | Cannot compile or device-test | Install DevEco Studio or use CI/CD with HarmonyOS SDK |

## 6. Risk Assessment

| Risk | Likelihood | Severity | Mitigation |
|------|-----------|----------|------------|
| ArkTS compilation errors in scaffold | Medium | Low | Fixable incrementally; host tests validate logic shape |
| rcp/@ohos.net.http API mismatch with ApiClient design | Low | Medium | ApiClient isolates request building from HTTP execution; adapters replaceable |
| Monaco/AntV/ECharts in ArkWeb perform poorly | Medium (if present) | High | Needs ArkWeb PoC with real device; cannot assess without frontend source |
| Token storage in HUKS has API surprises | Low | Medium | Standard key-value store; Flutter client already uses similar pattern |
| Backend contract changes before migration completes | Medium | Medium | Contracts are versioned; Phase0 gap list tracks uncertainties |
| HarmonyOS NEXT API changes during migration | Low | High | Target API 12; monitor Huawei changelogs |

## 7. Recommendation

**Proceed to backend contract hardening** while waiting for frontend source and DevEco access. The communication shape is proven at the logic level. When DevEco becomes available, the first action should be: replace `sendHttpRequest` with rcp, build, and run against a health-check endpoint. That single step validates the entire pipeline from ArkTS source → HAP → device → backend.

**Do not attempt to build the full production app yet.** The frontend source is missing, and lane selection is blocked by `FRONTEND_PENDING`. This PoC has established that the skeleton is sound — the next steps are environmental (toolchain, device, backend hardening), not architectural.
