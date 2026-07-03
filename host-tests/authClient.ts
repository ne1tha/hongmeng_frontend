// host-tests/authClient.ts
// TypeScript mirror of entry/src/main/ets/common/AuthClient.ets
// Validates token session model, 2FA state machine, /me cold-start failure path,
// network transition behavior, and single-flight refresh design without HarmonyOS runtime.
//
// Run: npx tsx host-tests/authClient.ts

// ============================================================================
// Type mirrors — keep in sync with AuthClient.ets
// ============================================================================

// Inline ApiClient mock types (mirrors common/ApiClient.ets relevant interfaces)
interface LoginResponse {
  access_token: string;
  refresh_token: string;
  student: StudentDTO;
}

interface RefreshResponse {
  access_token: string;
  refresh_token: string;
}

interface StudentDTO {
  id: string;
  email: string;
  role: string;
  trust_level: number;
  reputation_score: number;
  profile_json: Record<string, unknown>;
  created_at: string;
}

interface TokenSession {
  accessToken: string;
  refreshToken: string;
  student: StudentDTO;
  expiresAt: number;
  obtainedAt: number;
}

enum SessionStatus {
  ANONYMOUS = 'ANONYMOUS',
  REFRESHING = 'REFRESHING',
  AUTHENTICATED = 'AUTHENTICATED',
  EXPIRED = 'EXPIRED',
  CLEARED = 'CLEARED',
}

enum TwoFactorState {
  ANONYMOUS = 'ANONYMOUS',
  SUBMITTING_CREDENTIALS = 'SUBMITTING_CREDENTIALS',
  AWAITING_2FA = 'AWAITING_2FA',
  AUTHENTICATED = 'AUTHENTICATED',
}

interface TwoFactorContext {
  state: TwoFactorState;
  challengeId: string | null;
  method: string | null;
  attemptsRemaining: number;
  enteredEmail: string | null;
  enteredPassword: string | null;
}

enum MeHydrationStatus {
  PENDING = 'PENDING',
  HYDRATED = 'HYDRATED',
  STALE_SHOWN = 'STALE_SHOWN',
  RETRYING = 'RETRYING',
  FAILED_NO_CACHE = 'FAILED_NO_CACHE',
  AUTH_REJECTED = 'AUTH_REJECTED',
}

enum RefreshState {
  IDLE = 'IDLE',
  IN_FLIGHT = 'IN_FLIGHT',
  SUCCEEDED = 'SUCCEEDED',
  FAILED_AUTH = 'FAILED_AUTH',
  FAILED_NETWORK = 'FAILED_NETWORK',
}

enum NetworkCondition {
  ONLINE = 'ONLINE',
  OFFLINE = 'OFFLINE',
  TRANSITIONING = 'TRANSITIONING',
}

// ============================================================================
// Ready ApiClient for AuthClient tests
// ============================================================================

interface ReadyResponse {
  status: number;
  body: Record<string, unknown> | null;
}

class ReadyApiClient {
  baseUrl: string = '';
  accessToken: string | null = null;
  refreshResponses: ReadyResponse[] = [];
  meResponses: ReadyResponse[] = [];
  refreshCallCount: number = 0;
  meCallCount: number = 0;

  setBaseUrl(url: string): void { this.baseUrl = url; }
  setAccessToken(token: string | null): void { this.accessToken = token; }

  buildLoginRequest(email: string, password: string) {
    return { url: `${this.baseUrl}/auth/login`, headers: {}, body: { email, password } };
  }
  buildRefreshRequest(refreshToken: string) {
    return { url: `${this.baseUrl}/auth/refresh`, headers: {}, body: { refresh_token: refreshToken } };
  }
  buildRegisterRequest(email: string, password: string, name?: string, role?: string) {
    return { url: `${this.baseUrl}/auth/register`, headers: {}, body: { email, password, name, role } };
  }
  buildGetMeRequest() {
    return { url: `${this.baseUrl}/auth/me`, headers: { Authorization: this.accessToken ? `Bearer ${this.accessToken}` : '' } };
  }

  async sendHttpRequest(_method: string, url: string, _headers: Record<string, string>, _body: Record<string, unknown> | null = null): Promise<ReadyResponse | null> {
    if (url.includes('/auth/refresh')) {
      this.refreshCallCount++;
      return this.refreshResponses.shift() ?? null;
    }
    if (url.includes('/auth/me')) {
      this.meCallCount++;
      return this.meResponses.shift() ?? null;
    }
    return null;
  }

  reset(): void {
    this.refreshCallCount = 0;
    this.meCallCount = 0;
    this.refreshResponses = [];
    this.meResponses = [];
  }
}

// ============================================================================
// AuthClient TypeScript mirror — keep in sync with AuthClient.ets
// ============================================================================

class AuthClient {
  private apiClient: ReadyApiClient;
  private tokenSession: TokenSession | null;
  private sessionStatus: SessionStatus;
  private twoFactor: TwoFactorContext;
  private meHydration: {
    status: MeHydrationStatus;
    profile: StudentDTO | null;
    lastSuccessAt: number | null;
    retryCount: number;
    intendedRoute: string | null;
  };
  private refreshOp: {
    state: RefreshState;
    inFlightPromise: Promise<boolean> | null;
    queuedRequestIds: string[];
    startedAt: number | null;
    attemptCount: number;
  };

  constructor(apiClient: ReadyApiClient) {
    this.apiClient = apiClient;
    this.tokenSession = null;
    this.sessionStatus = SessionStatus.ANONYMOUS;
    this.twoFactor = { state: TwoFactorState.ANONYMOUS, challengeId: null, method: null, attemptsRemaining: 3, enteredEmail: null, enteredPassword: null };
    this.meHydration = { status: MeHydrationStatus.PENDING, profile: null, lastSuccessAt: null, retryCount: 0, intendedRoute: null };
    this.refreshOp = { state: RefreshState.IDLE, inFlightPromise: null, queuedRequestIds: [], startedAt: null, attemptCount: 0 };
  }

  getSessionStatus(): SessionStatus { return this.sessionStatus; }
  getTokenSession(): TokenSession | null { return this.tokenSession; }
  isAuthenticated(): boolean { return this.sessionStatus === SessionStatus.AUTHENTICATED && this.tokenSession !== null; }
  getTwoFactorState(): TwoFactorState { return this.twoFactor.state; }
  getTwoFactorContext(): TwoFactorContext { return { ...this.twoFactor }; }
  getMeHydration() { return { ...this.meHydration }; }
  getRefreshOp() { return { ...this.refreshOp }; }

  // ---- 2FA state machine ----

  beginCredentialSubmission(email: string, password: string): void {
    if (this.twoFactor.state !== TwoFactorState.ANONYMOUS) {
      throw new Error(`Cannot begin credential submission from state ${this.twoFactor.state}`);
    }
    this.twoFactor.state = TwoFactorState.SUBMITTING_CREDENTIALS;
    this.twoFactor.enteredEmail = email;
    this.twoFactor.enteredPassword = password;
    this.twoFactor.attemptsRemaining = 3;
    this.twoFactor.challengeId = null;
  }

  onCredentialsAccepted(challengeId: string | null, method: string | null): void {
    if (this.twoFactor.state !== TwoFactorState.SUBMITTING_CREDENTIALS) {
      throw new Error(`Cannot accept credentials from state ${this.twoFactor.state}`);
    }
    if (challengeId) {
      this.twoFactor.state = TwoFactorState.AWAITING_2FA;
      this.twoFactor.challengeId = challengeId;
      this.twoFactor.method = method;
    } else {
      this.twoFactor.state = TwoFactorState.AUTHENTICATED;
    }
  }

  on2FASuccess(session: TokenSession): void {
    if (this.twoFactor.state !== TwoFactorState.AWAITING_2FA) {
      throw new Error(`Cannot complete 2FA from state ${this.twoFactor.state}`);
    }
    this.twoFactor.state = TwoFactorState.AUTHENTICATED;
    this.setSession(session);
  }

  on2FAFailed(reason: 'server_expiry' | 'failed_attempts' | 'user_cancelled'): void {
    if (this.twoFactor.state !== TwoFactorState.AWAITING_2FA) {
      throw new Error(`Cannot fail 2FA from state ${this.twoFactor.state}`);
    }
    if (reason === 'failed_attempts') {
      this.twoFactor.attemptsRemaining--;
      if (this.twoFactor.attemptsRemaining <= 0) {
        this.resetToAnonymous();
        return;
      }
      return;
    }
    this.resetToAnonymous();
  }

  onAppBackground(): void {
    if (this.twoFactor.state === TwoFactorState.AWAITING_2FA) {
      this.twoFactor.state = TwoFactorState.ANONYMOUS;
      this.twoFactor.challengeId = null;
    }
  }

  onNetworkLost(): void {
    if (this.twoFactor.state === TwoFactorState.AWAITING_2FA) {
      this.twoFactor.challengeId = null;
    }
  }

  private resetToAnonymous(): void {
    this.twoFactor = { state: TwoFactorState.ANONYMOUS, challengeId: null, method: null, attemptsRemaining: 3, enteredEmail: null, enteredPassword: null };
    this.tokenSession = null;
    this.sessionStatus = SessionStatus.ANONYMOUS;
  }

  setSession(session: TokenSession): void {
    this.tokenSession = session;
    this.apiClient.setAccessToken(session.accessToken);
    this.sessionStatus = SessionStatus.AUTHENTICATED;
    this.twoFactor.state = TwoFactorState.AUTHENTICATED;
  }

  clearSession(): void {
    this.tokenSession = null;
    this.apiClient.setAccessToken(null);
    this.sessionStatus = SessionStatus.CLEARED;
    this.twoFactor = { state: TwoFactorState.ANONYMOUS, challengeId: null, method: null, attemptsRemaining: 3, enteredEmail: null, enteredPassword: null };
    this.meHydration = { status: MeHydrationStatus.PENDING, profile: null, lastSuccessAt: null, retryCount: 0, intendedRoute: null };
  }

  // ---- /me hydration ----

  onMeSuccess(profile: StudentDTO): void {
    this.meHydration.status = MeHydrationStatus.HYDRATED;
    this.meHydration.profile = profile;
    this.meHydration.lastSuccessAt = Date.now();
    this.meHydration.retryCount = 0;
  }

  onMeAuthRejected(_statusCode: number): void {
    this.clearSession();
    // clearSession resets meHydration; override after
    this.meHydration.status = MeHydrationStatus.AUTH_REJECTED;
  }

  onMeNetworkErrorWithCache(): void {
    this.meHydration.status = MeHydrationStatus.STALE_SHOWN;
    this.meHydration.retryCount++;
  }

  onMeNetworkErrorNoCache(): void {
    this.meHydration.status = MeHydrationStatus.FAILED_NO_CACHE;
    this.meHydration.retryCount++;
  }

  setIntendedRoute(route: string | null): void {
    this.meHydration.intendedRoute = route;
  }

  // ---- Single-flight refresh ----

  async singleFlightRefresh(requestId: string): Promise<boolean> {
    if (this.refreshOp.state === RefreshState.IN_FLIGHT && this.refreshOp.inFlightPromise) {
      this.refreshOp.queuedRequestIds.push(requestId);
      return this.refreshOp.inFlightPromise;
    }
    if (this.refreshOp.state === RefreshState.FAILED_AUTH) {
      this.clearSession();
      return false;
    }
    this.refreshOp.state = RefreshState.IN_FLIGHT;
    this.refreshOp.startedAt = Date.now();
    this.refreshOp.attemptCount++;
    this.refreshOp.queuedRequestIds = [requestId];
    this.sessionStatus = SessionStatus.REFRESHING;

    const refreshPromise = this.performRefresh();
    this.refreshOp.inFlightPromise = refreshPromise;
    try {
      return await refreshPromise;
    } finally {
      this.refreshOp.inFlightPromise = null;
    }
  }

  private async performRefresh(): Promise<boolean> {
    if (!this.tokenSession || !this.tokenSession.refreshToken) {
      this.refreshOp.state = RefreshState.FAILED_AUTH;
      this.clearSession();
      return false;
    }
    try {
      const resp = await this.apiClient.sendHttpRequest('POST', `${this.apiClient.baseUrl}/auth/refresh`, {}, {});
      if (resp === null) {
        this.refreshOp.state = RefreshState.FAILED_NETWORK;
        this.sessionStatus = SessionStatus.AUTHENTICATED;
        return false;
      }
      if (resp.status === 200 && resp.body && resp.body['access_token']) {
        this.tokenSession = {
          ...this.tokenSession!,
          accessToken: resp.body['access_token'] as string,
          refreshToken: (resp.body['refresh_token'] as string) || this.tokenSession!.refreshToken,
          obtainedAt: Date.now(),
        };
        this.apiClient.setAccessToken(this.tokenSession.accessToken);
        this.sessionStatus = SessionStatus.AUTHENTICATED;
        this.refreshOp.state = RefreshState.SUCCEEDED;
        return true;
      } else {
        this.refreshOp.state = RefreshState.FAILED_AUTH;
        this.clearSession();
        return false;
      }
    } catch (_e) {
      this.refreshOp.state = RefreshState.FAILED_NETWORK;
      this.sessionStatus = SessionStatus.AUTHENTICATED;
      return false;
    }
  }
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

function makeStudent(overrides: Partial<StudentDTO> = {}): StudentDTO {
  return {
    id: 'stu-1', email: 'test@example.com', role: 'student',
    trust_level: 1, reputation_score: 100, profile_json: {}, created_at: '2026-01-01',
    ...overrides,
  };
}

function makeSession(overrides: Partial<TokenSession> = {}): TokenSession {
  return {
    accessToken: 'access-abc', refreshToken: 'refresh-abc',
    student: makeStudent(), expiresAt: Date.now()/1000 + 3600, obtainedAt: Date.now(),
    ...overrides,
  };
}

// ============================================================================
// Test suites
// ============================================================================

console.log('\n=== 2FA State Machine Tests ===\n');

{
  const api = new ReadyApiClient();
  const auth = new AuthClient(api);

  // Init
  assertEq(auth.getTwoFactorState(), TwoFactorState.ANONYMOUS, 'initial state is ANONYMOUS');

  // Begin credential submission
  auth.beginCredentialSubmission('u@e.com', 'pass');
  assertEq(auth.getTwoFactorState(), TwoFactorState.SUBMITTING_CREDENTIALS, 'CREDENTIALS_SUBMIT → SUBMITTING_CREDENTIALS');
  const ctx = auth.getTwoFactorContext();
  assertEq(ctx.enteredEmail, 'u@e.com', 'email preserved in context');
  assertEq(ctx.enteredPassword, 'pass', 'password preserved in context');
  assertEq(ctx.attemptsRemaining, 3, 'attempts start at 3');

  // Credentials accepted with 2FA required
  auth.onCredentialsAccepted('challenge-xyz', 'totp');
  assertEq(auth.getTwoFactorState(), TwoFactorState.AWAITING_2FA, 'with challengeId → AWAITING_2FA');
  assertEq(auth.getTwoFactorContext().challengeId, 'challenge-xyz', 'challengeId stored');
  assertEq(auth.getTwoFactorContext().method, 'totp', 'method stored');

  // 2FA success
  auth.on2FASuccess(makeSession());
  assertEq(auth.getTwoFactorState(), TwoFactorState.AUTHENTICATED, '2FA success → AUTHENTICATED');
  assert(auth.isAuthenticated(), 'session is authenticated after 2FA');
}

{
  // Credentials accepted without 2FA
  const auth = new AuthClient(new ReadyApiClient());
  auth.beginCredentialSubmission('u@e.com', 'pass');
  auth.onCredentialsAccepted(null, null);
  assertEq(auth.getTwoFactorState(), TwoFactorState.AUTHENTICATED, 'no challengeId → direct AUTHENTICATED');
}

{
  // Failed 2FA attempts
  const auth = new AuthClient(new ReadyApiClient());
  auth.beginCredentialSubmission('u@e.com', 'pass');
  auth.onCredentialsAccepted('ch-1', 'totp');

  auth.on2FAFailed('failed_attempts');
  assertEq(auth.getTwoFactorContext().attemptsRemaining, 2, 'one failed attempt → 2 remaining');
  assertEq(auth.getTwoFactorState(), TwoFactorState.AWAITING_2FA, 'still awaiting after partial failure');

  auth.on2FAFailed('failed_attempts');
  assertEq(auth.getTwoFactorContext().attemptsRemaining, 1, 'two failed → 1 remaining');

  auth.on2FAFailed('failed_attempts');
  assertEq(auth.getTwoFactorState(), TwoFactorState.ANONYMOUS, '3 failed → reset to ANONYMOUS');
}

{
  // Server expiry during 2FA
  const auth = new AuthClient(new ReadyApiClient());
  auth.beginCredentialSubmission('u@e.com', 'pass');
  auth.onCredentialsAccepted('ch-1', 'sms');
  auth.on2FAFailed('server_expiry');
  assertEq(auth.getTwoFactorState(), TwoFactorState.ANONYMOUS, 'server expiry → reset to ANONYMOUS');
}

{
  // App background clears 2FA challenge
  const auth = new AuthClient(new ReadyApiClient());
  auth.beginCredentialSubmission('u@e.com', 'pass');
  auth.onCredentialsAccepted('ch-1', 'totp');
  auth.onAppBackground();
  assertEq(auth.getTwoFactorState(), TwoFactorState.ANONYMOUS, 'app background during 2FA → ANONYMOUS');
  assertEq(auth.getTwoFactorContext().challengeId, null, 'challengeId cleared on background');
}

{
  // Network loss during 2FA clears challenge
  const auth = new AuthClient(new ReadyApiClient());
  auth.beginCredentialSubmission('u@e.com', 'pass');
  auth.onCredentialsAccepted('ch-1', 'totp');
  auth.onNetworkLost();
  assertEq(auth.getTwoFactorContext().challengeId, null, 'challengeId cleared on network loss');
}

console.log('\n=== /me Cold-Start Failure Path Tests ===\n');

{
  // /me 200 success
  const auth = new AuthClient(new ReadyApiClient());
  auth.setSession(makeSession());
  const profile = makeStudent();
  auth.onMeSuccess(profile);
  const hyd = auth.getMeHydration();
  assertEq(hyd.status, MeHydrationStatus.HYDRATED, '/me 200 → HYDRATED');
  assertEq(hyd.profile?.id, 'stu-1', 'profile cached');
  assert(hyd.lastSuccessAt !== null, 'lastSuccessAt set');
  assertEq(hyd.retryCount, 0, 'retryCount reset');
}

{
  // /me 401/403 clears session
  const auth = new AuthClient(new ReadyApiClient());
  auth.setSession(makeSession());
  auth.setIntendedRoute('/courses/course-1');
  auth.onMeAuthRejected(401);
  const hyd = auth.getMeHydration();
  assertEq(hyd.status, MeHydrationStatus.AUTH_REJECTED, '/me 401 → AUTH_REJECTED');
  assert(!auth.isAuthenticated(), 'session cleared on auth rejection');
}

{
  // /me network/5xx with cached profile → stale indicator
  const auth = new AuthClient(new ReadyApiClient());
  auth.setSession(makeSession());
  auth.onMeSuccess(makeStudent());  // first establish cache
  auth.onMeNetworkErrorWithCache();
  assertEq(auth.getMeHydration().status, MeHydrationStatus.STALE_SHOWN, 'network err with cache → STALE_SHOWN');
  assertEq(auth.getMeHydration().retryCount, 1, 'retryCount increments');
  assert(auth.isAuthenticated(), 'session NOT cleared on network error with cache');
}

{
  // /me network/5xx without cached profile
  const auth = new AuthClient(new ReadyApiClient());
  auth.setSession(makeSession());
  auth.onMeNetworkErrorNoCache();
  assertEq(auth.getMeHydration().status, MeHydrationStatus.FAILED_NO_CACHE, 'network err no cache → FAILED_NO_CACHE');
}

console.log('\n=== Single-Flight Refresh Concurrency Tests ===\n');

async function runRefreshTests(): Promise<void> {
  {
    // N concurrent 401 → exactly one refresh request
    const api = new ReadyApiClient();
    const auth = new AuthClient(api);
    auth.setSession(makeSession());

    api.refreshResponses = [
      { status: 200, body: { access_token: 'new-access', refresh_token: 'new-refresh' } },
    ];

    const results = await Promise.all([
      auth.singleFlightRefresh('req-1'),
      auth.singleFlightRefresh('req-2'),
      auth.singleFlightRefresh('req-3'),
      auth.singleFlightRefresh('req-4'),
      auth.singleFlightRefresh('req-5'),
    ]);

    assertEq(api.refreshCallCount, 1, '5 concurrent 401s → exactly 1 refresh call');
    assert(results.every(r => r === true), 'all concurrent requests succeed');
    assertEq(auth.getSessionStatus(), SessionStatus.AUTHENTICATED, 'session authenticated after refresh');
    assertEq(auth.getTokenSession()?.accessToken, 'new-access', 'access token updated');
    assertEq(auth.getTokenSession()?.refreshToken, 'new-refresh', 'refresh token rotated');
  }

  {
    // Refresh 401 clears session and fails queued requests consistently
    const api = new ReadyApiClient();
    const auth = new AuthClient(api);
    auth.setSession(makeSession());

    api.refreshResponses = [
      { status: 401, body: { error_code: 'AUTH_EXPIRED', message: 'Token revoked' } },
    ];

    const results = await Promise.all([
      auth.singleFlightRefresh('req-1'),
      auth.singleFlightRefresh('req-2'),
      auth.singleFlightRefresh('req-3'),
    ]);

    assertEq(api.refreshCallCount, 1, 'refresh 401 → 1 refresh call');
    assert(results.every(r => r === false), 'all queued requests fail on auth rejection');
    assert(!auth.isAuthenticated(), 'session cleared on refresh auth rejection');
  }

  {
    // Network failure during refresh does NOT clear session
    const api = new ReadyApiClient();
    const auth = new AuthClient(api);
    auth.setSession(makeSession());

    api.refreshResponses = [null];

    const result = await auth.singleFlightRefresh('req-1');

    assertEq(result, false, 'refresh returns false on network failure');
    assert(auth.isAuthenticated(), 'session NOT cleared on network failure during refresh');
    assertEq(auth.getRefreshOp().state, RefreshState.FAILED_NETWORK, 'refresh state is FAILED_NETWORK');
  }

  {
    // Second refresh after FAILED_AUTH immediately fails without API call
    const api = new ReadyApiClient();
    const auth = new AuthClient(api);
    auth.setSession(makeSession());

    api.refreshResponses = [{ status: 401, body: {} }];
    await auth.singleFlightRefresh('req-1');

    api.reset();
    const result = await auth.singleFlightRefresh('req-2');
    assertEq(api.refreshCallCount, 0, 'no refresh call after FAILED_AUTH');
    assertEq(result, false, 'immediate fail after FAILED_AUTH');
  }

  {
    // Check SessionStatus transitions during refresh
    const api = new ReadyApiClient();
    const auth = new AuthClient(api);
    auth.setSession(makeSession());
    assertEq(auth.getSessionStatus(), SessionStatus.AUTHENTICATED, 'initial status AUTHENTICATED');

    api.refreshResponses = [{ status: 200, body: { access_token: 'new', refresh_token: 'new' } }];
    await auth.singleFlightRefresh('req-1');

    assertEq(auth.getSessionStatus(), SessionStatus.AUTHENTICATED, 'status returns to AUTHENTICATED after refresh success');
  }
}

console.log('\n=== Network Transition Behavior Tests ===\n');

{
  // Network loss during login — no partial session created
  const auth = new AuthClient(new ReadyApiClient());
  auth.beginCredentialSubmission('u@e.com', 'pass');
  auth.onNetworkLost();
  assertEq(auth.getTwoFactorState(), TwoFactorState.SUBMITTING_CREDENTIALS, 'network loss during login preserves entered form state');
  assert(!auth.isAuthenticated(), 'no session created on network loss during login');
}

async function runNetworkTransitionTests(): Promise<void> {
  // Network loss during refresh → do NOT clear session
  const api = new ReadyApiClient();
  const auth = new AuthClient(api);
  auth.setSession(makeSession());
  api.refreshResponses = [null]; // network failure
  await auth.singleFlightRefresh('req-1');
  assert(auth.isAuthenticated(), 'session preserved after network error during refresh');
}

{
  // Foreground resume should trigger /me revalidation
  const auth = new AuthClient(new ReadyApiClient());
  auth.setSession(makeSession());
  auth.onMeNetworkErrorWithCache(); // stale
  // After foreground: should revalidate
  const needsReval = auth.getMeHydration().status !== MeHydrationStatus.HYDRATED && auth.isAuthenticated();
  assert(needsReval, 'stale /me + authenticated → should revalidate');
}

console.log('\n=== Session Lifecycle Tests ===\n');

{
  const auth = new AuthClient(new ReadyApiClient());
  assertEq(auth.getSessionStatus(), SessionStatus.ANONYMOUS, 'starts ANONYMOUS');
  assert(!auth.isAuthenticated(), 'not authenticated at start');

  auth.setSession(makeSession());
  assertEq(auth.getSessionStatus(), SessionStatus.AUTHENTICATED, 'setSession → AUTHENTICATED');
  assert(auth.isAuthenticated(), 'authenticated after setSession');

  auth.clearSession();
  assertEq(auth.getSessionStatus(), SessionStatus.CLEARED, 'clearSession → CLEARED');
  assert(!auth.isAuthenticated(), 'not authenticated after clear');
}

// ============================================================================
// Run all tests (async tests via wrapper)
// ============================================================================

async function main(): Promise<void> {
  await runRefreshTests();
  await runNetworkTransitionTests();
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
