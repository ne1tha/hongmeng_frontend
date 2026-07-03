// RuntimeConfig.ets — runtime smoke parameters passed by DevEco/hdc launch.
// Values are intentionally limited to non-secret test configuration. Do not pass tokens/cookies here.

export const RUNTIME_BACKEND_URL_WANT_KEY = 'backendBaseUrl';
export const RUNTIME_AUTO_HEALTH_WANT_KEY = 'autoHealthCheck';
export const RUNTIME_MOCK_DATA_WANT_KEY = 'mockDataMode';
const DEFAULT_BACKEND_BASE_URL = 'https://api.example.com';
const PLACEHOLDER_BACKEND_HOST = 'api.example.com';

export class RuntimeConfig {
  private static backendBaseUrl: string = DEFAULT_BACKEND_BASE_URL;
  private static autoHealthCheck: boolean = false;
  private static mockDataMode: boolean = true;

  static applyWantParameters(parameters: Record<string, Object> | undefined): void {
    if (!parameters) {
      return;
    }

    const backendValue = parameters[RUNTIME_BACKEND_URL_WANT_KEY];
    if (typeof backendValue === 'string' && backendValue.trim().length > 0) {
      RuntimeConfig.backendBaseUrl = backendValue.trim();
    }

    const autoValue = parameters[RUNTIME_AUTO_HEALTH_WANT_KEY];
    const autoText = `${autoValue}`;
    if (autoText === 'true' || autoText === '1') {
      RuntimeConfig.autoHealthCheck = true;
    }
    if (autoText === 'false' || autoText === '0') {
      RuntimeConfig.autoHealthCheck = false;
    }

    const localValue = parameters[RUNTIME_MOCK_DATA_WANT_KEY];
    const localText = `${localValue}`;
    if (localText === 'false' || localText === '0') {
      RuntimeConfig.mockDataMode = false;
    }
    if (localText === 'true' || localText === '1') {
      RuntimeConfig.mockDataMode = true;
    }
  }

  static getDefaultBackendBaseUrl(): string {
    return RuntimeConfig.backendBaseUrl;
  }

  static getMockBackendBaseUrl(): string {
    return DEFAULT_BACKEND_BASE_URL;
  }

  static isPlaceholderBackendBaseUrl(url: string): boolean {
    const normalized = url.trim().toLowerCase();
    return normalized.length === 0 ||
      normalized === DEFAULT_BACKEND_BASE_URL ||
      normalized.indexOf(PLACEHOLDER_BACKEND_HOST) >= 0;
  }

  static isMockOnlyRuntimeUrl(url: string): boolean {
    return url.startsWith(DEFAULT_BACKEND_BASE_URL);
  }

  static getBackendBaseUrlForCurrentMode(): string {
    if (RuntimeConfig.mockDataMode) {
      return RuntimeConfig.backendBaseUrl;
    }
    if (RuntimeConfig.isPlaceholderBackendBaseUrl(RuntimeConfig.backendBaseUrl)) {
      throw new Error('Live backend mode requires a non-placeholder backendBaseUrl. api.example.com is mock-only.');
    }
    return RuntimeConfig.backendBaseUrl;
  }

  static isLiveBackendModeReady(): boolean {
    return !RuntimeConfig.mockDataMode && !RuntimeConfig.isPlaceholderBackendBaseUrl(RuntimeConfig.backendBaseUrl);
  }

  static shouldAutoHealthCheck(): boolean {
    return RuntimeConfig.autoHealthCheck;
  }

  static shouldUseMockData(): boolean {
    return RuntimeConfig.mockDataMode;
  }
}
