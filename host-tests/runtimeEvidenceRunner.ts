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

console.log('\n=== Runtime Evidence Runner Static Check ===\n');

const runner = readFileSync('scripts/run-runtime-evidence.mjs', 'utf-8');
const runtimeConfig = readFileSync('entry/src/main/ets/common/RuntimeConfig.ets', 'utf-8');
const entryAbility = readFileSync('entry/src/main/ets/entryability/EntryAbility.ets', 'utf-8');
const indexPage = readFileSync('entry/src/main/ets/pages/Index.ets', 'utf-8');

assert(runner.includes("--ps', 'backendBaseUrl'"), 'runner passes backendBaseUrl want parameter to aa start');
assert(runner.includes("--ps', 'autoHealthCheck'"), 'runner enables autoHealthCheck want parameter');
assert(runner.includes('HARMONY_RUNTIME_BACKEND_CALL'), 'runner parses runtime backend-call hilog marker');
assert(runner.includes('APP_RUNTIME_BACKEND_MARKER_NOT_FOUND'), 'runner blocks PASS when backend-call marker is missing');
assert(runner.includes('sanitizeForLog'), 'runner has command/output sanitization');
assert(runner.includes('REDACTED_URL'), 'runner redacts backend URLs in retained reports');
assert(runtimeConfig.includes('RUNTIME_BACKEND_URL_WANT_KEY'), 'RuntimeConfig declares backend URL want key');
assert(runtimeConfig.includes('RUNTIME_AUTO_HEALTH_WANT_KEY'), 'RuntimeConfig declares auto health want key');
assert(entryAbility.includes('RuntimeConfig.applyWantParameters'), 'EntryAbility consumes launch want parameters');
assert(indexPage.includes('RuntimeConfig.shouldAutoHealthCheck()'), 'Index auto-runs health check for runtime evidence');

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
