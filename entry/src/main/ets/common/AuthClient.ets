// AuthClient.ets — W1 Foundation: token session model, 2FA state machine,
// /me cold-start failure path, network transition behavior, single-flight refresh.
//
// Phase A (shape_validated_host_static): Type-level design and host-test validation.
// Real HTTP/runtime integration requires DevEco SDK / @kit.RemoteCommunicationKit.
//
// Architecture constraint (W0-ARCH v2 §4): AuthClient must be native ArkTS only.
// No ArkWeb in authentication surface.

import { ApiClient, ENDPOINTS, UiErrorState, ErrorDisplayTier, LoginResponse, RefreshResponse, StudentDTO } from './ApiClient';

// ============================================================================
// Token session model — W0-ARCH v2 §4 single-flight refresh design
// ============================================================================

export interface TokenSession {
  accessToken: string;
  refreshToken: string;
  student: StudentDTO;
  expiresAt: number;       // epoch seconds from JWT exp or server-supplied
  obtainedAt: number;      // Date.now() when tokens were set
}

export enum SessionStatus {
  ANONYMOUS = 'ANONYMOUS',
  REFRESHING = 'REFRESHING',
  AUTHENTICATED = 'AUTHENTICATED',
  EXPIRED = 'EXPIRED',
  CLEARED = 'CLEARED',
}

// ============================================================================
// 2FA state machine — W0-ARCH v2 §4
// ============================================================================

export enum TwoFactorState {
  ANONYMOUS = 'ANONYMOUS',
  SUBMITTING_CREDENTIALS = 'SUBMITTING_CREDENTIALS',
  AWAITING_2FA = 'AWAITING_2FA',
  AUTHENTICATED = 'AUTHENTICATED',
}

export interface TwoFactorContext {
  state: TwoFactorState;
  challengeId: string | null;  // lives in memory only — W0-ARCH v2 §4
  method: string | null;       // "totp" | "sms" | "email"
  attemptsRemaining: number;
  enteredEmail: string | null; // non-secret form state preserved across network loss
  enteredPassword: string | null;
}

// ============================================================================
// /me cold-start states — W0-ARCH v2 §4
// ============================================================================

export enum MeHydrationStatus {
  PENDING = 'PENDING',
  HYDRATED = 'HYDRATED',
  STALE_SHOWN = 'STALE_SHOWN',    // network/5xx with cached profile → stale indicator
  RETRYING = 'RETRYING',          // background retry in progress
  FAILED_NO_CACHE = 'FAILED_NO_CACHE',  // network/5xx without cached profile
  AUTH_REJECTED = 'AUTH_REJECTED',      // 401/403 → clear session, navigate to login
}

export interface MeHydrationState {
  status: MeHydrationStatus;
  profile: StudentDTO | null;
  lastSuccessAt: number | null;
  retryCount: number;
  intendedRoute: string | null;  // non-secret metadata only
}

// ============================================================================
// Network transition / connectivity guard — W0-ARCH v2 §4
// ============================================================================

export enum NetworkCondition {
  ONLINE = 'ONLINE',
  OFFLINE = 'OFFLINE',
  TRANSITIONING = 'TRANSITIONING',  // switching between WiFi/cellular
}

export interface NetworkState {
  condition: NetworkCondition;
  lastChangedAt: number;
  pendingRetryQueue: PendingRequest[];
}

export interface PendingRequest {
  id: string;
  method: string;
  url: string;
  retryCount: number;
  maxRetries: number;
  backoffMs: number;
}

// ============================================================================
// Single-flight refresh — W0-ARCH v2 §4
//
// First 401 starts one refresh operation.
// Concurrent 401s wait behind the same refresh promise.
// Success replays queued requests with new access token.
// Refresh 401 clears session and fails queued requests consistently.
// Network failure during refresh does NOT clear session immediately;
//   original requests are queued/retried according to backoff policy.
// ============================================================================

export enum RefreshState {
  IDLE = 'IDLE',
  IN_FLIGHT = 'IN_FLIGHT',
  SUCCEEDED = 'SUCCEEDED',
  FAILED_AUTH = 'FAILED_AUTH',     // backend rejected refresh → clear session
  FAILED_NETWORK = 'FAILED_NETWORK', // network failure → retry, do NOT clear session
}

export interface RefreshOperation {
  state: RefreshState;
  inFlightPromise: Promise<boolean> | null;
  queuedRequestIds: string[];
  startedAt: number | null;
  attemptCount: number;
}

// ============================================================================
// AuthClient — W1 Foundation authentication client
// ============================================================================

export class AuthClient {
  private apiClient: ApiClient;
  private tokenSession: TokenSession | null;
  private sessionStatus: SessionStatus;
  private twoFactor: TwoFactorContext;
  private meHydration: MeHydrationState;
  private network: NetworkState;
  private refreshOp: RefreshOperation;
  private refreshPromiseResolvers: Map<string, (success: boolean) => void>;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.tokenSession = null;
    this.sessionStatus = SessionStatus.ANONYMOUS;
    this.twoFactor = this.defaultTwoFactorContext();
    this.meHydration = this.defaultMeHydration();
    this.network = { condition: NetworkCondition.ONLINE, lastChangedAt: Date.now(), pendingRetryQueue: [] };
    this.refreshOp = { state: RefreshState.IDLE, inFlightPromise: null, queuedRequestIds: [], startedAt: null, attemptCount: 0 };
    this.refreshPromiseResolvers = new Map();
  }

  // ---- Initialization helpers ----

  private defaultTwoFactorContext(): TwoFactorContext {
    return {
      state: TwoFactorState.ANONYMOUS,
      challengeId: null,
      method: null,
      attemptsRemaining: 3,
      enteredEmail: null,
      enteredPassword: null,
    };
  }

  private defaultMeHydration(): MeHydrationState {
    return {
      status: MeHydrationStatus.PENDING,
      profile: null,
      lastSuccessAt: null,
      retryCount: 0,
      intendedRoute: null,
    };
  }

  // ---- Session accessors ----

  getSessionStatus(): SessionStatus { return this.sessionStatus; }
  getTokenSession(): TokenSession | null { return this.tokenSession; }
  isAuthenticated(): boolean { return this.sessionStatus === SessionStatus.AUTHENTICATED && this.tokenSession !== null; }

  // ---- 2FA state machine ----

  getTwoFactorState(): TwoFactorState { return this.twoFactor.state; }
  getTwoFactorContext(): TwoFactorContext {
    return {
      state: this.twoFactor.state,
      challengeId: this.twoFactor.challengeId,
      method: this.twoFactor.method,
      attemptsRemaining: this.twoFactor.attemptsRemaining,
      enteredEmail: this.twoFactor.enteredEmail,
      enteredPassword: this.twoFactor.enteredPassword,
    };
  }

  // Transition: ANONYMOUS → SUBMITTING_CREDENTIALS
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

  // Transition: SUBMITTING_CREDENTIALS → AWAITING_2FA (if backend requires 2FA)
  //             SUBMITTING_CREDENTIALS → AUTHENTICATED (if no 2FA required)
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

  // Transition: AWAITING_2FA → AUTHENTICATED (2FA success)
  on2FASuccess(session: TokenSession): void {
    if (this.twoFactor.state !== TwoFactorState.AWAITING_2FA) {
      throw new Error(`Cannot complete 2FA from state ${this.twoFactor.state}`);
    }
    this.twoFactor.state = TwoFactorState.AUTHENTICATED;
    this.setSession(session);
  }

  // Transition: AWAITING_2FA → re-enter or SUBMITTING_CREDENTIALS (server expiry / 3 failed)
  on2FAFailed(reason: 'server_expiry' | 'failed_attempts' | 'user_cancelled'): void {
    if (this.twoFactor.state !== TwoFactorState.AWAITING_2FA) {
      throw new Error(`Cannot fail 2FA from state ${this.twoFactor.state}`);
    }
    if (reason === 'failed_attempts') {
      this.twoFactor.attemptsRemaining--;
      if (this.twoFactor.attemptsRemaining <= 0) {
        this.resetToAnonymous('2FA max attempts exceeded');
        return;
      }
      // stay in AWAITING_2FA but with decremented counter
      return;
    }
    // server_expiry or user_cancelled → restart login
    this.resetToAnonymous(reason);
  }

  // App kill / background during AWAITING_2FA → clear challenge, return to credential entry
  onAppBackground(): void {
    if (this.twoFactor.state === TwoFactorState.AWAITING_2FA) {
      this.twoFactor.state = TwoFactorState.ANONYMOUS;
      this.twoFactor.challengeId = null;  // lives only in memory
    }
  }

  // Network loss during AWAITING_2FA → preserve non-secret form state, retry supported
  onNetworkLost(): void {
    this.network.condition = NetworkCondition.OFFLINE;
    this.network.lastChangedAt = Date.now();
    // 2FA challengeId lost on network failure (was only in memory)
    if (this.twoFactor.state === TwoFactorState.AWAITING_2FA) {
      this.twoFactor.challengeId = null;
    }
  }

  onNetworkRestored(): void {
    this.network.condition = NetworkCondition.ONLINE;
    this.network.lastChangedAt = Date.now();
  }

  private resetToAnonymous(reason: string): void {
    this.twoFactor = this.defaultTwoFactorContext();
    this.tokenSession = null;
    this.sessionStatus = SessionStatus.ANONYMOUS;
  }

  // ---- Session set / clear ----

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
    this.twoFactor = this.defaultTwoFactorContext();
    this.meHydration = this.defaultMeHydration();
  }

  // ---- /me hydration — W0-ARCH v2 §4 ----

  getMeHydration(): MeHydrationState {
    return {
      status: this.meHydration.status,
      profile: this.meHydration.profile,
      lastSuccessAt: this.meHydration.lastSuccessAt,
      retryCount: this.meHydration.retryCount,
      intendedRoute: this.meHydration.intendedRoute,
    };
  }

  // /me 200: update cached profile and route guard
  onMeSuccess(profile: StudentDTO): void {
    this.meHydration.status = MeHydrationStatus.HYDRATED;
    this.meHydration.profile = profile;
    this.meHydration.lastSuccessAt = Date.now();
    this.meHydration.retryCount = 0;
  }

  // /me 401/403: clear session, navigate to login, preserve intended route only as non-secret metadata
  onMeAuthRejected(statusCode: number): void {
    this.clearSession();
    // clearSession resets meHydration; override status afterward
    this.meHydration.status = MeHydrationStatus.AUTH_REJECTED;
  }

  // /me network/5xx with cached profile: show stale-data indicator, retry in background
  onMeNetworkErrorWithCache(): void {
    this.meHydration.status = MeHydrationStatus.STALE_SHOWN;
    this.meHydration.retryCount++;
  }

  // /me network/5xx without cached profile: show retry/offline error screen
  onMeNetworkErrorNoCache(): void {
    this.meHydration.status = MeHydrationStatus.FAILED_NO_CACHE;
    this.meHydration.retryCount++;
  }

  setIntendedRoute(route: string | null): void {
    this.meHydration.intendedRoute = route;
  }

  // ---- Single-flight refresh — W0-ARCH v2 §4 ----

  getRefreshOperation(): RefreshOperation {
    return {
      state: this.refreshOp.state,
      inFlightPromise: this.refreshOp.inFlightPromise,
      queuedRequestIds: this.refreshOp.queuedRequestIds.slice(),
      startedAt: this.refreshOp.startedAt,
      attemptCount: this.refreshOp.attemptCount,
    };
  }

  // Returns a promise that resolves true if refresh succeeded, false if it failed.
  // Multiple concurrent callers get the same in-flight promise.
  async singleFlightRefresh(requestId: string): Promise<boolean> {
    // If another refresh is already in flight, queue behind it
    if (this.refreshOp.state === RefreshState.IN_FLIGHT && this.refreshOp.inFlightPromise) {
      this.refreshOp.queuedRequestIds.push(requestId);
      return this.refreshOp.inFlightPromise;
    }

    // If refresh already failed with auth rejection, don't retry — clear immediately
    if (this.refreshOp.state === RefreshState.FAILED_AUTH) {
      this.clearSession();
      return false;
    }

    // Start a new refresh
    this.refreshOp.state = RefreshState.IN_FLIGHT;
    this.refreshOp.startedAt = Date.now();
    this.refreshOp.attemptCount++;
    this.refreshOp.queuedRequestIds = [requestId];
    this.sessionStatus = SessionStatus.REFRESHING;

    const refreshPromise = this.performRefresh();
    this.refreshOp.inFlightPromise = refreshPromise;

    try {
      const result = await refreshPromise;
      return result;
    } finally {
      this.refreshOp.inFlightPromise = null;
    }
  }

  private async performRefresh(): Promise<boolean> {
    // This calls the real backend refresh endpoint via ApiClient.
    // In host-test context, the SendHttpRequestFn is injected; this method
    // is exercised through the test harness.

    if (!this.tokenSession || !this.tokenSession.refreshToken) {
      this.refreshOp.state = RefreshState.FAILED_AUTH;
      this.clearSession();
      return false;
    }

    try {
      const req = this.apiClient.buildRefreshRequest(this.tokenSession.refreshToken);
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);

      if (resp === null) {
        // No runtime — treat as network failure; do NOT clear session
        this.refreshOp.state = RefreshState.FAILED_NETWORK;
        this.sessionStatus = SessionStatus.AUTHENTICATED; // keep existing until retry
        return false;
      }

      if (resp.status === 200 && resp.body !== null) {
        const newAccessToken = resp.body.access_token;
        const newRefreshToken = resp.body.refresh_token.length > 0 ? resp.body.refresh_token : this.tokenSession.refreshToken;
        const updatedSession: TokenSession = {
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
          student: this.tokenSession.student,
          expiresAt: this.tokenSession.expiresAt,
          obtainedAt: Date.now(),
        };
        this.tokenSession = updatedSession;
        this.apiClient.setAccessToken(newAccessToken);
        this.sessionStatus = SessionStatus.AUTHENTICATED;
        this.refreshOp.state = RefreshState.SUCCEEDED;
        return true;
      } else {
        // Backend rejected refresh → clear session
        this.refreshOp.state = RefreshState.FAILED_AUTH;
        this.clearSession();
        return false;
      }
    } catch (_e) {
      // Network failure — do NOT clear session; queue retry
      this.refreshOp.state = RefreshState.FAILED_NETWORK;
      this.sessionStatus = SessionStatus.AUTHENTICATED; // keep existing tokens
      return false;
    }
  }

  // ---- Network transitions during auth — W0-ARCH v2 §4 ----

  getNetworkState(): NetworkState {
    return {
      condition: this.network.condition,
      lastChangedAt: this.network.lastChangedAt,
      pendingRetryQueue: this.network.pendingRetryQueue.slice(),
    };
  }

  // Foreground resume after offline → revalidate /me before privileged mutations
  shouldRevalidateMe(): boolean {
    return this.network.condition === NetworkCondition.ONLINE
      && this.meHydration.status !== MeHydrationStatus.HYDRATED
      && this.sessionStatus === SessionStatus.AUTHENTICATED;
  }

  queueRequest(request: PendingRequest): void {
    this.network.pendingRetryQueue.push(request);
  }

  clearRetryQueue(): void {
    this.network.pendingRetryQueue = [];
  }

  getPendingQueue(): PendingRequest[] {
    return this.network.pendingRetryQueue.slice();
  }

  // ---- Login/register helpers (shape-compatible with ApiClient) ----

  buildLoginRequest(email: string, password: string) {
    return this.apiClient.buildLoginRequest(email, password);
  }

  buildRegisterRequest(email: string, password: string, name?: string, role?: string) {
    return this.apiClient.buildRegisterRequest(email, password, name, role);
  }

  buildMeRequest() {
    return this.apiClient.buildGetMeRequest();
  }

  buildTwoFactorVerifyRequest(token: string, code: string) {
    return this.apiClient.buildTwoFactorVerifyRequest(token, code);
  }

  buildForgotPasswordRequest(email: string) {
    return this.apiClient.buildForgotPasswordRequest(email);
  }

  buildResetPasswordRequest(token: string, newPassword: string, email: string = '') {
    return this.apiClient.buildResetPasswordRequest(token, newPassword, email);
  }

  buildVerifyEmailRequest(token: string) {
    return this.apiClient.buildVerifyEmailRequest(token);
  }

  buildPasskeyLoginOptionsRequest() {
    return this.apiClient.buildPasskeyLoginOptionsRequest();
  }
}
