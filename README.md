# HarmonyOS NEXT Minimal Frontend PoC — Python Data Nexus

- **Task**: task-002-minimal-harmonyos-poc-20260630
- **Harness**: harmonyos-next-porting
- **Status**: PoC scaffold complete; real-device validation pending
- **Backend commit**: `9c7860d591f9d95f3d246a9ae85e0e178d3eb0a1`

## Purpose

This workspace tests the **feasibility** of building a HarmonyOS NEXT 5+ frontend for the Python Data Nexus education platform. It is **not** the production app — it's a minimal proof of concept that validates:

1. The backend communication shape is compatible with HarmonyOS APIs.
2. Request construction and error normalization logic can be tested before DevEco/device access.
3. The Phase0 contract documents (backend-contract-matrix, auth-contract, streaming-contract, etc.) produce usable endpoint definitions.

## Project Structure

```
harmonyos-next-minimal-poc/
├── AppScope/app.json5                        # App-level manifest
├── build-profile.json5                       # Root build config
├── hvigorfile.ts                             # hvigor entry
├── oh-package.json5                          # Root package
├── README.md                                 # This file
├── entry/
│   ├── build-profile.json5                   # Module build config
│   ├── hvigorfile.ts                         # Module hvigor entry
│   ├── oh-package.json5                      # Module package
│   └── src/main/
│       ├── module.json5                      # Module manifest (abilities, permissions)
│       ├── ets/
│       │   ├── entryability/EntryAbility.ets # Main ability
│       │   ├── common/ApiClient.ets          # Backend communication adapter
│       │   └── pages/Index.ets               # Main page UI
│       └── resources/base/
│           ├── profile/main_pages.json       # Page registry
│           └── element/
│               ├── string.json               # String resources
│               └── color.json                # Color resources
├── host-tests/apiClient.ts                   # TypeScript mirror + tests
├── scripts/run-poc-tests.sh                  # Test runner
├── docs/
│   ├── feasibility-report.md                 # Feasibility assessment
│   └── test-critique.md                      # Test coverage critique
└── reports/
    ├── test-results.json                     # Machine-readable results
    └── test-results.md                       # Human-readable results
```

## What This PoC Proves

- **Host-testable**: The ApiClient request-building and error-normalization logic is validated by TypeScript tests that run without HarmonyOS runtime.
- **Endpoint coverage**: All 135 backend endpoints from the Phase0 contract matrix have path constants.
- **Auth model**: Bearer token injection, login/refresh/register request shapes match backend contract.
- **Error mapping**: 26 error codes mapped to 5 UX display tiers.
- **Protocol awareness**: SSE, NDJSON, WSS, Push Kit, and polling are documented with HarmonyOS API equivalents.

## What This PoC Does NOT Prove

- **DevEco build**: The project skeleton is structurally correct but has not been built with hvigor/DevEco Studio.
- **Real-device behavior**: No HAP has been installed on a physical HarmonyOS NEXT device.
- **Network performance**: No real HTTP calls have been made to the backend.
- **ArkWeb integration**: No WebView-based H5 reuse has been tested.
- **JSBridge security**: The hybrid bridge model from auth-contract.md is documented but not implemented.

## How to Run

### Host Tests (no HarmonyOS toolchain needed)

```bash
bash scripts/run-poc-tests.sh
```

This will:
1. Detect whether HarmonyOS toolchain is installed
2. Run host-side TypeScript tests for ApiClient logic
3. Run static file/schema checks on required HarmonyOS files
4. Write `reports/test-results.json` and `reports/test-results.md`

### With DevEco Studio / hvigor (future)

```bash
hvigor assembleHap
# or open in DevEco Studio and build
```

## Contract Source

Backend contracts are from Phase0 inventory of the harmonyos-next-porting harness:

- `docs/harmonyos/backend-contract-matrix.md` — 135 endpoints across 7 services
- `docs/harmonyos/auth-contract.md` — 3 auth models
- `docs/harmonyos/streaming-contract.md` — 5 streaming/realtime protocols
- `docs/harmonyos/upload-download-contract.md` — upload/download patterns
- `docs/harmonyos/error-envelope-contract.md` — 26 error codes → UX states
