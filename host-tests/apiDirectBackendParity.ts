// host-tests/apiDirectBackendParity.ts — W5 API direct-backend parity guard.
// Evidence ceiling: method_level_mapping_static. It proves every current Next API
// route handler has an explicit mobile strategy and prevents server-only BFF
// surfaces (OBS signing, ISR, in-process SSE) from being mislabeled direct.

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
function readJson<T>(rel: string): T { return JSON.parse(read(rel)) as T; }

interface ApiEntry {
  webRoute: string;
  webFile: string;
  methods: string[];
  backendService: string;
  nativeCoverageStatus: string;
  backendPathPattern: string;
  nativeBuilder: string;
  methodStrategy: {
    method: string;
    nativeCall: string;
    target: string;
    nativeCoverageStatus?: string;
    serverCredentialMarkers?: string[];
    blockerId?: string;
    reason?: string;
  }[];
  serverCredentialMarkers: string[];
  blockerId: string;
  runtimeEvidence: string;
}
interface ApiMap { counts: { webApiRouteHandlers: number; byStatus: Record<string, number> }; entries: ApiEntry[]; claim_ceiling: string; }

const allowedStatuses = new Set([
  'DIRECT_BACKEND_BUILDER',
  'MOBILE_BACKEND_ADAPTER_READY',
  'NATIVE_SESSION_LOCAL',
  'MOBILE_LOCAL_ADAPTER',
  'MOBILE_SERVER_ADAPTER_REQUIRED',
  'WEB_ONLY_NO_MOBILE_EQUIVALENT',
  'RUNTIME_BACKEND_ENDPOINT_PENDING',
]);
const blockerStatuses = new Set(['MOBILE_SERVER_ADAPTER_REQUIRED', 'RUNTIME_BACKEND_ENDPOINT_PENDING']);
const serverCredentialMarkerNames = new Set(['OBS_ACCESS_KEY_ID', 'OBS_SECRET_ACCESS_KEY', 'REVALIDATE_SECRET', 'createHmac']);

console.log('\n=== API Direct Backend Parity Guard ===\n');
const apiMap = readJson<ApiMap>('docs/parity/web-api-direct-backend-map.json');
const baseMap = readJson<{ entries: { webRoute: string; methods: string[]; webFile: string }[] }>('docs/parity/web-api-parity-map.json');

assert(apiMap.counts.webApiRouteHandlers === 58, `direct backend API map tracks 58 handlers, got ${apiMap.counts.webApiRouteHandlers}`);
assert(apiMap.entries.length === apiMap.counts.webApiRouteHandlers, 'direct backend API map count equals entries length');
assert(apiMap.claim_ceiling.includes('static'), 'claim ceiling is static, not runtime');

const currentRoutes = baseMap.entries.map(e => e.webRoute).sort();
const directRoutes = apiMap.entries.map(e => e.webRoute).sort();
assert(JSON.stringify(currentRoutes) === JSON.stringify(directRoutes), 'direct backend API map exactly covers base 58 API routes');

let direct = 0;
let serverAdapter = 0;
let runtimePending = 0;
let localOrWebOnly = 0;
let backendAdapterReady = 0;
let directMethods = 0;
let serverAdapterMethods = 0;
let runtimePendingMethods = 0;
let backendAdapterReadyMethods = 0;
for (const entry of apiMap.entries) {
  assert(allowedStatuses.has(entry.nativeCoverageStatus), `${entry.webRoute} has allowed native coverage status`);
  assert(entry.backendService.length > 0, `${entry.webRoute} has backend/native service classification`);
  assert(entry.backendPathPattern.length > 0 && !entry.backendPathPattern.includes('UNCLASSIFIED'), `${entry.webRoute} has backend path/native action pattern`);
  assert(entry.methodStrategy.length === entry.methods.length, `${entry.webRoute} has one method strategy per Web method`);
  for (const method of entry.methods) {
    assert(entry.methodStrategy.some(s => s.method === method), `${entry.webRoute} method ${method} has native strategy`);
  }

  const routeForbiddenMarkers = entry.serverCredentialMarkers.filter(m => serverCredentialMarkerNames.has(m));
  if (entry.nativeCoverageStatus === 'DIRECT_BACKEND_BUILDER') {
    direct++;
    assert(entry.nativeBuilder === 'ApiClient.buildDirectBackendRequest', `${entry.webRoute} uses generic direct backend builder`);
    assert(entry.backendPathPattern.startsWith('/'), `${entry.webRoute} direct backend path starts with /`);
    assert(routeForbiddenMarkers.length === 0, `${entry.webRoute} direct mapping does not hide server credential markers`);
  } else if (entry.nativeCoverageStatus === 'MOBILE_SERVER_ADAPTER_REQUIRED') {
    serverAdapter++;
    assert(entry.blockerId.startsWith('STOP-'), `${entry.webRoute} server adapter requirement has blocker id`);
    assert(entry.serverCredentialMarkers.length > 0, `${entry.webRoute} adapter requirement is backed by server marker evidence`);
  } else if (entry.nativeCoverageStatus === 'RUNTIME_BACKEND_ENDPOINT_PENDING') {
    runtimePending++;
    assert(entry.blockerId.startsWith('STOP-'), `${entry.webRoute} runtime-pending endpoint has blocker id`);
  } else if (entry.nativeCoverageStatus === 'MOBILE_BACKEND_ADAPTER_READY') {
    backendAdapterReady++;
    assert(entry.blockerId === '', `${entry.webRoute} backend adapter ready has no active blocker id`);
    assert(entry.backendPathPattern.includes('/api/v1/'), `${entry.webRoute} backend adapter ready names concrete backend path`);
    assert(entry.runtimeEvidence.includes('backend_unit_test') || entry.runtimeEvidence.includes('existing_resource_upload'), `${entry.webRoute} backend adapter ready has backend test/evidence ref`);
  } else {
    localOrWebOnly++;
  }

  for (const strategy of entry.methodStrategy) {
    const methodStatus = strategy.nativeCoverageStatus ?? entry.nativeCoverageStatus;
    assert(allowedStatuses.has(methodStatus), `${entry.webRoute} ${strategy.method} has allowed method-level status`);
    const methodMarkers = strategy.serverCredentialMarkers ?? (entry.methodStrategy.length === 1 ? entry.serverCredentialMarkers : []);
    const methodForbiddenMarkers = methodMarkers.filter(m => serverCredentialMarkerNames.has(m));
    if (methodStatus === 'DIRECT_BACKEND_BUILDER') {
      directMethods++;
      assert(strategy.nativeCall === 'buildDirectBackendRequest', `${entry.webRoute} ${strategy.method} uses direct backend builder`);
      assert(strategy.target.startsWith('/'), `${entry.webRoute} ${strategy.method} direct target starts with /`);
      assert(methodForbiddenMarkers.length === 0, `${entry.webRoute} ${strategy.method} direct method does not carry server credential markers`);
    } else if (methodStatus === 'MOBILE_SERVER_ADAPTER_REQUIRED') {
      serverAdapterMethods++;
      assert((strategy.blockerId ?? entry.blockerId).startsWith('STOP-'), `${entry.webRoute} ${strategy.method} adapter method has blocker id`);
      assert(methodForbiddenMarkers.length > 0 || entry.serverCredentialMarkers.length > 0, `${entry.webRoute} ${strategy.method} adapter method has server marker evidence`);
    } else if (methodStatus === 'RUNTIME_BACKEND_ENDPOINT_PENDING') {
      runtimePendingMethods++;
      assert((strategy.blockerId ?? entry.blockerId).startsWith('STOP-'), `${entry.webRoute} ${strategy.method} runtime-pending method has blocker id`);
    } else if (methodStatus === 'MOBILE_BACKEND_ADAPTER_READY') {
      backendAdapterReadyMethods++;
      assert(strategy.nativeCall === 'buildDirectBackendRequest' || strategy.nativeCall.includes('backend'), `${entry.webRoute} ${strategy.method} uses backend adapter/direct builder`);
      assert(strategy.target.startsWith('/api/v1/'), `${entry.webRoute} ${strategy.method} backend adapter target starts with /api/v1/`);
      assert((strategy.blockerId ?? entry.blockerId) === '', `${entry.webRoute} ${strategy.method} backend adapter method has no active blocker id`);
    }
  }
}
assert(apiMap.counts.byStatus.DIRECT_BACKEND_BUILDER === direct, `route direct count matches summary (${direct})`);
assert((apiMap.counts.byStatus.MOBILE_SERVER_ADAPTER_REQUIRED ?? 0) === serverAdapter, `route server-adapter count matches summary (${serverAdapter})`);
assert((apiMap.counts.byStatus.RUNTIME_BACKEND_ENDPOINT_PENDING ?? 0) === runtimePending, `route runtime-pending count matches summary (${runtimePending})`);
assert(apiMap.counts.byStatus.MOBILE_BACKEND_ADAPTER_READY === backendAdapterReady, `route backend-adapter-ready count matches summary (${backendAdapterReady})`);
assert(direct === 49, `exactly 49 route handlers map wholly to direct backend builder after mixed upload split, got ${direct}`);
assert(backendAdapterReady === 5, `exactly 5 route handlers have backend mobile adapters ready, got ${backendAdapterReady}`);
assert(serverAdapter === 0, `no route handlers still require unresolved mobile server adapter after W5 backend adapter task, got ${serverAdapter}`);
assert(runtimePending === 0, `no handlers remain runtime endpoint pending after W5 backend realtime adapters, got ${runtimePending}`);
assert(localOrWebOnly === 4, `exactly 4 handlers are native-local/mobile-local/web-only, got ${localOrWebOnly}`);
assert(directMethods >= 50, `at least 50 individual methods remain direct-backend capable, got ${directMethods}`);
assert(backendAdapterReadyMethods === 7, `exactly 7 individual methods have backend mobile adapters ready, got ${backendAdapterReadyMethods}`);
assert(serverAdapterMethods === 0, `no individual methods require unresolved mobile server adapter, got ${serverAdapterMethods}`);
assert(runtimePendingMethods === 0, `no individual methods remain runtime endpoint pending, got ${runtimePendingMethods}`);
const communityResources = apiMap.entries.find(e => e.webRoute === '/api/community/resources');
assert(communityResources?.nativeCoverageStatus === 'MOBILE_BACKEND_ADAPTER_READY', '/api/community/resources is backend-adapter-ready because POST uses lms-core multipart upload instead of phone-side signing');
assert(communityResources?.methodStrategy.some(s => s.method === 'GET' && s.nativeCoverageStatus === 'DIRECT_BACKEND_BUILDER'), '/api/community/resources GET remains direct-backend mapped');
assert(communityResources?.methodStrategy.some(s => s.method === 'POST' && s.nativeCoverageStatus === 'MOBILE_BACKEND_ADAPTER_READY'), '/api/community/resources POST is backend-adapter-ready, not unsafe phone-side OBS upload');

const apiClient = read('entry/src/main/ets/common/ApiClient.ets');
assert(apiClient.includes('export interface DirectBackendRequest'), 'ApiClient defines DirectBackendRequest');
assert(apiClient.includes('buildDirectBackendRequest'), 'ApiClient implements buildDirectBackendRequest');
assert(apiClient.includes('server-only credentials'), 'ApiClient documents server-only credential boundary');

const report = {
  artifact_type: 'api_direct_backend_parity_report',
  evidence_level: 'method_level_mapping_static',
  claim_ceiling: 'not_runtime_backend_call_or_full_parity',
  counts: apiMap.counts,
  blockers: apiMap.entries
    .filter(e => blockerStatuses.has(e.nativeCoverageStatus))
    .map(e => ({
      webRoute: e.webRoute,
      status: e.nativeCoverageStatus,
      blockerId: e.blockerId,
      reason: e.backendPathPattern,
      methods: e.methodStrategy
        .filter(s => blockerStatuses.has(s.nativeCoverageStatus ?? e.nativeCoverageStatus))
        .map(s => ({ method: s.method, status: s.nativeCoverageStatus ?? e.nativeCoverageStatus, blockerId: s.blockerId ?? e.blockerId, reason: s.reason ?? e.backendPathPattern })),
    })),
  runtime_evidence: {
    app_runtime_backend_call: false,
    emulator_launch: false,
    backend_adapter_unit_tests: true,
  },
};
fs.mkdirSync(path.join(process.cwd(), 'reports'), { recursive: true });
fs.writeFileSync('reports/api-direct-backend-parity.json', JSON.stringify(report, null, 2) + '\n');
fs.writeFileSync('reports/api-direct-backend-parity.md', `# API Direct Backend Parity Guard\n\n- Evidence level: method_level_mapping_static\n- Handlers covered: ${apiMap.entries.length}\n- Direct backend builder: ${direct}\n- Mobile backend adapter ready: ${backendAdapterReady}\n- Mobile server adapter required: ${serverAdapter}\n- Runtime backend endpoint pending: ${runtimePending}\n- Native local / mobile local / web-only: ${localOrWebOnly}\n- Result: ${failed === 0 ? 'PASS' : 'FAIL'}\n- Runtime proof: pending DevEco SDK / hdc / emulator\n`);

console.log('\n=== Results ===');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
console.log('  Wrote: reports/api-direct-backend-parity.json');
console.log('  Wrote: reports/api-direct-backend-parity.md');
if (failed > 0) {
  console.log('\nFailures:');
  for (const f of failures) console.log(`  - ${f}`);
  process.exit(1);
}
console.log('\n  API direct backend parity guard PASSED.');
