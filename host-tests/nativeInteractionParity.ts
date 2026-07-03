// host-tests/nativeInteractionParity.ts — W5 r1d native interaction parity guard.
// Evidence ceiling: native_interaction_shape_static. This prevents route-only
// placeholders from being counted as full parity; emulator/runtime proof remains
// owned by W5-DEVECO-TOOLCHAIN and W5-APP-RUNTIME-SMOKE.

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
function readJson<T>(rel: string): T { return JSON.parse(read(rel)) as T; }

interface PageMapEntry { webRoute: string; harmonyRouteId: string; harmonyPagePath: string; lane: string; }
interface PageMap { entries: PageMapEntry[]; }

console.log('\n=== Native Interaction Parity Static Guard ===\n');
const pageMap = readJson<PageMap>('docs/parity/web-page-parity-map.json');
const banned = [
  /native route entry/i,
  /native shell placeholder/i,
  /route entry shape/i,
  /CRUD view-model integration pending runtime/i,
  /stats\/users\/audit view-model integration pending runtime/i,
  /backend\/runtime detail fetch pending/i,
];
const interactionMarkers = [
  'Button(',
  'TextInput(',
  'TextArea(',
  'ForEach(',
  'NativeChartFallback',
  'NativeGraphFallback',
  'RealtimePollFallback',
  'NativeCodeEditorFallback',
  'NativeVideoFallback',
  'NativeStreamingChatFallback',
  'NativeFileUploadFallback',
];
const allowedMostlyStaticRoutes = new Set(['/legal/privacy', '/legal/terms']);
let interactivePages = 0;
const residualRows: { webRoute: string; pagePath: string; issue: string }[] = [];
for (const entry of pageMap.entries) {
  const source = `entry/src/main/ets/${entry.harmonyPagePath}.ets`;
  assert(exists(source), `source exists for ${entry.webRoute}`);
  if (!exists(source)) {
    residualRows.push({ webRoute: entry.webRoute, pagePath: entry.harmonyPagePath, issue: 'missing_source' });
    continue;
  }
  let text = read(source);
  for (const importMatch of text.matchAll(/import\s+\{[^}]+\}\s+from\s+'([^']+)'/g)) {
    const imported = path.normalize(path.join(path.dirname(source), `${importMatch[1]}.ets`));
    if (exists(imported)) {
      text += `\n/* imported feature source: ${imported} */\n` + read(imported);
    }
  }
  for (const rx of banned) {
    const ok = !rx.test(text);
    assert(ok, `${entry.webRoute} source is not route-only placeholder by pattern ${rx}`);
    if (!ok) residualRows.push({ webRoute: entry.webRoute, pagePath: entry.harmonyPagePath, issue: `banned_pattern:${rx}` });
  }
  const hasInteraction = interactionMarkers.some(marker => text.includes(marker));
  if (hasInteraction) interactivePages++;
  if (!allowedMostlyStaticRoutes.has(entry.webRoute)) {
    assert(hasInteraction, `${entry.webRoute} has native interaction/fallback marker`);
    if (!hasInteraction) residualRows.push({ webRoute: entry.webRoute, pagePath: entry.harmonyPagePath, issue: 'missing_interaction_marker' });
  }
}
assert(interactivePages >= 60, `at least 60 mapped pages expose interaction/fallback markers, got ${interactivePages}`);
const report = {
  artifact_type: 'native_interaction_parity_static_report',
  evidence_level: 'native_interaction_shape_static',
  claim_ceiling: 'not_emulator_runtime_or_full_parity',
  mapped_pages: pageMap.entries.length,
  interactive_pages: interactivePages,
  residual_rows: residualRows,
  runtime_evidence: {
    hap_build: false,
    hdc_install: false,
    emulator_launch: false,
    hot_start: false,
    app_runtime_backend_call: false,
  },
};
fs.mkdirSync(path.join(process.cwd(), 'reports'), { recursive: true });
fs.writeFileSync('reports/native-interaction-parity.json', JSON.stringify(report, null, 2) + '\n');
fs.writeFileSync('reports/native-interaction-parity.md', `# Native Interaction Parity Static Guard\n\n- Evidence level: native_interaction_shape_static\n- Mapped pages: ${pageMap.entries.length}\n- Interactive/fallback pages: ${interactivePages}\n- Residual rows: ${residualRows.length}\n- Result: ${failed === 0 ? 'PASS' : 'FAIL'}\n- Runtime proof: pending DevEco SDK / hdc / emulator\n`);

console.log('\n=== Results ===');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
console.log('  Wrote: reports/native-interaction-parity.json');
console.log('  Wrote: reports/native-interaction-parity.md');
if (failed > 0) {
  console.log('\nFailures:');
  for (const f of failures) console.log(`  - ${f}`);
  process.exit(1);
}
console.log('\n  Native interaction parity static guard PASSED.');
