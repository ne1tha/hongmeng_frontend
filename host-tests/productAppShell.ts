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

console.log('\n=== Product App Shell Guard ===\n');

const index = readFileSync('entry/src/main/ets/pages/Index.ets', 'utf-8');
const diagnostics = readFileSync('entry/src/main/ets/features/debug/DebugDiagnosticsPanel.ets', 'utf-8');
const pages = readFileSync('entry/src/main/resources/base/profile/main_pages.json', 'utf-8');

assert(index.includes('Product App Shell'), 'Index is explicitly product app shell');
assert(index.includes('Python Data Nexus'), 'brand title present on product shell');
assert(index.includes('登录并进入工作台'), 'login CTA present');
assert(index.includes('注册账号'), 'register entry present');
assert(index.includes('忘记密码'), 'forgot password entry present');
assert(index.includes('公开课程'), 'public course entry present');
assert(index.includes('学习资源'), 'public resource entry present');
assert(index.includes('学习首页'), 'student role home exists');
assert(index.includes('教师工作台'), 'teacher/classroom role home exists');
assert(index.includes('管理控制台'), 'admin role home exists');
assert(index.includes('getUIContext().getRouter().pushUrl') || index.includes('router.pushUrl'), 'product shell can navigate to registered pages');
assert(index.includes('RuntimeConfig.shouldAutoHealthCheck()'), 'runtime runner auto probe remains supported without UI debug page');
assert(index.includes('DebugDiagnosticsPanel'), 'diagnostics exists but is separately gated');
assert(index.includes('debugTapCount >= 5'), 'diagnostics require hidden unlock gesture');

assert(!index.includes("Text('Backend:'"), 'product first page does not show backend label');
assert(!index.includes("Button('Health Check'"), 'product first page does not expose health-check button');
assert(!index.includes('HarmonyOS NEXT PoC'), 'product first page no longer claims PoC');
assert(!index.includes('PoC — no real device execution'), 'product first page no longer displays no-device PoC footer');
assert(!index.includes('快速体验'), 'product first page does not expose demo quick-role shortcuts');
assert(!index.includes("Button('学生端'"), 'product first page does not expose student demo shortcut');
assert(!index.includes("Button('教师端'"), 'product first page does not expose teacher demo shortcut');
assert(!index.includes("Button('管理端'"), 'product first page does not expose admin demo shortcut');

assert(diagnostics.includes('Developer Diagnostics'), 'debug diagnostics panel exists outside product landing');
assert(diagnostics.includes('Run Service Diagnostics'), 'diagnostics retain service check only in hidden panel');
assert(diagnostics.includes('RuntimeConfig.getDefaultBackendBaseUrl()'), 'diagnostics use runtime config, not product first-page input');
assert(pages.includes('pages/Index'), 'product shell page registered as entry page');

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
