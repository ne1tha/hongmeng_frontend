# Development Guide — HarmonyOS NEXT Frontend Migration

**Program**: harmonyos-next-frontend-migration-urgent
**Wave**: W0 (Foundation)
**Branch**: `program/harmonyos-full-parity/w0-repo-20260702-2330`
**Base commit**: `a2059fd`
**Last updated**: 2026-07-02

> **Anti-scope-reduction marker**: Full Web parity with real backend integration remains the final target. Mock-only, partial-scope, or toolchain-absent claims do not satisfy completion. This branch is a governance/testing baseline — it is NOT the final deliverable.

## 1. Environment Setup

### 1.1 Required Tools

| Tool | Required For | Status (2026-07-02) |
|------|-------------|---------------------|
| **DevEco Studio** 5.0+ | ArkTS compilation, HAP packaging, emulator, device deployment | ❌ NOT INSTALLED on this host |
| **hvigor** | CLI build (`hvigor assembleHap`) | ❌ NOT INSTALLED |
| **ohpm** | HarmonyOS package manager | ❌ NOT INSTALLED |
| **hdc** | Device/emulator bridge (ADB equivalent) | ❌ NOT INSTALLED |
| **Node.js** >= 18 | Host-side TypeScript tests | ✅ Available (with npx/tsx) |
| **Python** 3.x | Test report generation | ✅ Available |

### 1.2 Installing HarmonyOS Toolchain

1. Download DevEco Studio from [Huawei Developer Portal](https://developer.huawei.com/consumer/en/deveco-studio/)
2. Install and run — hvigor, ohpm, and hdc are bundled with DevEco Studio
3. Add to PATH:
   ```bash
   export PATH="$HOME/DevEcoStudio/bin:$PATH"
   export PATH="$HOME/DevEcoStudio/harmonyos-sdk/toolchains:$PATH"
   ```
4. Verify:
   ```bash
   hvigor --version
   ohpm --version
   hdc version
   ```

### 1.3 Workspace Setup (No DevEco)

```bash
git clone /mnt/nvme/harmonyos-next-minimal-poc
cd harmonyos-next-minimal-poc
# or use worktree:
git worktree add /mnt/nvme/harmonyos-worktrees/w0-repo-20260702-2330 program/harmonyos-full-parity/w0-repo-20260702-2330
```

## 2. Project Structure

```
harmonyos-next-minimal-poc/
├── AppScope/app.json5                    # App manifest (bundleName, appId)
├── build-profile.json5                   # Root build config
├── hvigorfile.ts                         # hvigor entry point
├── oh-package.json5                      # Root dependencies
├── README.md                             # PoC overview
├── DEVELOPMENT.md                        # This file
├── TESTING.md                            # Testing conventions
├── entry/
│   ├── build-profile.json5               # Module build config
│   ├── hvigorfile.ts                     # Module hvigor entry
│   ├── oh-package.json5                  # Module dependencies
│   └── src/main/
│       ├── module.json5                  # Module manifest (abilities, permissions)
│       ├── ets/
│       │   ├── entryability/EntryAbility.ets  # Main ability lifecycle
│       │   ├── common/ApiClient.ets           # Backend communication adapter
│       │   └── pages/Index.ets                # Main page UI
│       └── resources/base/
│           ├── profile/main_pages.json        # Page registry
│           └── element/
│               ├── string.json                # String resources
│               └── color.json                 # Color resources
├── host-tests/
│   └── apiClient.ts                      # TypeScript mirror of ApiClient + tests
├── scripts/
│   └── run-poc-tests.sh                  # Automated test runner
├── docs/
│   ├── feasibility-report.md             # Feasibility assessment
│   ├── test-critique.md                  # Test coverage critique
│   └── governance/                       # Governance documents (W0-REPO)
│       ├── branch-plan.md                # Branch isolation & merge strategy
│       └── evidence-templates/           # Manual evidence collection templates
│           ├── deveco-build-evidence.md
│           ├── device-test-evidence.md
│           └── manual-test-evidence.md
└── reports/
    ├── test-results.json                 # Machine-readable test results
    └── test-results.md                   # Human-readable test results
```

## 3. Build & Run

### 3.1 Host Tests (Always Available)

```bash
bash scripts/run-poc-tests.sh
```

Runs TypeScript tests for ApiClient request-building and error-mapping logic. No HarmonyOS toolchain needed.

### 3.2 DevEco Build (Requires Toolchain)

```bash
hvigor assembleHap
# HAP output: entry/build/default/outputs/default/entry-default-signed.hap
```

### 3.3 Emulator Run (Requires Toolchain)

```bash
hdc install entry/build/default/outputs/default/entry-default-signed.hap
hdc shell aa start -a EntryAbility -b com.example.pythondatanexus
```

### 3.4 Real Device (Requires Toolchain + Device)

Same as emulator, with device connected via USB/WiFi and developer mode enabled.

## 4. Coding Conventions

### 4.1 ArkTS (`.ets` files)

- Follow HarmonyOS [ArkTS coding conventions](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkts-coding-style)
- Use `@Entry` and `@Component` decorators for pages and components
- Keep `ApiClient` methods pure: request building only, no side effects
- Isolate HTTP execution behind `sendHttpRequest` so it can be swapped for rcp later

### 4.2 TypeScript Mirror (`host-tests/apiClient.ts`)

- **CRITICAL**: Any change to `ApiClient.ets` MUST be mirrored in `apiClient.ts`
- The TypeScript file is the testable mirror — if they diverge, tests pass but ArkTS code is wrong
- Future: consider code generation from shared schema (see `docs/test-critique.md` §3.1)

### 4.3 Branch & Commit

- Branch naming: `program/harmonyos-full-parity/{wave_id}/{task_id}`
- Commit messages: `{type}: {description}` with Co-Authored-By trailer
- Types: `feat`, `fix`, `docs`, `test`, `governance`, `chore`
- No direct commits to `main` — all work through feature branches with merge gates

### 4.4 Dependencies

- Managed through `oh-package.json5` (root and module-level)
- Do not add dependencies without documenting why they are needed
- No npm dependencies for production code — `host-tests` may use dev dependencies

## 5. Known Toolchain Gaps

| Gap | Impact | Workaround |
|-----|--------|------------|
| No DevEco Studio | Cannot compile ArkTS, build HAP, run emulator | Host tests validate logic; DevEco evidence from user side |
| No real device | Cannot test runtime behavior, TLS, permissions, lifecycle | Documented as NOT ATTEMPTED in evidence templates |
| No backend running | Cannot test HTTP integration | W0-BACKEND task addresses this in parallel |
| TypeScript mirror risk | ApiClient.ets and apiClient.ts may diverge | Mirrors documented in TESTING.md; code-gen recommended for W1+ |

## 6. W1+ Onboarding

When W1-FOUNDATION begins:
1. Read this file and TESTING.md first
2. Run `bash scripts/run-poc-tests.sh` to verify baseline
3. Branch from this worktree (not from main directly)
4. See `docs/governance/branch-plan.md` for isolation rules
5. Use `docs/governance/evidence-templates/` for DevEco/device evidence collection

## Runtime Evidence Runner (DevEco host)

This repository now includes a claim-bounded runtime evidence runner for the DevEco-capable host:

```bash
node scripts/run-runtime-evidence.mjs \
  --backend-base-url http://<backend-host>:<port> \
  --sdk-home <DevEco-or-HarmonyOS-SDK-home>
```

The runner discovers `hvigor`, `ohpm`, and `hdc`, runs `hvigor assembleHap`, installs the HAP with `hdc install`, launches `EntryAbility`, relaunches it for hot-start evidence, and writes `reports/runtime-evidence-report.json` plus per-step logs under `reports/runtime-evidence-logs/`.

Evidence boundary: a PASS from this runner is only `emulator_runtime_smoke`; full parity still requires role-flow visual/API inspection and Program W6 final review. On Linux without HarmonyOS SDK components, the runner correctly emits `blocked_runtime_evidence` instead of pretending runtime validation passed.
