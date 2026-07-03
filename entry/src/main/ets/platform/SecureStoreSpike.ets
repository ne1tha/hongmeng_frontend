// SecureStoreSpike.ets — W1 Foundation: Secure store API spike stub.
//
// W0-ARCH v2 §4: "exact HarmonyOS secure storage APIs are unverified
// because official docs fetch was dynamic/empty. W1-FOUNDATION must include
// secure_store_api_spike.md verifying the selected HarmonyOS storage mechanism,
// API availability on NEXT 5+, thread-safety assumptions, and failure modes.
// If unavailable or unsuitable, auth storage architecture must be amended
// before auth completion is claimed."
//
// Phase A (shape_validated_host_static): Declares expected API shape.
// Actual API verification requires DevEco SDK runtime.
//
// Evidence ceiling: shape_validated_host_static.

export enum SecureStoreApiStatus {
  NOT_ATTEMPTED = 'NOT_ATTEMPTED',
  AVAILABLE = 'AVAILABLE',
  UNAVAILABLE = 'UNAVAILABLE',
  PARTIALLY_AVAILABLE = 'PARTIALLY_AVAILABLE',
  BLOCKED_NO_TOOLCHAIN = 'BLOCKED_NO_TOOLCHAIN',
}

export interface SecureStoreApiCandidate {
  /** HarmonyOS API name, e.g. "@ohos.security.huks" or "@ohos.data.preferences". */
  apiName: string;
  /** Documentation source (official docs URL, SDK reference, or "NOT_FOUND"). */
  docSource: string;
  /** Whether the API is importable in a DevEco NEXT 5+ project. */
  importable: SecureStoreApiStatus;
  /** Key-value store with encryption at rest? */
  encryptionAtRest: boolean;
  /** Thread-safe for concurrent reads? */
  threadSafe: boolean;
  /** Expected failure modes: keychain locked, biometric unavailable, device not secured. */
  knownFailureModes: string[];
  /** Whether this API supports TEE/secure enclave-backed storage. */
  hardwareBacked: boolean;
  notes: string;
}

export interface SecureStoreSpikeResult {
  status: SecureStoreApiStatus;
  candidateApis: SecureStoreApiCandidate[];
  recommendedApi: string | null;
  fallbackPlan: string;  // if no secure API is available
  devEcoVersion: string | null;
  deviceModel: string | null;
  testedAt: string | null;
  blockerReason: string | null;
}

// ============================================================================
// Known HarmonyOS secure storage API candidates (from public docs / SDK references)
// ============================================================================

const KNOWN_CANDIDATES: SecureStoreApiCandidate[] = [
  {
    apiName: '@ohos.security.huks (HUKS — Harmony Universal KeyStore)',
    docSource: 'https://developer.huawei.com/consumer/en/doc/harmonyos-references/huks-overview',
    importable: SecureStoreApiStatus.NOT_ATTEMPTED,
    encryptionAtRest: true,
    threadSafe: false, // unknown — needs verification
    knownFailureModes: ['key_not_found', 'device_not_secured', 'biometric_unavailable'],
    hardwareBacked: true,
    notes: 'Key-level operations. Suitable for encrypting token values with device-bound key. Not a K/V store directly — app must implement key wrapping.',
  },
  {
    apiName: '@ohos.data.preferences (encrypted preferences)',
    docSource: 'https://developer.huawei.com/consumer/en/doc/harmonyos-references/data-preferences',
    importable: SecureStoreApiStatus.NOT_ATTEMPTED,
    encryptionAtRest: false, // file-level encryption only on some devices; needs verification
    threadSafe: false, // unknown — needs verification
    knownFailureModes: ['file_corruption', 'disk_full'],
    hardwareBacked: false,
    notes: 'Standard preferences API. May use device-level file encryption but not guaranteed per-key secure enclave.',
  },
  {
    apiName: '@ohos.security.certManager (credential management)',
    docSource: 'https://developer.huawei.com/consumer/en/doc/harmonyos-references/security-certmanager',
    importable: SecureStoreApiStatus.NOT_ATTEMPTED,
    encryptionAtRest: true,
    threadSafe: false, // unknown — needs verification
    knownFailureModes: ['credential_not_found', 'access_denied'],
    hardwareBacked: true,
    notes: 'Credential-level API. May support storing tokens as credentials. API surface uncertain.',
  },
];

// ============================================================================
// Create initial spike result
// ============================================================================

export function createInitialSecureStoreSpikeResult(): SecureStoreSpikeResult {
  return {
    status: SecureStoreApiStatus.BLOCKED_NO_TOOLCHAIN,
    candidateApis: KNOWN_CANDIDATES,
    recommendedApi: null,
    fallbackPlan: 'Use MemoryTokenStore for host tests. Real secure storage API selection requires DevEco SDK runtime verification. If no secure API is available on NEXT 5+, fall back to device-encrypted preferences with application-layer key wrapping.',
    devEcoVersion: null,
    deviceModel: null,
    testedAt: null,
    blockerReason: 'DevEco Studio not available in this executor environment. User-side runtime verification required.',
  };
}

// ============================================================================
// Safety constraint: never silently drop to unprotected storage
// ============================================================================

export function isSecureStorageRequired(): boolean {
  // Auth tokens MUST be stored in a secure mechanism.
  // This is a mandatory requirement — platform API unavailability is a blocker,
  // not a justification for plaintext storage.
  return true;
}
