// TokenStore.ets — W1 Foundation: TokenStore / SecureStore adapter shape.
//
// Phase A (shape_validated_host_static): Defines the adapter interface
// and a MemoryTokenStore for host tests. Real HarmonyOS secure storage
// API verification is deferred to secure-store-api-spike.md.
//
// Evidence ceiling: shape_validated_host_static. Do not claim verified
// secure storage API until DevEco runtime spike confirms API availability,
// thread-safety, and failure modes on HarmonyOS NEXT 5+.

export interface SecureStoreAdapter {
  /** Persist token session with platform secure storage. */
  save(key: string, value: string): Promise<boolean>;

  /** Retrieve stored value. Returns null if not found or unavailable. */
  get(key: string): Promise<string | null>;

  /** Delete stored value. */
  delete(key: string): Promise<boolean>;

  /** Check if secure storage is available on this platform. */
  isAvailable(): Promise<boolean>;
}

// ============================================================================
// MemoryTokenStore — non-persistent store for host tests and development.
// Does NOT provide secure storage; recreated on every process start.
// ============================================================================

export class MemoryTokenStore implements SecureStoreAdapter {
  private store: Map<string, string> = new Map();
  private available: boolean;

  constructor(available: boolean = true) {
    this.available = available;
  }

  async save(key: string, value: string): Promise<boolean> {
    if (!this.available) { return false; }
    this.store.set(key, value);
    return true;
  }

  async get(key: string): Promise<string | null> {
    if (!this.available) { return null; }
    return this.store.get(key) ?? null;
  }

  async delete(key: string): Promise<boolean> {
    if (!this.available) { return false; }
    return this.store.delete(key);
  }

  async isAvailable(): Promise<boolean> {
    return this.available;
  }
}

// ============================================================================
// TokenStore — high-level token session persistence.
// Wraps a SecureStoreAdapter and handles serialization of TokenSession.
// ============================================================================

export class TokenStore {
  private adapter: SecureStoreAdapter;
  private static readonly ACCESS_TOKEN_KEY = 'auth_access_token';
  private static readonly REFRESH_TOKEN_KEY = 'auth_refresh_token';
  private static readonly SESSION_META_KEY = 'auth_session_meta';

  constructor(adapter: SecureStoreAdapter) {
    this.adapter = adapter;
  }

  async saveTokens(accessToken: string, refreshToken: string, meta?: Record<string, string>): Promise<boolean> {
    const accessOk = await this.adapter.save(TokenStore.ACCESS_TOKEN_KEY, accessToken);
    const refreshOk = await this.adapter.save(TokenStore.REFRESH_TOKEN_KEY, refreshToken);
    if (meta) {
      await this.adapter.save(TokenStore.SESSION_META_KEY, JSON.stringify(meta));
    }
    return accessOk && refreshOk;
  }

  async getAccessToken(): Promise<string | null> {
    return this.adapter.get(TokenStore.ACCESS_TOKEN_KEY);
  }

  async getRefreshToken(): Promise<string | null> {
    return this.adapter.get(TokenStore.REFRESH_TOKEN_KEY);
  }

  async getSessionMeta(): Promise<Record<string, string> | null> {
    const raw = await this.adapter.get(TokenStore.SESSION_META_KEY);
    if (!raw) { return null; }
    try {
      return JSON.parse(raw) as Record<string, string>;
    } catch {
      return null;
    }
  }

  async clearAll(): Promise<void> {
    await this.adapter.delete(TokenStore.ACCESS_TOKEN_KEY);
    await this.adapter.delete(TokenStore.REFRESH_TOKEN_KEY);
    await this.adapter.delete(TokenStore.SESSION_META_KEY);
  }

  async isAvailable(): Promise<boolean> {
    return this.adapter.isAvailable();
  }
}
