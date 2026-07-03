// ArkWebBridgeSpike.ets — W1 Foundation: ArkWeb bridge API spike stub.
//
// Defines the expected ArkWeb bridge API surface for verification in W1.
// W0-ARCH v2 §2: before widget-dependent role lanes rely on bridge widgets,
// the spike must verify or falsify bidirection message passing, lifecycle
// callbacks, and no token/header exposure to Web context.
//
// Phase A (shape_validated_host_static): Declares expected API shape.
// Real ArkWeb API verification requires DevEco runtime; the spike report
// at wave/task artifact path records toolchain/user-side evidence.
//
// Evidence ceiling: shape_validated_host_static. Do not claim ArkWeb bridge
// feasibility without DevEco runtime spike evidence.

// ============================================================================
// ArkWeb bridge message contract — typed messages only, no raw tokens
// ============================================================================

export interface ArkWebBridgeMessage {
  type: string;
  payload: Record<string, Object | string | number | boolean | null>;
  id: string;
  timestamp: number;
}

export interface ArkWebBridgeConfig {
  /** Local bundle path or approved hosted URL for the widget content. */
  contentSource: 'local_bundle' | 'hosted_url' | 'hybrid';
  /** Path to local HTML/JS/CSS bundle if contentSource is local_bundle. */
  localBundlePath: string | null;
  /** URL if contentSource is hosted_url. Must be on the origin allowlist. */
  hostedUrl: string | null;
  /** Allowed origin patterns for bridge communication. */
  originAllowlist: string[];
}

// ============================================================================
// Spike verification checklist — to be filled by DevEco runtime run
// ============================================================================

export enum SpikeVerificationStatus {
  NOT_ATTEMPTED = 'NOT_ATTEMPTED',
  PASSED = 'PASSED',
  FAILED = 'FAILED',
  BLOCKED_NO_TOOLCHAIN = 'BLOCKED_NO_TOOLCHAIN',
}

export interface ArkWebBridgeSpikeResult {
  status: SpikeVerificationStatus;
  checklist: {
    /** Loading local HTML/JS/CSS bundles or approved hosted alternative works. */
    bundleLoading: SpikeVerificationStatus;
    /** Bidirectional typed message passing ArkTS ⇄ Web context works. */
    bidirectionalMessaging: SpikeVerificationStatus;
    /** Lifecycle callbacks (back, background, reload, offline, token expiry, process resume) fire correctly. */
    lifecycleCallbacks: SpikeVerificationStatus;
    /** No token/header/credential exposure to Web JavaScript context. */
    noTokenExposure: SpikeVerificationStatus;
    /** Basic memory/performance viability on DevEco emulator/user-side evidence. */
    memoryPerfViability: SpikeVerificationStatus;
  };
  notes: string;
  devEcoVersion: string | null;
  deviceModel: string | null;
  testedAt: string | null;
}

// ============================================================================
// Create initial (not attempted) spike result
// ============================================================================

export function createInitialSpikeResult(): ArkWebBridgeSpikeResult {
  return {
    status: SpikeVerificationStatus.NOT_ATTEMPTED,
    checklist: {
      bundleLoading: SpikeVerificationStatus.NOT_ATTEMPTED,
      bidirectionalMessaging: SpikeVerificationStatus.NOT_ATTEMPTED,
      lifecycleCallbacks: SpikeVerificationStatus.NOT_ATTEMPTED,
      noTokenExposure: SpikeVerificationStatus.NOT_ATTEMPTED,
      memoryPerfViability: SpikeVerificationStatus.NOT_ATTEMPTED,
    },
    notes: 'DevEco Studio not available in this executor environment. User-side runtime spike required.',
    devEcoVersion: null,
    deviceModel: null,
    testedAt: null,
  };
}

// ============================================================================
// Safety: no token/header injection into Web context
// W0-ARCH v2 §2 criterion 2: bridge passes typed non-secret messages only
// ============================================================================

export function createBridgeMessage(
  type: string,
  payload: Record<string, Object | string | number | boolean | null>,
  id: string
): ArkWebBridgeMessage {
  return { type, payload, id, timestamp: Date.now() };
}

// ============================================================================
// Origin allowlist validation
// ============================================================================

export function isOriginAllowed(origin: string, allowlist: string[]): boolean {
  if (allowlist.length === 0) { return false; }
  return allowlist.some(allowed => {
    if (allowed === '*') { return true; }
    // Simple prefix/equality check; runtime should use URL-based comparison
    return origin.startsWith(allowed) || origin === allowed;
  });
}
