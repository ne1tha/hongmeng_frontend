// ErrorMapper.ets — W1 Foundation: Native ErrorMapper integration.
//
// Normalizes errors from API responses, ArkWeb bridge errors, and
// platform-level failures into a single UiErrorState channel.
// W0-ARCH v2 §2 criterion 10: ArkWeb bridge errors are normalized
// into the same native ErrorMapper/UX channel as native API errors;
// WebView-local error UIs are prohibited except as non-final loading placeholders.
//
// Phase A (shape_validated_host_static): Type-level design, host-test validation.

import { ApiResponseBody, ErrorDisplayTier, UiErrorState } from './ApiClient';

export enum ErrorSource {
  API = 'api',
  NETWORK = 'network',
  ARKWEB_BRIDGE = 'arkweb_bridge',
  SECURE_STORE = 'secure_store',
  PLATFORM = 'platform',
  UNKNOWN = 'unknown',
}

export interface ErrorMapperResult {
  source: ErrorSource;
  ui: UiErrorState;
}

function makeUiError(tier: ErrorDisplayTier, userMessage: string, actionLabel: string | null, shouldRetry: boolean): UiErrorState {
  const ui: UiErrorState = {
    tier: tier,
    userMessage: userMessage,
    actionLabel: actionLabel,
    shouldRetry: shouldRetry,
  };
  return ui;
}

function makeResult(source: ErrorSource, ui: UiErrorState): ErrorMapperResult {
  const result: ErrorMapperResult = {
    source: source,
    ui: ui,
  };
  return result;
}

function mapBridgeError(code: string, message: string): UiErrorState {
  switch (code) {
    case 'BRIDGE_LOAD_FAILED':
      return makeUiError(ErrorDisplayTier.FULL_SCREEN, 'Widget failed to load. Please try again.', 'Retry', true);
    case 'BRIDGE_MESSAGE_INVALID':
      return makeUiError(ErrorDisplayTier.TOAST, 'Widget communication error.', null, false);
    case 'BRIDGE_TIMEOUT':
      return makeUiError(ErrorDisplayTier.FULL_SCREEN, 'Widget timed out. Please try again.', 'Retry', true);
    case 'BRIDGE_SECURITY_VIOLATION':
      return makeUiError(ErrorDisplayTier.FULL_SCREEN, 'Widget security check failed.', 'Reload', false);
    default:
      return makeUiError(ErrorDisplayTier.FULL_SCREEN, message || `Widget error (${code}).`, 'Retry', true);
  }
}

export class ErrorMapper {
  private fallbackState: UiErrorState;

  constructor(fallbackState?: UiErrorState) {
    this.fallbackState = fallbackState ?? makeUiError(ErrorDisplayTier.FULL_SCREEN, 'An unexpected error occurred.', 'Retry', true);
  }

  normalizeApiError(
    httpStatus: number,
    body: ApiResponseBody | null,
    apiNormalizer?: (status: number, body: ApiResponseBody | null) => UiErrorState
  ): ErrorMapperResult {
    const ui = apiNormalizer
      ? apiNormalizer(httpStatus, body)
      : this.httpStatusFallback(httpStatus);
    return makeResult(ErrorSource.API, ui);
  }

  normalizeNetworkError(details?: string): ErrorMapperResult {
    const userMessage = details
      ? `Network error: ${details}`
      : 'Unable to connect. Please check your connection.';
    return makeResult(ErrorSource.NETWORK, makeUiError(ErrorDisplayTier.FULL_SCREEN, userMessage, 'Retry', true));
  }

  normalizeArkWebBridgeError(code: string, message: string): ErrorMapperResult {
    return makeResult(ErrorSource.ARKWEB_BRIDGE, mapBridgeError(code, message));
  }

  normalizeSecureStoreError(operation: string, reason: string): ErrorMapperResult {
    return makeResult(
      ErrorSource.SECURE_STORE,
      makeUiError(ErrorDisplayTier.BANNER, `Secure storage ${operation} failed: ${reason}. Please restart the app.`, 'Restart', false)
    );
  }

  normalizePlatformError(component: string, message: string): ErrorMapperResult {
    return makeResult(ErrorSource.PLATFORM, makeUiError(ErrorDisplayTier.FULL_SCREEN, `${component}: ${message}`, 'Retry', true));
  }

  private httpStatusFallback(status: number): UiErrorState {
    if (status === 401) {
      return makeUiError(ErrorDisplayTier.BANNER, 'Session expired.', 'Log in', false);
    }
    if (status === 403) {
      return makeUiError(ErrorDisplayTier.TOAST, 'Access denied.', null, false);
    }
    if (status >= 500) {
      return makeUiError(ErrorDisplayTier.FULL_SCREEN, 'Server error.', 'Retry', true);
    }
    return this.fallbackState;
  }
}
