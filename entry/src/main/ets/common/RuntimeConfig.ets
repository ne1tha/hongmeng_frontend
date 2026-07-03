// RuntimeConfig.ets — runtime smoke parameters passed by DevEco/hdc launch.
// Values are intentionally limited to non-secret test configuration. Do not pass tokens/cookies here.

export const RUNTIME_BACKEND_URL_WANT_KEY = 'backendBaseUrl';
export const RUNTIME_AUTO_HEALTH_WANT_KEY = 'autoHealthCheck';
export const RUNTIME_MOCK_DATA_WANT_KEY = 'mockDataMode';
const DEFAULT_BACKEND_BASE_URL = 'https://api.example.com';

export class RuntimeConfig {
  private static backendBaseUrl: string = DEFAULT_BACKEND_BASE_URL;
  private static autoHealthCheck: boolean = false;
  private static mockDataMode: boolean = true;

  static applyWantParameters(parameters: Record<string, Object> | undefined): void {
    if (!parameters) {
      return;
    }

    const backendValue = parameters[RUNTIME_BACKEND_URL_WANT_KEY];
    if (typeof backendValue === 'string' && backendValue.length > 0) {
      RuntimeConfig.backendBaseUrl = backendValue;
    }

    const autoValue = parameters[RUNTIME_AUTO_HEALTH_WANT_KEY];
    const autoText = `${autoValue}`;
    if (autoText === 'true' || autoText === '1') {
      RuntimeConfig.autoHealthCheck = true;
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

  static shouldAutoHealthCheck(): boolean {
    return RuntimeConfig.autoHealthCheck;
  }

  static shouldUseMockData(): boolean {
    return RuntimeConfig.mockDataMode;
  }
}
