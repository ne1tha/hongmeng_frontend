// host-tests/runtimeRouteRegistration.ts — W5 runtime route registration static guard.
// Evidence ceiling: route_startable_shape_static. It proves page registration shape,
// not DevEco/emulator runtime execution.

import fs from 'node:fs';
import path from 'node:path';

let passed = 0;
let failed = 0;
const failures: string[] = [];
function assert(condition: boolean, label: string): void {
  if (condition) { passed++; console.log(`  PASS: ${label}`); }
  else { failed++; failures.push(label); console.log(`  FAIL: ${label}`); }
}
function read(rel: string): string { return fs.readFileSync(path.join(process.cwd(), rel), 'utf8'); }
function exists(rel: string): boolean { return fs.existsSync(path.join(process.cwd(), rel)); }

console.log('\n=== Runtime Route Registration Static Guard ===\n');

const mainPages = JSON.parse(read('entry/src/main/resources/base/profile/main_pages.json')) as { src: string[] };
const src = new Set(mainPages.src);
const requiredRegistryFiles = [
  'entry/src/main/ets/features/StudentLaneRouteRegistry.ets',
  'entry/src/main/ets/features/teacher/TeacherRouteRegistry.ets',
  'entry/src/main/ets/features/admin/AdminRoutes.ets',
];
const routePaths = new Set<string>();
for (const file of requiredRegistryFiles) {
  const text = read(file);
  const matches = text.matchAll(/pagePath:\s*'([^']+)'/g);
  for (const m of matches) { routePaths.add(m[1]); }
}
routePaths.add('pages/Index');

assert(routePaths.size >= 70, `combined route registry exposes >=70 page paths including base/admin/student/teacher, got ${routePaths.size}`);
for (const pagePath of Array.from(routePaths).sort()) {
  assert(src.has(pagePath), `main_pages registers ${pagePath}`);
  const file = `entry/src/main/ets/${pagePath}.ets`;
  assert(exists(file), `page source exists for ${pagePath}`);
  if (exists(file)) {
    const text = read(file);
    assert(text.includes('@Entry'), `page source has @Entry for ${pagePath}`);
    assert(text.includes('@Component'), `page source has @Component for ${pagePath}`);
  }
}

const navShell = read('entry/src/main/ets/navigation/NavShell.ets');
const fullRegistry = read('entry/src/main/ets/navigation/FullRouteRegistry.ets');
assert(navShell.includes('routeRegistry: AppRoute[] = ROUTE_REGISTRY'), 'NavRouter accepts injectable route registry');
assert(navShell.includes('this.routeRegistry.find'), 'NavRouter uses injected registry for route lookup');
assert(fullRegistry.includes('STUDENT_LANE_ROUTES'), 'FullRouteRegistry includes student lane');
assert(fullRegistry.includes('ALL_TEACHER_ROUTES'), 'FullRouteRegistry includes teacher lane');
assert(fullRegistry.includes('ADMIN_ROUTES'), 'FullRouteRegistry includes admin lane');

const deferred = read('entry/src/main/ets/features/teacher/DeferredPageStubs.ets');
assert(!/^\s*@Entry/m.test(deferred), 'DeferredPageStubs no longer contains active @Entry decorators');
assert(deferred.includes('NativeGraphFallback') && deferred.includes('NativeChartFallback') && deferred.includes('RealtimePollFallback'), 'DeferredPageStubs preserves widget fallback evidence anchors');

console.log('\n=== Results ===');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failed > 0) {
  console.log('\nFailures:');
  for (const f of failures) console.log(`  - ${f}`);
  process.exit(1);
}
console.log('\n  Runtime route registration static guard PASSED.');
