#!/usr/bin/env bash
# scripts/run-poc-tests.sh — HarmonyOS NEXT Minimal PoC Test Runner
#
# 1. Detect HarmonyOS toolchain (hvigor, ohpm, hdc, DevEco CLI)
# 2. Run host-side TypeScript tests
# 3. Run static file/schema checks
# 4. Write reports/test-results.json and reports/test-results.md
#
# Exit 0 on success, non-zero on host-test or static-check failure.
# TOOLCHAIN_MISSING is reported truthfully and does NOT cause failure.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE="$(cd "$SCRIPT_DIR/.." && pwd)"
REPORTS_DIR="$WORKSPACE/reports"
HOST_TESTS_DIR="$WORKSPACE/host-tests"

mkdir -p "$REPORTS_DIR"

# ---- State ----
TOOLCHAIN_STATUS="TOOLCHAIN_MISSING"
HVIGOR_FOUND=false
OHPM_FOUND=false
HDC_FOUND=false
DEVECO_FOUND=false
HOST_TESTS_PASS=false
STATIC_CHECKS_PASS=false
HOST_TESTS_OUTPUT=""
STATIC_CHECK_ERRORS=""
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# ---- Step 1: Detect HarmonyOS toolchain ----

echo "=== HarmonyOS Toolchain Detection ==="

if command -v hvigor &>/dev/null; then
  HVIGOR_FOUND=true
  echo "  hvigor: FOUND ($(hvigor --version 2>&1 | head -1 || echo 'version unknown'))"
else
  echo "  hvigor: NOT FOUND"
fi

if command -v ohpm &>/dev/null; then
  OHPM_FOUND=true
  echo "  ohpm: FOUND ($(ohpm --version 2>&1 | head -1 || echo 'version unknown'))"
else
  echo "  ohpm: NOT FOUND"
fi

if command -v hdc &>/dev/null; then
  HDC_FOUND=true
  echo "  hdc: FOUND ($(hdc version 2>&1 | head -1 || echo 'version unknown'))"
else
  echo "  hdc: NOT FOUND"
fi

if command -v deveco-studio &>/dev/null || [ -d "$HOME/DevEcoStudio" ] || [ -d "/opt/DevEcoStudio" ]; then
  DEVECO_FOUND=true
  echo "  DevEco Studio: FOUND"
else
  echo "  DevEco Studio: NOT FOUND"
fi

if $HVIGOR_FOUND && $OHPM_FOUND; then
  TOOLCHAIN_STATUS="TOOLCHAIN_PARTIAL"
  if $HDC_FOUND || $DEVECO_FOUND; then
    TOOLCHAIN_STATUS="TOOLCHAIN_READY"
  fi
fi

echo "  → Toolchain status: $TOOLCHAIN_STATUS"
echo ""

# ---- Step 2: Run host-side tests ----

echo "=== Host-Side TypeScript Tests ==="

HOST_TEST_FILE="$HOST_TESTS_DIR/apiClient.ts"

if [ ! -f "$HOST_TEST_FILE" ]; then
  echo "  ERROR: Host test file not found at $HOST_TEST_FILE"
  HOST_TESTS_OUTPUT="Test file missing: $HOST_TEST_FILE"
  HOST_TESTS_PASS=false
else
  # Try tsx first (modern), fall back to ts-node, then node --import tsx
  NODE_RUNNER=""
  if command -v npx &>/dev/null && npx tsx --version &>/dev/null 2>&1; then
    NODE_RUNNER="npx tsx"
  elif command -v tsx &>/dev/null; then
    NODE_RUNNER="tsx"
  elif command -v ts-node &>/dev/null; then
    NODE_RUNNER="ts-node"
  elif command -v node &>/dev/null; then
    # node >= 22 with --experimental-strip-types might work
    NODE_VERSION=$(node --version 2>/dev/null | sed 's/v//' | cut -d. -f1)
    if [ "${NODE_VERSION:-0}" -ge 22 ]; then
      NODE_RUNNER="node --experimental-strip-types"
    fi
  fi

  if [ -z "$NODE_RUNNER" ]; then
    echo "  No TypeScript runner found (tsx, ts-node, or node>=22 required)."
    echo "  Installing tsx via npm..."
    if command -v npm &>/dev/null; then
      cd "$WORKSPACE"
      npm install --save-dev tsx typescript @types/node 2>&1 | tail -3
      NODE_RUNNER="npx tsx"
    else
      echo "  npm not available. Cannot run host tests."
      HOST_TESTS_OUTPUT="No TypeScript runner available (no tsx, ts-node, node>=22, or npm)"
      HOST_TESTS_PASS=false
    fi
  fi

  if [ -n "$NODE_RUNNER" ]; then
    echo "  Runner: $NODE_RUNNER"
    echo "  File: $HOST_TEST_FILE"
    echo ""

    cd "$WORKSPACE"
    if HOST_TESTS_OUTPUT=$($NODE_RUNNER "$HOST_TEST_FILE" 2>&1); then
      HOST_TESTS_PASS=true
      echo "$HOST_TESTS_OUTPUT"
      echo ""
      echo "  → Host tests: PASS"
    else
      HOST_TESTS_PASS=false
      echo "$HOST_TESTS_OUTPUT"
      echo ""
      echo "  → Host tests: FAIL"
    fi
  fi
fi

echo ""

# ---- Step 3: Static file/schema checks ----

echo "=== Static File / Schema Checks ==="

REQUIRED_FILES=(
  "AppScope/app.json5"
  "build-profile.json5"
  "hvigorfile.ts"
  "oh-package.json5"
  "entry/build-profile.json5"
  "entry/hvigorfile.ts"
  "entry/oh-package.json5"
  "entry/src/main/module.json5"
  "entry/src/main/ets/entryability/EntryAbility.ets"
  "entry/src/main/ets/pages/Index.ets"
  "entry/src/main/ets/common/ApiClient.ets"
  "entry/src/main/resources/base/profile/main_pages.json"
  "entry/src/main/resources/base/element/string.json"
  "entry/src/main/resources/base/element/color.json"
)

MISSING_FILES=()
SCHEMA_ERRORS=()

for f in "${REQUIRED_FILES[@]}"; do
  if [ -f "$WORKSPACE/$f" ]; then
    echo "  EXISTS: $f"
  else
    echo "  MISSING: $f"
    MISSING_FILES+=("$f")
  fi
done

# Content marker checks
echo ""
echo "--- Content marker checks ---"

check_marker() {
  local file="$1"
  local marker="$2"
  local label="$3"
  if grep -q "$marker" "$WORKSPACE/$file" 2>/dev/null; then
    echo "  OK: $file contains '$label'"
  else
    echo "  FAIL: $file does not contain '$label'"
    SCHEMA_ERRORS+=("$file: missing marker '$label'")
  fi
}

check_marker "AppScope/app.json5" "bundleName" "bundleName"
check_marker "entry/src/main/module.json5" "ohos.permission.INTERNET" "INTERNET permission"
check_marker "entry/src/main/module.json5" "EntryAbility" "EntryAbility main element"
check_marker "entry/src/main/module.json5" "main_pages" "pages profile ref"
check_marker "entry/src/main/ets/entryability/EntryAbility.ets" "EntryAbility" "EntryAbility class"
check_marker "entry/src/main/ets/entryability/EntryAbility.ets" "loadContent" "loadContent call"
check_marker "entry/src/main/ets/entryability/EntryAbility.ets" "pages/Index" "Index page ref"
check_marker "entry/src/main/ets/pages/Index.ets" "@Entry" "Index @Entry decorator"
check_marker "entry/src/main/ets/pages/Index.ets" "@Component" "Index @Component decorator"
check_marker "entry/src/main/ets/pages/Index.ets" "ApiClient" "ApiClient import"
check_marker "entry/src/main/ets/common/ApiClient.ets" "ENDPOINTS" "ENDPOINTS constant"
check_marker "entry/src/main/ets/common/ApiClient.ets" "ERROR_UX_MAP" "ERROR_UX_MAP constant"
check_marker "entry/src/main/ets/common/ApiClient.ets" "buildLoginRequest" "buildLoginRequest method"
check_marker "entry/src/main/ets/common/ApiClient.ets" "normalizeError" "normalizeError method"
check_marker "entry/src/main/resources/base/profile/main_pages.json" "pages/Index" "Index in main_pages"

if [ ${#MISSING_FILES[@]} -eq 0 ] && [ ${#SCHEMA_ERRORS[@]} -eq 0 ]; then
  STATIC_CHECKS_PASS=true
  echo ""
  echo "  → Static checks: PASS"
else
  STATIC_CHECKS_PASS=false
  for f in "${MISSING_FILES[@]}"; do
    STATIC_CHECK_ERRORS+="MISSING: $f"$'\n'
  done
  for e in "${SCHEMA_ERRORS[@]}"; do
    STATIC_CHECK_ERRORS+="SCHEMA: $e"$'\n'
  done
  echo ""
  echo "  → Static checks: FAIL"
fi

echo ""

# ---- Step 4: Write reports ----

# JSON report — uses python3 stdlib json (no jq dependency)
# Pass all values through environment to avoid shell/Python quoting conflicts.
export _POC_WORKSPACE="$WORKSPACE"
export _POC_TIMESTAMP="$TIMESTAMP"
export _POC_TOOLCHAIN_STATUS="$TOOLCHAIN_STATUS"
export _POC_HVIGOR="$HVIGOR_FOUND"
export _POC_OHPM="$OHPM_FOUND"
export _POC_HDC="$HDC_FOUND"
export _POC_DEVECO="$DEVECO_FOUND"
export _POC_HOST_PASS="$HOST_TESTS_PASS"
export _POC_NODE_RUNNER="${NODE_RUNNER:-none}"
export _POC_STATIC_PASS="$STATIC_CHECKS_PASS"
export _POC_REQ_COUNT="${#REQUIRED_FILES[@]}"
export _POC_MISSING_COUNT="${#MISSING_FILES[@]}"
export _POC_SCHEMA_COUNT="${#SCHEMA_ERRORS[@]}"

# Serialise bash arrays as NUL-delimited strings (safe for all filenames).
printf '%s\0' "${MISSING_FILES[@]:-}" > "$REPORTS_DIR/.missing_files_tmp"
printf '%s\0' "${SCHEMA_ERRORS[@]:-}" > "$REPORTS_DIR/.schema_errors_tmp"
export _POC_MISSING_FILE="$REPORTS_DIR/.missing_files_tmp"
export _POC_SCHEMA_FILE="$REPORTS_DIR/.schema_errors_tmp"

python3 << 'PYEOF'
import json, os

def read_nul_lines(path):
    """Read NUL-delimited lines, skip empty input."""
    try:
        with open(path, 'rb') as f:
            raw = f.read()
        if not raw:
            return []
        return [s for s in raw.decode('utf-8', errors='replace').split('\0') if s]
    except FileNotFoundError:
        return []

def _bool(s):
    return s == 'true'

report = {
    "artifact_type": "poc_test_results",
    "task_id": "task-002-minimal-harmonyos-poc-20260630",
    "workspace": os.environ["_POC_WORKSPACE"],
    "timestamp": os.environ["_POC_TIMESTAMP"],
    "toolchain": {
        "status": os.environ["_POC_TOOLCHAIN_STATUS"],
        "hvigor": _bool(os.environ["_POC_HVIGOR"]),
        "ohpm": _bool(os.environ["_POC_OHPM"]),
        "hdc": _bool(os.environ["_POC_HDC"]),
        "deveco_studio": _bool(os.environ["_POC_DEVECO"]),
    },
    "host_tests": {
        "passed": _bool(os.environ["_POC_HOST_PASS"]),
        "runner": os.environ["_POC_NODE_RUNNER"],
    },
    "static_checks": {
        "passed": _bool(os.environ["_POC_STATIC_PASS"]),
        "required_files_count": int(os.environ["_POC_REQ_COUNT"]),
        "missing_files": read_nul_lines(os.environ["_POC_MISSING_FILE"]),
        "schema_errors": read_nul_lines(os.environ["_POC_SCHEMA_FILE"]),
    },
    "overall": {
        "host_tests_pass": _bool(os.environ["_POC_HOST_PASS"]),
        "static_checks_pass": _bool(os.environ["_POC_STATIC_PASS"]),
        "toolchain_ready": os.environ["_POC_TOOLCHAIN_STATUS"] == "TOOLCHAIN_READY",
        "dev_eco_build_not_attempted": True,
        "real_device_validation_not_done": True,
    },
}

out_path = os.path.join(os.environ["_POC_WORKSPACE"], "reports", "test-results.json")
with open(out_path, "w") as f:
    json.dump(report, f, indent=2)
    f.write("\n")
print(f"  Wrote: {out_path}")
PYEOF

# Clean up temp files
rm -f "$REPORTS_DIR/.missing_files_tmp" "$REPORTS_DIR/.schema_errors_tmp"

# Markdown report
HOST_STATUS="FAIL"
if $HOST_TESTS_PASS; then HOST_STATUS="PASS"; fi
STATIC_STATUS="FAIL"
if $STATIC_CHECKS_PASS; then STATIC_STATUS="PASS"; fi

cat > "$REPORTS_DIR/test-results.md" << MDEOF
# PoC Test Results — HarmonyOS NEXT Minimal Frontend

- **Task**: task-002-minimal-harmonyos-poc-20260630
- **Timestamp**: $TIMESTAMP
- **Workspace**: $WORKSPACE

## Toolchain

| Tool | Status |
|------|--------|
| hvigor | $($HVIGOR_FOUND && echo '✅ Found' || echo '❌ Not found') |
| ohpm | $($OHPM_FOUND && echo '✅ Found' || echo '❌ Not found') |
| hdc | $($HDC_FOUND && echo '✅ Found' || echo '❌ Not found') |
| DevEco Studio | $($DEVECO_FOUND && echo '✅ Found' || echo '❌ Not found') |
| **Overall** | **$TOOLCHAIN_STATUS** |

## Host Tests (TypeScript)

- **Result**: $HOST_STATUS
- **Runner**: ${NODE_RUNNER:-none}
- **File**: host-tests/apiClient.ts

\`\`\`
$HOST_TESTS_OUTPUT
\`\`\`

## Static File / Schema Checks

- **Result**: $STATIC_STATUS
- **Required files**: ${#REQUIRED_FILES[@]}
- **Missing**: ${#MISSING_FILES[@]}
- **Schema errors**: ${#SCHEMA_ERRORS[@]}

MDEOF

if [ ${#MISSING_FILES[@]} -gt 0 ]; then
  echo "" >> "$REPORTS_DIR/test-results.md"
  echo "### Missing Files" >> "$REPORTS_DIR/test-results.md"
  for f in "${MISSING_FILES[@]}"; do
    echo "- \`$f\`" >> "$REPORTS_DIR/test-results.md"
  done
fi

if [ ${#SCHEMA_ERRORS[@]} -gt 0 ]; then
  echo "" >> "$REPORTS_DIR/test-results.md"
  echo "### Schema Errors" >> "$REPORTS_DIR/test-results.md"
  for e in "${SCHEMA_ERRORS[@]}"; do
    echo "- $e" >> "$REPORTS_DIR/test-results.md"
  done
fi

cat >> "$REPORTS_DIR/test-results.md" << MDEOF

## Summary

| Check | Result |
|-------|--------|
| Host tests (TypeScript) | $HOST_STATUS |
| Static file/schema checks | $STATIC_STATUS |
| DevEco/HarmonyOS SDK build | NOT ATTEMPTED ($TOOLCHAIN_STATUS) |
| Real device / emulator validation | NOT DONE |
MDEOF

echo "  Wrote: $REPORTS_DIR/test-results.md"

# ---- Final exit ----
echo ""
echo "================================================"
echo "  Host tests:    $HOST_STATUS"
echo "  Static checks: $STATIC_STATUS"
echo "  Toolchain:     $TOOLCHAIN_STATUS"
echo "================================================"

if $HOST_TESTS_PASS && $STATIC_CHECKS_PASS; then
  echo "  Overall: PASS (within testable scope)"
  exit 0
else
  echo "  Overall: FAIL"
  exit 1
fi
