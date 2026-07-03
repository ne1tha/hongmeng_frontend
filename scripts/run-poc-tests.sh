#!/usr/bin/env bash
# scripts/run-poc-tests.sh — HarmonyOS NEXT Program Test Runner
# Runs all host-side TypeScript tests and static file checks for integrated role lanes.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE="$(cd "$SCRIPT_DIR/.." && pwd)"
REPORTS_DIR="$WORKSPACE/reports"
HOST_TESTS_DIR="$WORKSPACE/host-tests"
mkdir -p "$REPORTS_DIR"

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
TOOLCHAIN_STATUS="TOOLCHAIN_MISSING"
HVIGOR_FOUND=false; OHPM_FOUND=false; HDC_FOUND=false; DEVECO_FOUND=false

echo "=== HarmonyOS Toolchain Detection ==="
if command -v hvigor &>/dev/null; then HVIGOR_FOUND=true; echo "  hvigor: FOUND ($(hvigor --version 2>&1 | head -1 || true))"; else echo "  hvigor: NOT FOUND"; fi
if command -v ohpm &>/dev/null; then OHPM_FOUND=true; echo "  ohpm: FOUND ($(ohpm --version 2>&1 | head -1 || true))"; else echo "  ohpm: NOT FOUND"; fi
if command -v hdc &>/dev/null; then HDC_FOUND=true; echo "  hdc: FOUND ($(hdc version 2>&1 | head -1 || true))"; else echo "  hdc: NOT FOUND"; fi
if command -v deveco-studio &>/dev/null || [ -d "$HOME/DevEcoStudio" ] || [ -d "/opt/DevEcoStudio" ]; then DEVECO_FOUND=true; echo "  DevEco Studio: FOUND"; else echo "  DevEco Studio: NOT FOUND"; fi
if $HVIGOR_FOUND && $OHPM_FOUND; then TOOLCHAIN_STATUS="TOOLCHAIN_PARTIAL"; if $HDC_FOUND || $DEVECO_FOUND; then TOOLCHAIN_STATUS="TOOLCHAIN_READY"; fi; fi
echo "  → Toolchain status: $TOOLCHAIN_STATUS"
echo

NODE_RUNNER=""
if command -v npx &>/dev/null && npx tsx --version &>/dev/null 2>&1; then NODE_RUNNER="npx tsx";
elif command -v tsx &>/dev/null; then NODE_RUNNER="tsx";
elif command -v ts-node &>/dev/null; then NODE_RUNNER="ts-node";
elif command -v node &>/dev/null; then NODE_MAJOR=$(node --version 2>/dev/null | sed 's/v//' | cut -d. -f1); if [ "${NODE_MAJOR:-0}" -ge 22 ]; then NODE_RUNNER="node --experimental-strip-types"; fi; fi
if [ -z "$NODE_RUNNER" ] && command -v npm &>/dev/null; then (cd "$WORKSPACE" && npm install --save-dev tsx typescript @types/node 2>&1 | tail -3); NODE_RUNNER="npx tsx"; fi

echo "=== Host-Side TypeScript Tests ==="
echo "  Runner: ${NODE_RUNNER:-none}"
ALL_HOST_PASS=true
ALL_HOST_OUTPUT=""
HOST_TEST_FILES=()
while IFS= read -r f; do HOST_TEST_FILES+=("$(basename "$f")"); done < <(find "$HOST_TESTS_DIR" -maxdepth 1 -type f -name '*.ts' | sort)

if [ -z "$NODE_RUNNER" ]; then
  ALL_HOST_PASS=false
  ALL_HOST_OUTPUT="No TypeScript runner available"
else
  for TEST_FILE in "${HOST_TEST_FILES[@]}"; do
    TEST_PATH="$HOST_TESTS_DIR/$TEST_FILE"
    echo
    echo "--- $TEST_FILE ---"
    cd "$WORKSPACE"
    if TEST_OUTPUT=$($NODE_RUNNER "$TEST_PATH" 2>&1); then
      echo "$TEST_OUTPUT"
      echo "  → $TEST_FILE: PASS"
      ALL_HOST_OUTPUT+="[$TEST_FILE] PASS"$'\n'
    else
      echo "$TEST_OUTPUT"
      echo "  → $TEST_FILE: FAIL"
      ALL_HOST_OUTPUT+="[$TEST_FILE] FAIL"$'\n'
      ALL_HOST_PASS=false
    fi
  done
fi

echo
if $ALL_HOST_PASS; then echo "  → Host tests overall: PASS"; else echo "  → Host tests overall: FAIL"; fi
echo

# Static checks
REQUIRED_FILES=(
  "AppScope/app.json5" "build-profile.json5" "hvigorfile.ts" "oh-package.json5"
  "entry/build-profile.json5" "entry/hvigorfile.ts" "entry/oh-package.json5" "entry/src/main/module.json5"
  "entry/src/main/ets/entryability/EntryAbility.ets" "entry/src/main/ets/pages/Index.ets"
  "entry/src/main/ets/common/ApiClient.ets" "entry/src/main/ets/common/AuthClient.ets" "entry/src/main/ets/common/TokenStore.ets" "entry/src/main/ets/common/ErrorMapper.ets" "entry/src/main/ets/common/ApiContractSnapshot.ets" "entry/src/main/ets/common/RuntimeConfig.ets" "entry/src/main/ets/common/MockData.ets"
  "entry/src/main/ets/navigation/NavShell.ets"
  "entry/src/main/ets/platform/ArkWebBridgeSpike.ets" "entry/src/main/ets/platform/SecureStoreSpike.ets" "entry/src/main/ets/platform/EmulatorHostNetwork.ets" "entry/src/main/ets/platform/PasskeySpike.ets"
  "entry/src/main/resources/base/profile/main_pages.json" "entry/src/main/resources/base/element/string.json" "entry/src/main/resources/base/element/color.json"
  "DEVELOPMENT.md" "TESTING.md" "scripts/run-poc-tests.sh"
)
for f in "$HOST_TESTS_DIR"/*.ts; do REQUIRED_FILES+=("host-tests/$(basename "$f")"); done
while IFS= read -r f; do REQUIRED_FILES+=("${f#$WORKSPACE/}"); done < <(find "$WORKSPACE/entry/src/main/ets/features" -type f -name '*.ets' 2>/dev/null | sort)

echo "=== Static File / Schema Checks ==="
MISSING_FILES=(); SCHEMA_ERRORS=()
for f in "${REQUIRED_FILES[@]}"; do
  if [ -f "$WORKSPACE/$f" ]; then echo "  EXISTS: $f"; else echo "  MISSING: $f"; MISSING_FILES+=("$f"); fi
done
check_marker() { local file="$1" marker="$2" label="$3"; if grep -q "$marker" "$WORKSPACE/$file" 2>/dev/null; then echo "  OK: $file contains '$label'"; else echo "  FAIL: $file missing '$label'"; SCHEMA_ERRORS+=("$file: missing $label"); fi; }
check_marker "entry/src/main/module.json5" "ohos.permission.INTERNET" "INTERNET permission"
check_marker "entry/src/main/ets/common/ApiClient.ets" "ENDPOINTS" "ENDPOINTS"
check_marker "entry/src/main/ets/common/ApiClient.ets" "HARMONY_RUNTIME_BACKEND_CALL" "runtime backend-call marker"
check_marker "entry/src/main/ets/common/RuntimeConfig.ets" "backendBaseUrl" "runtime backend URL want parameter"
check_marker "entry/src/main/ets/common/RuntimeConfig.ets" "mockDataMode" "mock data mode want parameter"
check_marker "entry/src/main/ets/common/MockData.ets" "MOCK_TEST_ACCOUNTS" "mock test accounts"
check_marker "entry/src/main/ets/common/AuthClient.ets" "singleFlightRefresh" "singleFlightRefresh"
check_marker "entry/src/main/ets/navigation/NavShell.ets" "RoleGuard" "RoleGuard"
if [ -f "$WORKSPACE/entry/src/main/ets/features/widgets/WidgetAdapterRegistry.ets" ]; then check_marker "entry/src/main/ets/features/widgets/WidgetAdapterRegistry.ets" "WIDGET_ADAPTERS" "widget adapters"; fi
if [ -f "$WORKSPACE/entry/src/main/ets/features/widgets/WidgetFallbackViews.ets" ]; then check_marker "entry/src/main/ets/features/widgets/WidgetFallbackViews.ets" "widget_adapter_ready" "widget fallback readiness"; fi
if [ -f "$WORKSPACE/entry/src/main/ets/features/StudentLaneRouteRegistry.ets" ]; then check_marker "entry/src/main/ets/features/StudentLaneRouteRegistry.ets" "STUDENT_LANE_ROUTES" "student routes"; fi
if [ -f "$WORKSPACE/entry/src/main/ets/features/teacher/TeacherRouteRegistry.ets" ]; then check_marker "entry/src/main/ets/features/teacher/TeacherRouteRegistry.ets" "ALL_TEACHER_ROUTES" "teacher routes"; fi
if [ -f "$WORKSPACE/entry/src/main/ets/features/admin/AdminRoutes.ets" ]; then check_marker "entry/src/main/ets/features/admin/AdminRoutes.ets" "ADMIN_ROUTES" "admin routes"; fi

STATIC_CHECKS_PASS=true
if [ ${#MISSING_FILES[@]} -ne 0 ] || [ ${#SCHEMA_ERRORS[@]} -ne 0 ]; then STATIC_CHECKS_PASS=false; fi
if $STATIC_CHECKS_PASS; then echo "  → Static checks: PASS"; else echo "  → Static checks: FAIL"; fi

export _WORKSPACE="$WORKSPACE" _TIMESTAMP="$TIMESTAMP" _TOOLCHAIN_STATUS="$TOOLCHAIN_STATUS" _HVIGOR="$HVIGOR_FOUND" _OHPM="$OHPM_FOUND" _HDC="$HDC_FOUND" _DEVECO="$DEVECO_FOUND" _HOST_PASS="$ALL_HOST_PASS" _NODE_RUNNER="${NODE_RUNNER:-none}" _STATIC_PASS="$STATIC_CHECKS_PASS" _REQ_COUNT="${#REQUIRED_FILES[@]}"
printf '%s\0' "${HOST_TEST_FILES[@]}" > "$REPORTS_DIR/.host_tests_tmp"
printf '%s\0' "${MISSING_FILES[@]:-}" > "$REPORTS_DIR/.missing_files_tmp"
printf '%s\0' "${SCHEMA_ERRORS[@]:-}" > "$REPORTS_DIR/.schema_errors_tmp"
python3 <<'PYEOF'
import json, os

def nul(path):
    try:
        raw=open(path,'rb').read()
        return [x for x in raw.decode('utf-8','replace').split('\0') if x]
    except FileNotFoundError:
        return []
def b(x): return x=='true'
workspace=os.environ['_WORKSPACE']; reports=os.path.join(workspace,'reports')
report={
 'artifact_type':'integrated_harmonyos_test_results',
 'task_id':'W5-INTEGRATED-HOST-STATIC-PARITY-GUARD',
 'workspace':workspace,
 'timestamp':os.environ['_TIMESTAMP'],
 'toolchain':{'status':os.environ['_TOOLCHAIN_STATUS'],'hvigor':b(os.environ['_HVIGOR']),'ohpm':b(os.environ['_OHPM']),'hdc':b(os.environ['_HDC']),'deveco_studio':b(os.environ['_DEVECO'])},
 'host_tests':{'passed':b(os.environ['_HOST_PASS']),'runner':os.environ['_NODE_RUNNER'],'files':nul(os.path.join(reports,'.host_tests_tmp'))},
 'static_checks':{'passed':b(os.environ['_STATIC_PASS']),'required_files_count':int(os.environ['_REQ_COUNT']),'missing_files':nul(os.path.join(reports,'.missing_files_tmp')),'schema_errors':nul(os.path.join(reports,'.schema_errors_tmp'))},
 'overall':{'host_tests_pass':b(os.environ['_HOST_PASS']),'static_checks_pass':b(os.environ['_STATIC_PASS']),'toolchain_ready':os.environ['_TOOLCHAIN_STATUS']=='TOOLCHAIN_READY','dev_eco_build_not_attempted':True,'real_device_validation_not_done':True,'evidence_level':'shape_validated_host_static'}
}
open(os.path.join(reports,'test-results.json'),'w').write(json.dumps(report,indent=2)+'\n')
PYEOF
rm -f "$REPORTS_DIR/.host_tests_tmp" "$REPORTS_DIR/.missing_files_tmp" "$REPORTS_DIR/.schema_errors_tmp"
{
  echo "# Integrated W5 Host/Static Parity Test Results"
  echo
  echo "- Timestamp: $TIMESTAMP"
  echo "- Evidence level: shape_validated_host_static"
  echo "- Toolchain: $TOOLCHAIN_STATUS"
  echo "- Host tests: $($ALL_HOST_PASS && echo PASS || echo FAIL)"
  echo "- Static checks: $($STATIC_CHECKS_PASS && echo PASS || echo FAIL)"
  echo "- Test files: ${HOST_TEST_FILES[*]}"
  echo
  echo 'DevEco/emulator and real backend evidence remain blocked and are not claimed.'
} > "$REPORTS_DIR/test-results.md"

echo "  Wrote: $REPORTS_DIR/test-results.json"
echo "  Wrote: $REPORTS_DIR/test-results.md"
echo
printf '================================================\n  Host tests:    %s\n  Static checks: %s\n  Toolchain:     %s\n================================================\n' "$($ALL_HOST_PASS && echo PASS || echo FAIL)" "$($STATIC_CHECKS_PASS && echo PASS || echo FAIL)" "$TOOLCHAIN_STATUS"
if $ALL_HOST_PASS && $STATIC_CHECKS_PASS; then exit 0; else exit 1; fi
