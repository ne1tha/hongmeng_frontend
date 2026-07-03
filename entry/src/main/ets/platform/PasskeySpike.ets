// PasskeySpike.ets — W1 Foundation: Passkey/WebAuthn platform capability spike stub.
//
// W0-ARCH v2 §4: "Passkey surfaces remain in scope. They are not 'spike-only
// completion.' W1 must run platform passkey/WebAuthn feasibility spike, implement
// passkey if compatible with backend flow, and if incompatible, keep rows blocked
// and propose explicit exception/fallback."
//
// Phase A (shape_validated_host_static): Declares expected API shape and spike
// checklist. Actual platform verification requires DevEco SDK runtime.
//
// Evidence ceiling: shape_validated_host_static.

export enum PasskeySupportStatus {
  NOT_CHECKED = 'NOT_CHECKED',
  PLATFORM_SUPPORTED = 'PLATFORM_SUPPORTED',
  PLATFORM_NOT_SUPPORTED = 'PLATFORM_NOT_SUPPORTED',
  BACKEND_INCOMPATIBLE = 'BACKEND_INCOMPATIBLE',
  IMPLEMENTED = 'IMPLEMENTED',
  BLOCKED = 'BLOCKED',
}

export interface PasskeyPlatformChecklist {
  /** HarmonyOS WebAuthn/FIDO2 API availability. */
  platformApiAvailable: PasskeySupportStatus;
  /** Biometric authenticator (fingerprint/face) availability. */
  biometricAvailable: PasskeySupportStatus;
  /** Credential creation (navigator.credentials.create via ArkWeb or native). */
  credentialCreation: PasskeySupportStatus;
  /** Credential assertion (navigator.credentials.get via ArkWeb or native). */
  credentialAssertion: PasskeySupportStatus;
  /** Backend WebAuthn ceremony compatibility (challenge, rpId, userHandle). */
  backendCompatibility: PasskeySupportStatus;
}

export interface PasskeySpikeResult {
  status: PasskeySupportStatus;
  checklist: PasskeyPlatformChecklist;
  recommendedPath: 'native_webauthn' | 'arkweb_bridge' | 'fallback' | 'blocked' | 'not_determined';
  implementationPlan: string | null;
  blockerReason: string | null;
  devEcoVersion: string | null;
  deviceModel: string | null;
  testedAt: string | null;
}

// ============================================================================
// Create initial spike result
// ============================================================================

export function createInitialPasskeySpikeResult(): PasskeySpikeResult {
  return {
    status: PasskeySupportStatus.NOT_CHECKED,
    checklist: {
      platformApiAvailable: PasskeySupportStatus.NOT_CHECKED,
      biometricAvailable: PasskeySupportStatus.NOT_CHECKED,
      credentialCreation: PasskeySupportStatus.NOT_CHECKED,
      credentialAssertion: PasskeySupportStatus.NOT_CHECKED,
      backendCompatibility: PasskeySupportStatus.NOT_CHECKED,
    },
    recommendedPath: 'not_determined',
    implementationPlan: null,
    blockerReason: 'DevEco Studio not available in this executor environment. User-side platform verification required.',
    devEcoVersion: null,
    deviceModel: null,
    testedAt: null,
  };
}

// ============================================================================
// Spike is NOT completion — W0-ARCH v2 §4
// ============================================================================

export function isPasskeyComplete(result: PasskeySpikeResult): boolean {
  // Passkey completion requires IMPLEMENTED status, not just a spike report.
  // A spike that returns NOT_CHECKED or BLOCKED is explicitly incomplete.
  return result.status === PasskeySupportStatus.IMPLEMENTED;
}

export function requiresPasskeyException(result: PasskeySpikeResult): boolean {
  return result.status === PasskeySupportStatus.PLATFORM_NOT_SUPPORTED
      || result.status === PasskeySupportStatus.BACKEND_INCOMPATIBLE
      || result.status === PasskeySupportStatus.BLOCKED;
}
