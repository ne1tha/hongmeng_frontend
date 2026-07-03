// host-tests/webParityCoverage.ts — W5 full web→Harmony parity coverage guard.
// Evidence ceiling: shape_validated_host_static. This proves inventory parity and
// route/API classification against the current local Web repo; it does not prove
// DevEco/emulator runtime, HAP install, hot-start, or real app-backend traffic.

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

interface PageMapEntry {
  webRoute: string;
  webFile: string;
  webLoc: number;
  harmonyRouteId: string;
  harmonyPagePath: string;
  lane: string;
  parityStatus: string;
  runtimeEvidence: string;
}
interface ApiMapEntry {
  webRoute: string;
  webFile: string;
  methods: string[];
  webLoc: number;
  harmonyNativeSurface: string;
  parityStatus: string;
  runtimeEvidence: string;
  transportNote: string;
}
interface PageMap { entries: PageMapEntry[]; counts: { webPages: number }; claim_ceiling: string; }
interface ApiMap { entries: ApiMapEntry[]; counts: { webApiRouteHandlers: number }; claim_ceiling: string; }

const workspace = process.cwd();
const webRoot = process.env.WEB_REPO_ROOT || '/mnt/nvme/python-data-nexus';
const webAppRoot = path.join(webRoot, 'apps/web/app');

function walk(dir: string, pred: (file: string) => boolean, out: string[] = []): string[] {
  if (!fs.existsSync(dir)) return out;
  for (const name of fs.readdirSync(dir)) {
    const p = path.join(dir, name);
    const st = fs.statSync(p);
    if (st.isDirectory()) walk(p, pred, out);
    else if (pred(p)) out.push(p);
  }
  return out;
}
function routeFromAppFile(file: string, kind: 'page' | 'api'): string {
  const rel = path.relative(webAppRoot, file).split(path.sep);
  rel.pop();
  const parts = rel.filter(part => !(part.startsWith('(') && part.endsWith(')')));
  const route = '/' + parts.join('/');
  return route === '/' ? '/' : route;
}
function loc(file: string): number { return fs.readFileSync(file, 'utf8').split(/\r?\n/).length; }
function methods(file: string): string[] {
  const text = fs.readFileSync(file, 'utf8');
  return Array.from(new Set(Array.from(text.matchAll(/export\s+(?:async\s+)?function\s+(GET|POST|PUT|PATCH|DELETE|OPTIONS|HEAD)\b/g)).map(m => m[1]))).sort();
}
function sameList(a: string[], b: string[]): boolean { return JSON.stringify([...a].sort()) === JSON.stringify([...b].sort()); }

console.log('\n=== Web→Harmony Full Parity Inventory Guard ===\n');
assert(fs.existsSync(webAppRoot), `Web app root exists: ${webAppRoot}`);

const pageMap = readJson<PageMap>('docs/parity/web-page-parity-map.json');
const apiMap = readJson<ApiMap>('docs/parity/web-api-parity-map.json');

const webPages = walk(webAppRoot, f => f.endsWith(`${path.sep}page.tsx`)).map(f => ({
  webRoute: routeFromAppFile(f, 'page'),
  webFile: path.relative(path.join(webRoot, 'apps/web'), f).split(path.sep).join('/'),
  webLoc: loc(f),
})).sort((a, b) => a.webRoute.localeCompare(b.webRoute));
const webApis = walk(path.join(webAppRoot, 'api'), f => f.endsWith(`${path.sep}route.ts`)).map(f => ({
  webRoute: routeFromAppFile(f, 'api'),
  webFile: path.relative(path.join(webRoot, 'apps/web'), f).split(path.sep).join('/'),
  methods: methods(f),
  webLoc: loc(f),
})).sort((a, b) => a.webRoute.localeCompare(b.webRoute));

const mappedPageRoutes = pageMap.entries.map(e => e.webRoute).sort();
const currentPageRoutes = webPages.map(e => e.webRoute).sort();
const mappedApiRoutes = apiMap.entries.map(e => e.webRoute).sort();
const currentApiRoutes = webApis.map(e => e.webRoute).sort();

assert(pageMap.counts.webPages === pageMap.entries.length, 'page map count matches entries length');
assert(apiMap.counts.webApiRouteHandlers === apiMap.entries.length, 'API map count matches entries length');
assert(pageMap.entries.length === 67, `page map keeps expected 67 Web pages, got ${pageMap.entries.length}`);
assert(apiMap.entries.length === 58, `API map keeps expected 58 Next API route handlers, got ${apiMap.entries.length}`);
assert(sameList(mappedPageRoutes, currentPageRoutes), 'page map exactly matches current Web page routes');
assert(sameList(mappedApiRoutes, currentApiRoutes), 'API map exactly matches current Web API routes');

const pageByRoute = new Map(webPages.map(e => [e.webRoute, e]));
for (const entry of pageMap.entries) {
  const actual = pageByRoute.get(entry.webRoute);
  assert(actual !== undefined, `mapped page route exists in Web repo: ${entry.webRoute}`);
  if (actual) {
    assert(actual.webFile === entry.webFile, `mapped page file matches current Web repo for ${entry.webRoute}`);
  }
  assert(entry.parityStatus === 'route_startable_shape_static', `page ${entry.webRoute} has truthful static claim ceiling`);
  assert(entry.runtimeEvidence === 'pending_deveco_sdk_hdc_emulator', `page ${entry.webRoute} marks runtime evidence pending`);
}

const apiByRoute = new Map(webApis.map(e => [e.webRoute, e]));
for (const entry of apiMap.entries) {
  const actual = apiByRoute.get(entry.webRoute);
  assert(actual !== undefined, `mapped API route exists in Web repo: ${entry.webRoute}`);
  if (actual) {
    assert(actual.webFile === entry.webFile, `mapped API file matches current Web repo for ${entry.webRoute}`);
    assert(sameList(actual.methods, entry.methods), `mapped API methods match current Web repo for ${entry.webRoute}`);
  }
  assert(entry.harmonyNativeSurface.length > 0 && !entry.harmonyNativeSurface.includes('UNCLASSIFIED'), `API ${entry.webRoute} has a native/classified Harmony strategy`);
  assert(entry.parityStatus.length > 0 && !entry.parityStatus.includes('UNCLASSIFIED'), `API ${entry.webRoute} has a parity status`);
  assert(entry.runtimeEvidence === 'pending_deveco_sdk_hdc_emulator', `API ${entry.webRoute} marks runtime evidence pending`);
}

// Route registry coverage: every route ID/pagePath used by NavShell + role lanes
// must resolve to a main_pages registration and an @Entry/@Component source file.
const registryFiles = [
  'entry/src/main/ets/navigation/NavShell.ets',
  'entry/src/main/ets/features/StudentLaneRouteRegistry.ets',
  'entry/src/main/ets/features/teacher/TeacherRouteRegistry.ets',
  'entry/src/main/ets/features/admin/AdminRoutes.ets',
];
const idToPage = new Map<string, string>();
const allRegistryPagePaths = new Set<string>();
for (const file of registryFiles) {
  const text = read(file);
  for (const match of text.matchAll(/id:\s*'([^']+)'[\s\S]*?pagePath:\s*'([^']+)'/g)) {
    idToPage.set(match[1], match[2]);
    allRegistryPagePaths.add(match[2]);
  }
}
const mainPages = readJson<{ src: string[] }>('entry/src/main/resources/base/profile/main_pages.json');
const mainPageSet = new Set(mainPages.src);
assert(allRegistryPagePaths.size >= 70, `all registries expose >=70 unique page paths, got ${allRegistryPagePaths.size}`);
for (const pagePath of Array.from(allRegistryPagePaths).sort()) {
  assert(mainPageSet.has(pagePath), `main_pages registers registry pagePath ${pagePath}`);
  const source = `entry/src/main/ets/${pagePath}.ets`;
  assert(exists(source), `source exists for registry pagePath ${pagePath}`);
  if (exists(source)) {
    const text = read(source);
    assert(text.includes('@Entry'), `source has @Entry for registry pagePath ${pagePath}`);
    assert(text.includes('@Component'), `source has @Component for registry pagePath ${pagePath}`);
  }
}
for (const entry of pageMap.entries) {
  assert(idToPage.has(entry.harmonyRouteId), `Harmony route id exists for Web route ${entry.webRoute}: ${entry.harmonyRouteId}`);
  assert(idToPage.get(entry.harmonyRouteId) === entry.harmonyPagePath, `Harmony pagePath matches map for Web route ${entry.webRoute}`);
}

const report = {
  artifact_type: 'web_harmony_parity_coverage_report',
  evidence_level: 'shape_validated_host_static',
  claim_ceiling: 'inventory_route_api_classification_only_until_emulator_runtime',
  web_root: webRoot,
  counts: {
    web_pages: webPages.length,
    mapped_pages: pageMap.entries.length,
    web_api_route_handlers: webApis.length,
    mapped_api_route_handlers: apiMap.entries.length,
    registry_page_paths: allRegistryPagePaths.size,
  },
  runtime_evidence: {
    hap_build: false,
    hdc_install: false,
    emulator_launch: false,
    hot_start: false,
    app_runtime_backend_call: false,
  },
  failures,
};
fs.mkdirSync(path.join(workspace, 'reports'), { recursive: true });
fs.writeFileSync(path.join(workspace, 'reports/web-parity-coverage.json'), JSON.stringify(report, null, 2) + '\n');
fs.writeFileSync(path.join(workspace, 'reports/web-parity-coverage.md'), `# Web→Harmony Parity Coverage Guard\n\n- Evidence level: shape_validated_host_static\n- Web pages mapped: ${pageMap.entries.length}/${webPages.length}\n- Next API handlers classified: ${apiMap.entries.length}/${webApis.length}\n- Registry page paths checked: ${allRegistryPagePaths.size}\n- Runtime proof: pending DevEco SDK / hdc / emulator\n- Result: ${failed === 0 ? 'PASS' : 'FAIL'}\n`);

console.log('\n=== Results ===');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
console.log('  Wrote: reports/web-parity-coverage.json');
console.log('  Wrote: reports/web-parity-coverage.md');
if (failed > 0) {
  console.log('\nFailures:');
  for (const f of failures) console.log(`  - ${f}`);
  process.exit(1);
}
console.log('\n  Web→Harmony parity coverage guard PASSED.');
