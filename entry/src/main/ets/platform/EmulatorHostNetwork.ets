// EmulatorHostNetwork.ets — W1 Foundation: Emulator-host network configuration stub.
//
// W0-ARCH v2 §3: "10.0.2.2 is explicitly an Android emulator convention, not a
// HarmonyOS fact. W1 may use it only as a placeholder. The real base URL must be
// resolved by W1-BACKEND-ORCH via DevEco/emulator or documented network evidence."
//
// This module defines the base URL configuration mechanism with explicit override
// and build/runtime configuration support. No hard-coded host loopback.
//
// Phase A (shape_validated_host_static): Configuration design, host-test validation.

// ============================================================================
// Known emulator host conventions (for documentation, not hard-coded usage)
// ============================================================================

export const KNOWN_EMULATOR_HOSTS: Record<string, { address: string; notes: string }> = {
  ANDROID_EMULATOR: {
    address: '10.0.2.2',
    notes: 'Android emulator default host loopback. NOT a HarmonyOS convention. Use only as placeholder; verify with DevEco emulator network configuration.',
  },
  DEVECO_EMULATOR_LOCALHOST: {
    address: 'localhost',
    notes: 'May work if DevEco emulator runs on same host and port forwarding is configured. Requires DevEco verification.',
  },
  DEVECO_EMULATOR_HOST_IP: {
    address: '<host_lan_ip>',
    notes: 'Host LAN IP if emulator uses bridged/NAT networking. Requires DevEco network configuration evidence.',
  },
};

// ============================================================================
// Base URL configuration — no hard-coded loopback
// ============================================================================

export enum BaseUrlSource {
  BUILD_CONFIG = 'build_config',       // from build-profile.json5 or env var
  RUNTIME_CONFIG = 'runtime_config',   // from user input or remote config
  DEVECO_EMULATOR = 'deveco_emulator', // resolved at DevEco project level
  PRODUCTION = 'production',           // production gateway URL
  PLACEHOLDER = 'placeholder',         // 10.0.2.2 or equivalent — MUST be overridden before real use
}

export interface BaseUrlConfig {
  url: string;
  source: BaseUrlSource;
  /** Whether this URL has been verified as reachable from the current runtime. */
  verified: boolean;
  /** When the URL was last verified. */
  verifiedAt: string | null;
  /** How the URL was resolved. */
  resolutionMethod: string;
}

// ============================================================================
// Base URL resolver — supports build, runtime, and environment overrides
// ============================================================================

export class BaseUrlResolver {
  private config: BaseUrlConfig;

  constructor() {
    this.config = {
      url: 'https://api.example.com', // NEVER use 10.0.2.2 as default — use placeholder domain
      source: BaseUrlSource.PLACEHOLDER,
      verified: false,
      verifiedAt: null,
      resolutionMethod: 'default_placeholder',
    };
  }

  getConfig(): BaseUrlConfig { return { ...this.config }; }

  /** Set from build configuration (build-profile.json5 or environment variable). */
  setFromBuildConfig(url: string): void {
    this.config.url = url;
    this.config.source = BaseUrlSource.BUILD_CONFIG;
    this.config.verified = false;
    this.config.verifiedAt = null;
    this.config.resolutionMethod = 'build_profile_or_env';
  }

  /** Set from runtime user input (settings screen or onboarding). */
  setFromRuntime(url: string): void {
    this.config.url = url;
    this.config.source = BaseUrlSource.RUNTIME_CONFIG;
    this.config.verified = false;
    this.config.verifiedAt = null;
    this.config.resolutionMethod = 'user_runtime_input';
  }

  /** Set from DevEco emulator network evidence (provided by W1-BACKEND-ORCH or user). */
  setFromEmulatorEvidence(url: string): void {
    this.config.url = url;
    this.config.source = BaseUrlSource.DEVECO_EMULATOR;
    this.config.verified = true;
    this.config.verifiedAt = new Date().toISOString();
    this.config.resolutionMethod = 'deveco_emulator_network_evidence';
  }

  /** Set production gateway URL. */
  setProduction(url: string): void {
    this.config.url = url;
    this.config.source = BaseUrlSource.PRODUCTION;
    this.config.verified = false;
    this.config.verifiedAt = null;
    this.config.resolutionMethod = 'production_gateway';
  }

  /** Returns true if the current URL is a known placeholder that must be overridden. */
  isPlaceholder(): boolean {
    return this.config.source === BaseUrlSource.PLACEHOLDER
      || this.config.url === '10.0.2.2'
      || this.config.url.includes('example.com');
  }

  /** True if a URL is a known Android-emulator-specific loopback that must be replaced. */
  isAndroidEmulatorConvention(): boolean {
    return this.config.url.startsWith('10.0.2.')
      || this.config.url.includes('10.0.2.2');
  }
}
