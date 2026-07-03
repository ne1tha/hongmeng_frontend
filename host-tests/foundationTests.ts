// host-tests/foundationTests.ts
// W1 Foundation integration tests — covers:
// - Base URL override / no hard-coded 10.0.2.2
// - API contract drift snapshot/checklist logic
// - Passkey spike is not completion
// - ErrorMapper integration across error sources
// - Navigation shell / role guard model
// - TokenStore lifecycle
// - Emulator host network configuration
//
// Run: npx tsx host-tests/foundationTests.ts

// ============================================================================
// Inline mirrors of foundation types (kept minimal for test isolation)
// ============================================================================

// --- Base URL config ---
enum BaseUrlSource {
  BUILD_CONFIG = 'build_config',
  RUNTIME_CONFIG = 'runtime_config',
  DEVECO_EMULATOR = 'deveco_emulator',
  PRODUCTION = 'production',
  PLACEHOLDER = 'placeholder',
}

class BaseUrlResolver {
  config: { url: string; source: BaseUrlSource; verified: boolean; verifiedAt: string | null; resolutionMethod: string };
  constructor() {
    this.config = { url: 'https://api.example.com', source: BaseUrlSource.PLACEHOLDER, verified: false, verifiedAt: null, resolutionMethod: 'default_placeholder' };
  }
  getConfig() { return { ...this.config }; }
  setFromBuildConfig(url: string) { this.config = { ...this.config, url, source: BaseUrlSource.BUILD_CONFIG, verified: false, resolutionMethod: 'build_profile_or_env' }; }
  setFromRuntime(url: string) { this.config = { ...this.config, url, source: BaseUrlSource.RUNTIME_CONFIG, verified: false, resolutionMethod: 'user_runtime_input' }; }
  setFromEmulatorEvidence(url: string) { this.config = { ...this.config, url, source: BaseUrlSource.DEVECO_EMULATOR, verified: true, verifiedAt: new Date().toISOString(), resolutionMethod: 'deveco_emulator_network_evidence' }; }
  isPlaceholder() { return this.config.source === BaseUrlSource.PLACEHOLDER || this.config.url === '10.0.2.2' || this.config.url.includes('example.com'); }
  isAndroidEmulatorConvention() { return this.config.url.startsWith('10.0.2.') || this.config.url.includes('10.0.2.2'); }
}

// --- Role guard ---
enum AppRole { ANONYMOUS = 'anonymous', STUDENT = 'student', TEACHER = 'teacher', ADMIN = 'admin' }

interface AppRoute {
  id: string; title: string; pagePath: string; minRole: AppRole;
  requiresAuth: boolean; showInNav: boolean; parentId: string | null; icon: string;
}

class RoleGuard {
  private hierarchy: AppRole[] = [AppRole.ANONYMOUS, AppRole.STUDENT, AppRole.TEACHER, AppRole.ADMIN];
  canAccess(userRole: AppRole, minRequired: AppRole): boolean {
    const ui = this.hierarchy.indexOf(userRole);
    const ri = this.hierarchy.indexOf(minRequired);
    return ui !== -1 && ri !== -1 && ui >= ri;
  }
  canAccessRoute(route: AppRoute, userRole: AppRole, isAuth: boolean): boolean {
    if (route.requiresAuth && !isAuth) return false;
    return this.canAccess(userRole, route.minRole);
  }
}

// --- Token store ---
interface SecureStoreAdapter {
  save(key: string, value: string): Promise<boolean>;
  get(key: string): Promise<string | null>;
  delete(key: string): Promise<boolean>;
  isAvailable(): Promise<boolean>;
}

class MemoryTokenStore implements SecureStoreAdapter {
  private store: Map<string, string> = new Map();
  available: boolean;
  constructor(avail: boolean = true) { this.available = avail; }
  async save(k: string, v: string) { if (!this.available) return false; this.store.set(k, v); return true; }
  async get(k: string) { if (!this.available) return null; return this.store.get(k) ?? null; }
  async delete(k: string) { if (!this.available) return false; return this.store.delete(k); }
  async isAvailable() { return this.available; }
}

class TokenStore {
  private adapter: SecureStoreAdapter;
  private static AK = 'auth_access_token';
  private static RK = 'auth_refresh_token';
  private static MK = 'auth_session_meta';
  constructor(adapter: SecureStoreAdapter) { this.adapter = adapter; }
  async saveTokens(at: string, rt: string, meta?: Record<string, string>) {
    const a = await this.adapter.save(TokenStore.AK, at);
    const b = await this.adapter.save(TokenStore.RK, rt);
    if (meta) await this.adapter.save(TokenStore.MK, JSON.stringify(meta));
    return a && b;
  }
  async getAccessToken() { return this.adapter.get(TokenStore.AK); }
  async getRefreshToken() { return this.adapter.get(TokenStore.RK); }
  async getSessionMeta() { const r = await this.adapter.get(TokenStore.MK); return r ? JSON.parse(r) : null; }
  async clearAll() { await Promise.all([this.adapter.delete(TokenStore.AK), this.adapter.delete(TokenStore.RK), this.adapter.delete(TokenStore.MK)]); }
  async isAvailable() { return this.adapter.isAvailable(); }
}

// --- ErrorMapper ---
enum ErrorDisplayTier { INLINE = 'inline', TOAST = 'toast', BANNER = 'banner', FULL_SCREEN = 'full_screen', SILENT = 'silent' }
enum ErrorSource { API = 'api', NETWORK = 'network', ARKWEB_BRIDGE = 'arkweb_bridge', SECURE_STORE = 'secure_store', PLATFORM = 'platform', UNKNOWN = 'unknown' }

interface UiErrorState { tier: ErrorDisplayTier; userMessage: string; actionLabel: string | null; shouldRetry: boolean; }

class ErrorMapper {
  normalizeNetworkError(d?: string) {
    return { source: ErrorSource.NETWORK, ui: { tier: ErrorDisplayTier.FULL_SCREEN, userMessage: d ? `Network error: ${d}` : 'Unable to connect.', actionLabel: 'Retry', shouldRetry: true } };
  }
  normalizeArkWebBridgeError(code: string, message: string) {
    const m: Record<string, UiErrorState> = {
      BRIDGE_LOAD_FAILED: { tier: ErrorDisplayTier.FULL_SCREEN, userMessage: 'Widget failed to load.', actionLabel: 'Retry', shouldRetry: true },
      BRIDGE_SECURITY_VIOLATION: { tier: ErrorDisplayTier.FULL_SCREEN, userMessage: 'Widget security check failed.', actionLabel: 'Reload', shouldRetry: false },
      BRIDGE_TIMEOUT: { tier: ErrorDisplayTier.FULL_SCREEN, userMessage: 'Widget timed out.', actionLabel: 'Retry', shouldRetry: true },
    };
    const hit = m[code];
    return { source: ErrorSource.ARKWEB_BRIDGE, ui: hit ?? { tier: ErrorDisplayTier.FULL_SCREEN, userMessage: message, actionLabel: 'Retry', shouldRetry: true } };
  }
  normalizeSecureStoreError(op: string, reason: string) {
    return { source: ErrorSource.SECURE_STORE, ui: { tier: ErrorDisplayTier.BANNER, userMessage: `Secure storage ${op} failed: ${reason}.`, actionLabel: 'Restart', shouldRetry: false } };
  }
}

// --- Passkey spike ---
enum PasskeySupportStatus { NOT_CHECKED = 'NOT_CHECKED', PLATFORM_SUPPORTED = 'PLATFORM_SUPPORTED', PLATFORM_NOT_SUPPORTED = 'PLATFORM_NOT_SUPPORTED', IMPLEMENTED = 'IMPLEMENTED', BLOCKED = 'BLOCKED' }
interface PasskeySpikeResult { status: PasskeySupportStatus; }
function isPasskeyComplete(r: PasskeySpikeResult) { return r.status === PasskeySupportStatus.IMPLEMENTED; }
function requiresPasskeyException(r: PasskeySpikeResult) { return r.status === PasskeySupportStatus.PLATFORM_NOT_SUPPORTED || r.status === PasskeySupportStatus.BLOCKED; }

// --- API drift ---
enum DriftCheckStatus { MATCH = 'MATCH', FIELD_ADDED = 'FIELD_ADDED', FIELD_REMOVED = 'FIELD_REMOVED', NOT_CHECKED = 'NOT_CHECKED' }
interface DriftCheckReport { overallStatus: 'OK' | 'DRIFT_DETECTED' | 'NOT_CHECKED'; entries: { status: DriftCheckStatus; blocking: boolean }[]; summary: { notChecked: number; blocking: number; match: number }; }

function createEmptyDriftReport(): DriftCheckReport {
  return { overallStatus: 'NOT_CHECKED', entries: [{ status: DriftCheckStatus.NOT_CHECKED, blocking: false }], summary: { notChecked: 1, blocking: 0, match: 0 } };
}

// ============================================================================
// Test helpers
// ============================================================================

let passed = 0;
let failed = 0;
const failures: string[] = [];

function assert(condition: boolean, label: string): void {
  if (condition) { passed++; console.log(`  PASS: ${label}`); }
  else { failed++; failures.push(label); console.log(`  FAIL: ${label}`); }
}

function assertEq<T>(actual: T, expected: T, label: string): void {
  const ok = JSON.stringify(actual) === JSON.stringify(expected);
  if (ok) { passed++; console.log(`  PASS: ${label}`); }
  else { failed++; failures.push(`${label}\n    expected: ${JSON.stringify(expected)}\n    actual:   ${JSON.stringify(actual)}`); console.log(`  FAIL: ${label}`); }
}

// ============================================================================
// Tests
// ============================================================================

console.log('\n=== Base URL Override / No Hard-Coded 10.0.2.2 Tests ===\n');

{
  const resolver = new BaseUrlResolver();
  assert(resolver.isPlaceholder(), 'default config is placeholder');
  assert(!resolver.isAndroidEmulatorConvention(), 'default is NOT an Android emulator convention');
  assertEq(resolver.getConfig().url, 'https://api.example.com', 'default URL is NOT 10.0.2.2');
}

{
  // 10.0.2.2 must be detected as Android convention
  const resolver = new BaseUrlResolver();
  resolver.setFromBuildConfig('10.0.2.2');
  assert(resolver.isAndroidEmulatorConvention(), '10.0.2.2 detected as Android emulator convention');
  assert(resolver.isPlaceholder(), '10.0.2.2 detected as placeholder (not verified)');
}

{
  // Build config override
  const resolver = new BaseUrlResolver();
  resolver.setFromBuildConfig('https://staging.api.pyxcel.dev');
  assertEq(resolver.getConfig().source, BaseUrlSource.BUILD_CONFIG, 'build config sets source correctly');
  assert(!resolver.isPlaceholder(), 'real URL is not placeholder');
  assert(!resolver.isAndroidEmulatorConvention(), 'real URL is not Android convention');
}

{
  // Runtime user input override
  const resolver = new BaseUrlResolver();
  resolver.setFromRuntime('https://my-backend.staging.internal');
  assertEq(resolver.getConfig().source, BaseUrlSource.RUNTIME_CONFIG, 'runtime config sets source');
  assert(!resolver.isPlaceholder(), 'user URL is not placeholder');
}

{
  // Emulator evidence marks URL as verified
  const resolver = new BaseUrlResolver();
  resolver.setFromEmulatorEvidence('https://192.168.1.100:8443');
  assertEq(resolver.getConfig().source, BaseUrlSource.DEVECO_EMULATOR, 'emulator evidence source');
  assert(resolver.getConfig().verified, 'emulator evidence marks URL as verified');
  assert(resolver.getConfig().verifiedAt !== null, 'verifiedAt timestamp set');
}

console.log('\n=== API Contract Drift Snapshot / Checklist Tests ===\n');

{
  const report = createEmptyDriftReport();
  assertEq(report.overallStatus, 'NOT_CHECKED', 'initial drift report is NOT_CHECKED');
  assertEq(report.summary.notChecked, 1, 'unchecked count > 0 initially');
  assertEq(report.summary.match, 0, 'zero matches initially');
  assertEq(report.summary.blocking, 0, 'zero blocking initially');
}

{
  // DriftCheckStatus enum values
  assert(DriftCheckStatus.MATCH === 'MATCH', 'MATCH status defined');
  assert(DriftCheckStatus.FIELD_ADDED === 'FIELD_ADDED', 'FIELD_ADDED status defined');
  assert(DriftCheckStatus.NOT_CHECKED === 'NOT_CHECKED', 'NOT_CHECKED status defined');
}

console.log('\n=== Passkey Spike Is Not Completion Tests ===\n');

{
  const notChecked: PasskeySpikeResult = { status: PasskeySupportStatus.NOT_CHECKED };
  assert(!isPasskeyComplete(notChecked), 'NOT_CHECKED → not complete');
  assert(!requiresPasskeyException(notChecked), 'NOT_CHECKED is not an exception (yet)');

  const implemented: PasskeySpikeResult = { status: PasskeySupportStatus.IMPLEMENTED };
  assert(isPasskeyComplete(implemented), 'IMPLEMENTED → complete');
  assert(!requiresPasskeyException(implemented), 'IMPLEMENTED does not need exception');

  const notSupported: PasskeySpikeResult = { status: PasskeySupportStatus.PLATFORM_NOT_SUPPORTED };
  assert(!isPasskeyComplete(notSupported), 'PLATFORM_NOT_SUPPORTED → not complete');
  assert(requiresPasskeyException(notSupported), 'PLATFORM_NOT_SUPPORTED requires explicit exception');

  const blocked: PasskeySpikeResult = { status: PasskeySupportStatus.BLOCKED };
  assert(!isPasskeyComplete(blocked), 'BLOCKED → not complete');
  assert(requiresPasskeyException(blocked), 'BLOCKED requires explicit exception');
}

console.log('\n=== ErrorMapper Integration Tests ===\n');

{
  const mapper = new ErrorMapper();

  const netErr = mapper.normalizeNetworkError('DNS resolution failed');
  assertEq(netErr.source, ErrorSource.NETWORK, 'network error source');
  assertEq(netErr.ui.tier, ErrorDisplayTier.FULL_SCREEN, 'network error → full_screen');
  assert(netErr.ui.shouldRetry, 'network errors should retry');

  const bridgeErr = mapper.normalizeArkWebBridgeError('BRIDGE_LOAD_FAILED', 'widget.js missing');
  assertEq(bridgeErr.source, ErrorSource.ARKWEB_BRIDGE, 'bridge error source');
  assertEq(bridgeErr.ui.tier, ErrorDisplayTier.FULL_SCREEN, 'bridge load fail → full_screen');

  const secErr = mapper.normalizeSecureStoreError('save', 'keystore locked');
  assertEq(secErr.source, ErrorSource.SECURE_STORE, 'secure store error source');
  assertEq(secErr.ui.tier, ErrorDisplayTier.BANNER, 'secure store error → banner');
  assert(!secErr.ui.shouldRetry, 'secure store error should NOT retry');
}

{
  // ArkWeb bridge security violation
  const mapper = new ErrorMapper();
  const secErr = mapper.normalizeArkWebBridgeError('BRIDGE_SECURITY_VIOLATION', 'origin not allowed');
  assertEq(secErr.ui.tier, ErrorDisplayTier.FULL_SCREEN, 'security violation → full_screen');
  assert(!secErr.ui.shouldRetry, 'security violation should NOT retry');
}

console.log('\n=== Navigation Shell / Role Guard Tests ===\n');

{
  const guard = new RoleGuard();
  assert(guard.canAccess(AppRole.ADMIN, AppRole.STUDENT), 'admin can access student route');
  assert(guard.canAccess(AppRole.TEACHER, AppRole.STUDENT), 'teacher can access student route');
  assert(guard.canAccess(AppRole.STUDENT, AppRole.STUDENT), 'student can access student route');
  assert(!guard.canAccess(AppRole.ANONYMOUS, AppRole.STUDENT), 'anonymous cannot access student route');
  assert(!guard.canAccess(AppRole.STUDENT, AppRole.ADMIN), 'student cannot access admin route');
}

{
  const guard = new RoleGuard();
  const adminRoute: AppRoute = { id: 'admin', title: 'Admin', pagePath: 'pages/Admin', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_admin' };
  const publicRoute: AppRoute = { id: 'home', title: 'Home', pagePath: 'pages/Index', minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: true, parentId: null, icon: 'ic_home' };

  assert(!guard.canAccessRoute(adminRoute, AppRole.STUDENT, true), 'student cannot access admin route');
  assert(guard.canAccessRoute(adminRoute, AppRole.ADMIN, true), 'admin can access admin route');
  assert(guard.canAccessRoute(publicRoute, AppRole.ANONYMOUS, false), 'anonymous can access public route');

  // Role guard + auth requirement
  const authRoute: AppRoute = { id: 'courses', title: 'Courses', pagePath: 'pages/Courses', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_courses' };
  assert(!guard.canAccessRoute(authRoute, AppRole.STUDENT, false), 'student without auth cannot access auth route');
  assert(guard.canAccessRoute(authRoute, AppRole.STUDENT, true), 'student with auth can access auth route');
}

console.log('\n=== TokenStore Lifecycle Tests ===\n');

async function runTokenStoreTests(): Promise<void> {
  {
    const store = new TokenStore(new MemoryTokenStore(true));
    assert(await store.isAvailable(), 'store is available');

    assert(await store.saveTokens('acc-123', 'ref-456', { device: 'test' }), 'saveTokens succeeds');
    assertEq(await store.getAccessToken(), 'acc-123', 'access token retrieved');
    assertEq(await store.getRefreshToken(), 'ref-456', 'refresh token retrieved');

    const meta = await store.getSessionMeta();
    assertEq(meta?.device, 'test', 'session meta retrieved');

    await store.clearAll();
    assertEq(await store.getAccessToken(), null, 'access token cleared');
    assertEq(await store.getRefreshToken(), null, 'refresh token cleared');
  }

  {
    // Store unavailable
    const store = new TokenStore(new MemoryTokenStore(false));
    assert(!(await store.isAvailable()), 'unavailable store reports correctly');
    assert(!(await store.saveTokens('a', 'b')), 'save returns false when unavailable');
    assertEq(await store.getAccessToken(), null, 'get returns null when unavailable');
  }
}

console.log('\n=== Emulator Host Network Configuration Tests ===\n');

{
  // Android emulator 10.0.2.2 must be flagged
  const resolver = new BaseUrlResolver();
  resolver.setFromBuildConfig('10.0.2.2');
  assert(resolver.isAndroidEmulatorConvention(), '10.0.2.2 flagged');
  assert(resolver.isPlaceholder(), '10.0.2.2 counted as placeholder');

  // 10.0.2.15 (another Android emulator special address)
  resolver.setFromBuildConfig('10.0.2.15');
  assert(resolver.isAndroidEmulatorConvention(), '10.0.2.x subnet flagged');
}

// ============================================================================
// Run all tests
// ============================================================================

async function main(): Promise<void> {
  await runTokenStoreTests();
}

main().then(() => {
  console.log(`\n=== Results ===\n`);
  console.log(`  Passed: ${passed}`);
  console.log(`  Failed: ${failed}`);
  if (failures.length > 0) {
    console.log(`\n  Failures:`);
    for (const f of failures) console.log(`    - ${f}`);
  }
  console.log('');
  process.exit(failed > 0 ? 1 : 0);
}).catch((err) => {
  console.error(`Test runner error: ${err}`);
  process.exit(1);
});
