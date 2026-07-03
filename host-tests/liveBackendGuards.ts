#!/usr/bin/env tsx
import { readFileSync } from 'node:fs';

let passed = 0;
let failed = 0;
const failures: string[] = [];

function assert(condition: boolean, message: string): void {
  if (condition) {
    passed += 1;
    console.log(`  ✓ ${message}`);
  } else {
    failed += 1;
    failures.push(message);
    console.error(`  ✗ ${message}`);
  }
}

function read(path: string): string {
  return readFileSync(path, 'utf-8');
}

console.log('\n=== Live Backend Evidence Guard ===\n');

const runtimeConfig = read('entry/src/main/ets/common/RuntimeConfig.ets');
const entryAbility = read('entry/src/main/ets/entryability/EntryAbility.ets');
const apiClient = read('entry/src/main/ets/common/ApiClient.ets');
const runner = read('scripts/run-runtime-evidence.mjs');
const loginPage = read('entry/src/main/ets/features/auth/AuthLoginPage.ets');
const registerPage = read('entry/src/main/ets/features/auth/AuthRegisterPage.ets');

assert(runtimeConfig.includes('isPlaceholderBackendBaseUrl'), 'RuntimeConfig identifies placeholder backend URLs');
assert(runtimeConfig.includes('api.example.com is mock-only'), 'RuntimeConfig fail-fast message marks api.example.com mock-only');
assert(runtimeConfig.includes('isLiveBackendModeReady'), 'RuntimeConfig exposes live-mode readiness guard');
assert(entryAbility.includes('onNewWant'), 'EntryAbility implements hot-start onNewWant');
assert(entryAbility.match(/RuntimeConfig\.applyWantParameters/g)?.length >= 2, 'EntryAbility applies Want parameters in cold and hot starts');

assert(apiClient.includes('getBackendBaseUrlForCurrentMode'), 'ApiClient default base comes from mode-aware RuntimeConfig');
assert(apiClient.includes('isMockOnlyRuntimeUrl'), 'ApiClient mock interceptor is limited to the mock-only placeholder URL');
assert(apiClient.includes('MOCK_UNMAPPED_ENDPOINT'), 'ApiClient returns explicit unmapped mock error instead of generic success');
assert(!apiClient.includes('"operation-ok"'), 'ApiClient no longer ships generic operation-ok success fallback');
assert(apiClient.includes('mode=mock') && apiClient.includes('localData=true'), 'ApiClient labels local mock runtime markers');
assert(apiClient.includes('mode=live') && apiClient.includes('localData=false'), 'ApiClient labels live runtime markers');
assert(apiClient.includes('Live backend request blocked: placeholder backend URL is mock-only'), 'ApiClient blocks placeholder URL in live mode');

assert(runner.includes("--ps', 'mockDataMode', 'false'"), 'runtime evidence runner launches with mockDataMode=false');
assert(runner.includes('BACKEND_BASE_URL_PLACEHOLDER_OR_MOCK_ONLY'), 'runtime evidence runner rejects placeholder backend URL');
assert(runner.includes('APP_RUNTIME_LOCAL_DATA_MARKER_DISQUALIFIES_LIVE_PASS'), 'runtime evidence runner fails localData=true live proof');
assert(runner.includes('backend_health_probe'), 'runtime evidence runner captures independent health proof');

assert(loginPage.includes('RuntimeConfig.shouldUseMockData()'), 'AuthLoginPage keeps mock and live modes explicitly separated');
assert(loginPage.includes('buildLoginRequest') && loginPage.includes('sendHttpRequest'), 'AuthLoginPage has live login request path');
assert(loginPage.includes('setSession'), 'AuthLoginPage stores live Bearer session in AuthClient');
assert(registerPage.includes('RuntimeConfig.shouldUseMockData()'), 'AuthRegisterPage keeps mock and live modes explicitly separated');
assert(registerPage.includes('buildRegisterRequest') && registerPage.includes('sendHttpRequest'), 'AuthRegisterPage has live register request path');

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
