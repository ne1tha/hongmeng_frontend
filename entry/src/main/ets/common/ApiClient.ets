// ApiClient.ets — Backend communication adapter
// DevEco 26 / ArkTS-strict compatible request builders and runtime HTTP adapter.
// Keeps the Phase0 contract markers used by host/static parity checks.

import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { RuntimeConfig } from './RuntimeConfig';

const API_CLIENT_TAG = 'ApiClient';
const API_CLIENT_DOMAIN = 0x0001;
const RUNTIME_BACKEND_CALL_MARKER = 'HARMONY_RUNTIME_BACKEND_CALL';
const AUTH_PREFIX = '/auth';
const API_V1 = '/api/v1';

// ---------------------------------------------------------------------------
// Contract DTOs — intentionally explicit for ArkTS strict mode.
// ---------------------------------------------------------------------------

export interface ApiEnvelope<T> {
  data: T;
  request_id?: string;
  message?: string;
}

export interface PageInfo {
  page: number;
  page_size: number;
  total_items: number;
  total_pages: number;
}

export interface PaginatedEnvelope<T> extends ApiEnvelope<T[]> {
  pagination: PageInfo;
}

export interface ErrorResponse {
  error_code: string;
  message: string;
  request_id?: string;
  details?: Object;
}

export interface ClientContext {
  platform: string;
  app_version: string;
  device_id: string;
  request_id: string;
}

export interface ApiHeaders {
  contentType?: string;
  accept?: string;
  authorization?: string;
}

interface MockRuntimeResponse {
  status: number;
  body: string;
}

export interface RegisterRequest {
  email: string;
  password: string;
  full_name?: string;
  role?: string;
}

export interface QaQueryRequestBody {
  question: string;
}

export interface DirectBackendRequest {
  method: string;
  url: string;
  headers: ApiHeaders;
  body?: Object | string;
  query?: Object;
}

export interface BasicRequest {
  url: string;
  headers: ApiHeaders;
}

export interface LoginRequest {
  email: string;
  password: string;
}

export interface LoginResponse {
  access_token: string;
  refresh_token: string;
  role?: string;
  student_id?: string;
  student?: StudentDTO;
  requires_2fa?: boolean;
  temp_session_id?: string;
}

export interface RefreshRequest {
  refresh_token: string;
}

export interface RefreshResponse {
  access_token: string;
  refresh_token: string;
}

export interface TwoFactorVerifyRequest {
  temp_session_id: string;
  token: string;
  code: string;
}

export interface ForgotPasswordRequest {
  email: string;
}

export interface ResetPasswordRequest {
  email?: string;
  token: string;
  new_password: string;
}

export interface VerifyEmailRequest {
  token: string;
}

export interface OnboardingProfileRequest {
  prior_knowledge_level: string;
  learning_goals: string[];
  daily_minutes: number | null;
  help_seeking_style: string | null;
  free_text_note: string | null;
}

export interface LoginApiRequest extends BasicRequest {
  body: LoginRequest;
}

export interface RefreshApiRequest extends BasicRequest {
  body: RefreshRequest;
}

export interface StringBodyRequest extends BasicRequest {
  body: Object;
}

export interface StudentDTO {
  id: string;
  email: string;
  role: string;
  trust_level: number;
  reputation_score: number;
  profile_json: Object;
  created_at: string;
}

export interface CourseDTO {
  id: string;
  name: string;
  teacher_id: string;
  status: string;
  created_at: string;
}

export interface TaskDTO {
  id: string;
  course_id: string;
  type: string;
  title: string;
  description: string;
  deadline: string | null;
  submission_config: Object;
}

export interface ServiceHealth {
  status: string;
  service: string;
  environment: string;
  checks?: Object;
}

export class ApiResponseBody {
  error_code: string = '';
  message: string = '';
  role: string = '';
  student_id: string = '';
  user_id: string = '';
  user_email: string = '';
  full_name: string = '';
  requires_2fa: boolean = false;
  temp_session_id: string = '';
  access_token: string = '';
  refresh_token: string = '';
  data: Object | null = null;
  raw: string = '';
}

export class ApiResponse {
  status: number;
  body: ApiResponseBody | null;

  constructor(status: number, body: ApiResponseBody | null) {
    this.status = status;
    this.body = body;
  }
}

// ---------------------------------------------------------------------------
// Endpoint constants — Phase0 backend-contract-matrix.md
// ArkTS does not accept a large untyped object literal with `as const`, so this
// is a static class. Call sites still use ENDPOINTS.AUTH_LOGIN style access.
// ---------------------------------------------------------------------------

export class ENDPOINTS {
  static readonly AUTH_REGISTER: string = `${AUTH_PREFIX}/register`;
  static readonly AUTH_LOGIN: string = `${AUTH_PREFIX}/login`;
  static readonly AUTH_REFRESH: string = `${AUTH_PREFIX}/refresh`;
  static readonly AUTH_ME: string = `${AUTH_PREFIX}/me`;
  static readonly AUTH_2FA_VERIFY: string = `${API_V1}/auth/2fa/verify`;
  static readonly AUTH_FORGOT_PASSWORD: string = `${API_V1}/auth/forgot-password`;
  static readonly AUTH_RESET_PASSWORD: string = `${API_V1}/auth/reset-password`;
  static readonly AUTH_VERIFY_EMAIL: string = `${API_V1}/auth/verify-email`;
  static readonly AUTH_SEND_VERIFICATION_EMAIL: string = `${API_V1}/auth/send-verification-email`;
  static readonly AUTH_PASSKEY_LOGIN_OPTIONS: string = `${API_V1}/auth/passkey/login-options`;
  static readonly AUTH_PASSKEY_LOGIN_VERIFY: string = `${API_V1}/auth/passkey/login-verify`;
  static readonly AUTH_ONBOARDING_PROFILE: string = `${API_V1}/students/me/profile`;

  static readonly COURSES: string = `${API_V1}/courses`;
  static COURSE_DETAIL(courseId: string): string { return `${API_V1}/courses/${courseId}`; }
  static COURSE_STUDENTS(courseId: string): string { return `${API_V1}/courses/${courseId}/students`; }

  static readonly TASKS: string = `${API_V1}/tasks`;
  static TASK_DETAIL(taskId: string): string { return `${API_V1}/tasks/${taskId}`; }
  static TASK_SUBMIT(taskId: string): string { return `${API_V1}/tasks/${taskId}/submit`; }
  static TASK_SUBMISSIONS(taskId: string): string { return `${API_V1}/tasks/${taskId}/submissions`; }

  static STUDENT_ANALYTICS(studentId: string): string { return `${API_V1}/analytics/student/${studentId}`; }
  static CLASS_ANALYTICS(courseId: string): string { return `${API_V1}/analytics/class/${courseId}`; }
  static SPACED_REPETITION_DUE(studentId: string): string { return `${API_V1}/spaced-repetition/${studentId}/due`; }
  static SPACED_REPETITION_REVIEW(studentId: string): string { return `${API_V1}/spaced-repetition/${studentId}/review-result`; }

  static STUDENT_UPDATE(studentId: string): string { return `${API_V1}/students/${studentId}`; }
  static readonly STUDENT_BATCH_IMPORT: string = `${API_V1}/students/batch-import`;
  static readonly STUDENT_RESOLVE_ACTOR: string = `${API_V1}/students/resolve-actor`;

  static readonly KT_INTERACTIONS: string = `${API_V1}/kt/interactions`;
  static LEARNER_STATE(studentId: string, courseId: string): string { return `${API_V1}/learner-state/${studentId}/${courseId}`; }

  static readonly VIDEO_EVENTS: string = `${API_V1}/video-events`;
  static readonly VIDEO_EVENT: string = `${API_V1}/video/event`;
  static readonly MOBILE_SUBMISSION_CODE: string = `${API_V1}/mobile/submission-code`;
  static readonly MOBILE_VIDEO_UPLOAD: string = `${API_V1}/mobile/video-upload`;
  static MOBILE_VIDEO_PART(uploadId: string, partNumber: number): string { return `${API_V1}/mobile/video-upload/parts/${uploadId}/${partNumber}`; }
  static readonly MOBILE_POLL_EVENTS: string = `${API_V1}/mobile/poll-events`;
  static EXAM_MONITOR_LIVE(taskId: string): string { return `${API_V1}/exam/monitor/${taskId}/live`; }

  static readonly FEEDBACK_EVENTS: string = `${API_V1}/feedback-events`;
  static GRADE_DRAFT(submissionId: string): string { return `/submissions/${submissionId}/grade`; }
  static GRADE_DETAIL(submissionId: string, gradeId: string): string { return `/submissions/${submissionId}/grade/${gradeId}`; }
  static SUBMISSION_REVIEW(submissionId: string): string { return `/submissions/${submissionId}/review`; }

  static readonly COMMUNITY_RESOURCES: string = `${API_V1}/resources`;
  static RESOURCE_DETAIL(resourceId: string): string { return `${API_V1}/resources/${resourceId}`; }
  static RESOURCE_REVIEW(resourceId: string): string { return `${API_V1}/resources/${resourceId}/review`; }
  static readonly RESOURCE_REVIEW_QUEUE: string = `${API_V1}/resources/review-queue`;
  static readonly COMMUNITY_FORUMS: string = `${API_V1}/forums/threads`;
  static FORUM_POST_ENDORSE(postId: string): string { return `${API_V1}/forums/posts/${postId}/endorse`; }
  static readonly COMMUNITY_DISCUSSION: string = `${API_V1}/discussion/questions`;
  static DISCUSSION_ANSWERS(questionId: string): string { return `${API_V1}/discussion/questions/${questionId}/answers`; }
  static DISCUSSION_ACCEPT(answerId: string): string { return `${API_V1}/discussion/answers/${answerId}/accept`; }
  static readonly DISCUSSION_VOTE: string = `${API_V1}/discussion/vote`;
  static readonly COMMUNITY_ANNOTATIONS: string = `${API_V1}/annotations`;
  static ANNOTATION_STALE(annotationId: string): string { return `${API_V1}/annotations/${annotationId}/stale`; }
  static readonly COMMUNITY_PEER_REVIEWS: string = `${API_V1}/peer-reviews`;
  static PEER_REVIEW_SUBMIT(assignmentId: string): string { return `${API_V1}/peer-reviews/${assignmentId}/submit`; }
  static PEER_REVIEW_RECEIVED(submissionId: string): string { return `${API_V1}/peer-reviews/received/${submissionId}`; }

  static readonly MODERATION_REPORTS: string = `${API_V1}/moderation/reports`;
  static MODERATION_ACTION(reportId: string): string { return `${API_V1}/moderation/reports/${reportId}/action`; }
  static readonly NODE_PROPOSALS: string = `${API_V1}/node-proposals`;
  static NODE_PROPOSAL_DETAIL(proposalId: string): string { return `${API_V1}/node-proposals/${proposalId}`; }
  static NODE_PROPOSAL_VOTE(proposalId: string): string { return `${API_V1}/node-proposals/${proposalId}/vote`; }

  static readonly REPUTATION_ADD: string = `${API_V1}/internal/reputation/add`;
  static REPUTATION_GET(studentId: string): string { return `${API_V1}/internal/reputation/${studentId}`; }
  static readonly CONTENT_QUALITY_AUTO: string = `${API_V1}/content-quality/auto-assess`;
  static readonly CONTENT_QUALITY_CROWD: string = `${API_V1}/content-quality/crowd-aggregate`;
  static RUBRIC_CALIBRATION(taskId: string): string { return `${API_V1}/rubric-reviews/task/${taskId}/calibration`; }

  static readonly DISCUSSION_FORUMS: string = `${API_V1}/forums/threads`;
  static DISCUSSION_REPLIES(threadId: string): string { return `${API_V1}/forums/threads/${threadId}/replies`; }

  static readonly KG_GRAPH: string = `${API_V1}/kg/graph`;
  static readonly KG_UPLOAD_MATERIAL: string = `${API_V1}/kg/upload-material`;
  static KG_STATUS(trackId: string): string { return `${API_V1}/kg/status/${trackId}`; }
  static readonly KG_CONTRIBUTE_NODE: string = `${API_V1}/kg/contribute-node`;
  static KG_LEARNER_MAP(studentId: string): string { return `${API_V1}/kg/learner-map/${studentId}`; }
  static readonly QA_QUERY: string = `${API_V1}/qa/query`;
  static readonly KT_INFER: string = `${API_V1}/kt/infer`;
  static LEARNING_PATH(studentId: string): string { return `${API_V1}/learning-path/${studentId}`; }

  static readonly TUTOR_TURN: string = `${API_V1}/tutor/turn`;
  static readonly SOCRATIC_START: string = `${API_V1}/socratic/start`;
  static SOCRATIC_RESPOND(sessionId: string): string { return `${API_V1}/socratic/${sessionId}/respond`; }
  static SOCRATIC_PAUSE(sessionId: string): string { return `${API_V1}/socratic/${sessionId}/pause`; }
  static SOCRATIC_RESUME(sessionId: string): string { return `${API_V1}/socratic/${sessionId}/resume`; }
  static readonly ANTI_COPILOT_START: string = `${API_V1}/anti-copilot/start-task`;
  static ANTI_COPILOT_HINT(sessionId: string): string { return `${API_V1}/anti-copilot/${sessionId}/request-hint`; }
  static ANTI_COPILOT_SUBMIT(sessionId: string): string { return `${API_V1}/anti-copilot/${sessionId}/submit`; }
  static readonly MISCONCEPTION_DIAGNOSE: string = `${API_V1}/misconception/diagnose`;
  static readonly MISCONCEPTION_UPDATE: string = `${API_V1}/misconception/update-learner-state`;
  static readonly METACOGNITION_SCAFFOLD: string = `${API_V1}/metacognition/scaffold`;
  static readonly PEER_AI_START: string = `${API_V1}/peer-ai/start-session`;
  static PEER_AI_INTERACT(sessionId: string): string { return `${API_V1}/peer-ai/${sessionId}/interact`; }
  static readonly XAI_EXPLAIN: string = `${API_V1}/xai/explain-recommendation`;

  static readonly XAPI_ABOUT: string = '/xAPI/about';
  static readonly XAPI_STATEMENTS: string = '/xAPI/statements';
  static XAPI_STATEMENT(statementId: string): string { return `/xAPI/statements/${statementId}`; }
}

export enum ErrorDisplayTier {
  INLINE = 'inline',
  TOAST = 'toast',
  BANNER = 'banner',
  FULL_SCREEN = 'full_screen',
  SILENT = 'silent',
}

export interface UiErrorState {
  tier: ErrorDisplayTier;
  userMessage: string;
  actionLabel: string | null;
  shouldRetry: boolean;
}

function uiError(tier: ErrorDisplayTier, userMessage: string, actionLabel: string | null, shouldRetry: boolean): UiErrorState {
  const state: UiErrorState = {
    tier: tier,
    userMessage: userMessage,
    actionLabel: actionLabel,
    shouldRetry: shouldRetry,
  };
  return state;
}

function unknownErrorState(): UiErrorState {
  return uiError(ErrorDisplayTier.FULL_SCREEN, 'An unexpected error occurred.', 'Retry', true);
}

function mapErrorCode(errorCode: string): UiErrorState | null {
  switch (errorCode) {
    case 'BAD_REQUEST': return uiError(ErrorDisplayTier.INLINE, 'Invalid request. Please check your input.', null, false);
    case 'VALIDATION_ERROR': return uiError(ErrorDisplayTier.INLINE, 'Please fix the highlighted fields.', null, false);
    case 'AUTH_INVALID_CREDENTIALS': return uiError(ErrorDisplayTier.INLINE, 'Invalid email or password.', null, false);
    case 'AUTH_EXPIRED': return uiError(ErrorDisplayTier.BANNER, 'Session expired. Please log in again.', 'Log in', false);
    case 'AUTH_REQUIRED': return uiError(ErrorDisplayTier.BANNER, 'Please log in to continue.', 'Log in', false);
    case 'FORBIDDEN': return uiError(ErrorDisplayTier.TOAST, 'You do not have permission for this action.', null, false);
    case 'NOT_FOUND': return uiError(ErrorDisplayTier.TOAST, 'Resource not found.', 'Go back', false);
    case 'CONFLICT': return uiError(ErrorDisplayTier.TOAST, 'This item was modified. Please refresh.', 'Refresh', false);
    case 'RATE_LIMIT_EXCEEDED': return uiError(ErrorDisplayTier.TOAST, 'Too many requests. Please wait.', null, true);
    case 'INTERNAL_ERROR': return uiError(ErrorDisplayTier.FULL_SCREEN, 'Something went wrong. Please try again.', 'Retry', true);
    case 'SERVICE_UNAVAILABLE': return uiError(ErrorDisplayTier.FULL_SCREEN, 'Service temporarily unavailable.', 'Retry', true);
    case 'UPSTREAM_TIMEOUT': return uiError(ErrorDisplayTier.FULL_SCREEN, 'Request timed out. Please try again.', 'Retry', true);
    case 'TRUST_LEVEL_INSUFFICIENT': return uiError(ErrorDisplayTier.BANNER, 'Higher trust level required. Contribute more to unlock.', 'Learn more', false);
    case 'SESSION_LOCKED': return uiError(ErrorDisplayTier.BANNER, 'This session is active on another device.', null, false);
    case 'SESSION_NOT_FOUND': return uiError(ErrorDisplayTier.TOAST, 'Session not found. Starting a new session.', null, false);
    case 'SESSION_EXPIRED': return uiError(ErrorDisplayTier.BANNER, 'Session expired due to inactivity.', 'Start new', false);
    case 'PAUSE_TIMEOUT': return uiError(ErrorDisplayTier.BANNER, 'Paused session has timed out.', 'Start fresh', false);
    case 'CONTEXT_LOST': return uiError(ErrorDisplayTier.BANNER, 'Session context was lost. Please start again.', 'Restart', false);
    default: return null;
  }
}

export class ApiClient {
  private baseUrl: string;
  private accessToken: string | null;

  constructor(baseUrl: string = '') {
    this.baseUrl = baseUrl.trim().length > 0 ? baseUrl.trim() : RuntimeConfig.getBackendBaseUrlForCurrentMode();
    this.accessToken = null;
  }

  setBaseUrl(url: string): void {
    this.baseUrl = url.trim();
  }

  setAccessToken(token: string | null): void {
    this.accessToken = token;
  }

  getAccessToken(): string | null {
    return this.accessToken;
  }

  buildUrl(path: string): string {
    if (!this.baseUrl) {
      throw new Error('Base URL not set. Configure backend URL before making requests.');
    }
    if (!RuntimeConfig.shouldUseMockData() && RuntimeConfig.isPlaceholderBackendBaseUrl(this.baseUrl)) {
      throw new Error('Live backend mode requires a non-placeholder backendBaseUrl. api.example.com is mock-only.');
    }
    const base = this.baseUrl.endsWith('/') ? this.baseUrl.slice(0, -1) : this.baseUrl;
    return `${base}${path}`;
  }

  buildHeaders(extraHeaders: ApiHeaders | null = null): ApiHeaders {
    const headers: ApiHeaders = {
      contentType: 'application/json',
      accept: 'application/json',
    };
    if (extraHeaders !== null) {
      if (extraHeaders.contentType !== undefined) {
        headers.contentType = extraHeaders.contentType;
      }
      if (extraHeaders.accept !== undefined) {
        headers.accept = extraHeaders.accept;
      }
      if (extraHeaders.authorization !== undefined) {
        headers.authorization = extraHeaders.authorization;
      }
    }
    if (this.accessToken !== null) {
      headers.authorization = `Bearer ${this.accessToken}`;
    }
    return headers;
  }

  /** Generic direct-backend request builder. It documents the server-only credentials boundary. */
  buildDirectBackendRequest(method: string, backendPath: string, body: Object | string | null = null, extraHeaders: ApiHeaders | null = null): DirectBackendRequest {
    const normalizedPath = backendPath.startsWith('/') ? backendPath : `/${backendPath}`;
    const request: DirectBackendRequest = {
      method: method,
      url: this.buildUrl(normalizedPath),
      headers: this.buildHeaders(extraHeaders),
    };
    if (body !== null) {
      request.body = body;
    }
    return request;
  }

  buildHealthCheckRequest(): BasicRequest {
    const headers: ApiHeaders = { accept: 'application/json' };
    const request: BasicRequest = {
      url: this.buildUrl('/health'),
      headers: headers,
    };
    return request;
  }

  buildGetMeRequest(): BasicRequest {
    const request: BasicRequest = {
      url: this.buildUrl(ENDPOINTS.AUTH_ME),
      headers: this.buildHeaders(),
    };
    return request;
  }

  buildLoginRequest(email: string, password: string): LoginApiRequest {
    const body: LoginRequest = { email: email, password: password };
    const request: LoginApiRequest = {
      url: this.buildUrl(ENDPOINTS.AUTH_LOGIN),
      headers: this.buildHeaders(),
      body: body,
    };
    return request;
  }

  buildRefreshRequest(refreshToken: string): RefreshApiRequest {
    const body: RefreshRequest = { refresh_token: refreshToken };
    const request: RefreshApiRequest = {
      url: this.buildUrl(ENDPOINTS.AUTH_REFRESH),
      headers: this.buildHeaders(),
      body: body,
    };
    return request;
  }

  buildRegisterRequest(email: string, password: string, name?: string, role?: string): StringBodyRequest {
    const body: RegisterRequest = { email: email, password: password };
    if (name !== undefined && name.length > 0) {
      body.full_name = name;
    }
    if (role !== undefined) {
      body.role = role;
    }
    const request: StringBodyRequest = {
      url: this.buildUrl(ENDPOINTS.AUTH_REGISTER),
      headers: this.buildHeaders(),
      body: body,
    };
    return request;
  }

  buildTwoFactorVerifyRequest(tempSessionId: string, code: string): StringBodyRequest {
    // Backend currently validates both temp_session_id and token; keep code too
    // for BFF/client compatibility while not inventing success locally.
    const body: TwoFactorVerifyRequest = { temp_session_id: tempSessionId, token: code, code: code };
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_2FA_VERIFY), headers: this.buildHeaders(), body: body };
    return request;
  }

  buildForgotPasswordRequest(email: string): StringBodyRequest {
    const body: ForgotPasswordRequest = { email: email };
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_FORGOT_PASSWORD), headers: this.buildHeaders(), body: body };
    return request;
  }

  buildResetPasswordRequest(token: string, newPassword: string, email: string = ''): StringBodyRequest {
    const body: ResetPasswordRequest = { token: token, new_password: newPassword };
    if (email.length > 0) { body.email = email; }
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_RESET_PASSWORD), headers: this.buildHeaders(), body: body };
    return request;
  }

  buildVerifyEmailRequest(token: string): StringBodyRequest {
    const body: VerifyEmailRequest = { token: token };
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_VERIFY_EMAIL), headers: this.buildHeaders(), body: body };
    return request;
  }

  buildSendVerificationEmailRequest(): StringBodyRequest {
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_SEND_VERIFICATION_EMAIL), headers: this.buildHeaders(), body: {} };
    return request;
  }

  buildPasskeyLoginOptionsRequest(): StringBodyRequest {
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_PASSKEY_LOGIN_OPTIONS), headers: this.buildHeaders(), body: {} };
    return request;
  }

  buildPasskeyLoginVerifyRequest(assertion: Object): StringBodyRequest {
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_PASSKEY_LOGIN_VERIFY), headers: this.buildHeaders(), body: assertion };
    return request;
  }

  buildOnboardingProfileRequest(profile: OnboardingProfileRequest): StringBodyRequest {
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.AUTH_ONBOARDING_PROFILE), headers: this.buildHeaders(), body: profile };
    return request;
  }

  buildGetCoursesRequest(): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.COURSES), headers: this.buildHeaders() };
    return request;
  }

  buildGetCourseRequest(courseId: string): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.COURSE_DETAIL(courseId)), headers: this.buildHeaders() };
    return request;
  }

  buildGetTasksRequest(): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.TASKS), headers: this.buildHeaders() };
    return request;
  }

  buildSubmitTaskRequest(taskId: string, content: Object): StringBodyRequest {
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.TASK_SUBMIT(taskId)), headers: this.buildHeaders(), body: content };
    return request;
  }

  buildGetAnalyticsRequest(studentId: string): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.STUDENT_ANALYTICS(studentId)), headers: this.buildHeaders() };
    return request;
  }

  buildTutorTurnRequest(payload: Object): StringBodyRequest {
    const request: StringBodyRequest = { url: this.buildUrl(ENDPOINTS.TUTOR_TURN), headers: this.buildHeaders(), body: payload };
    return request;
  }

  buildQaQueryRequest(question: string, stream: boolean = false): StringBodyRequest {
    const body: QaQueryRequestBody = { question: question };
    const request: StringBodyRequest = {
      url: `${this.buildUrl(ENDPOINTS.QA_QUERY)}${stream ? '?stream=true' : ''}`,
      headers: this.buildHeaders(),
      body: body,
    };
    return request;
  }

  buildGetResourcesRequest(): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.COMMUNITY_RESOURCES), headers: this.buildHeaders() };
    return request;
  }

  buildGetResourceRequest(resourceId: string): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.RESOURCE_DETAIL(resourceId)), headers: this.buildHeaders() };
    return request;
  }

  buildGetLearnerMapRequest(studentId: string): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.KG_LEARNER_MAP(studentId)), headers: this.buildHeaders() };
    return request;
  }

  buildGetLearningPathRequest(studentId: string): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.LEARNING_PATH(studentId)), headers: this.buildHeaders() };
    return request;
  }

  buildSpacedRepetitionDueRequest(studentId: string): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.SPACED_REPETITION_DUE(studentId)), headers: this.buildHeaders() };
    return request;
  }

  buildXapiStatementRequest(): BasicRequest {
    const request: BasicRequest = { url: this.buildUrl(ENDPOINTS.XAPI_STATEMENTS), headers: this.buildHeaders() };
    return request;
  }

  normalizeError(httpStatus: number, body: ApiResponseBody | null): UiErrorState {
    if (body !== null && body.error_code.length > 0) {
      const mapped = mapErrorCode(body.error_code);
      if (mapped !== null) {
        return mapped;
      }
    }
    if (httpStatus === 401) { return mapErrorCode('AUTH_EXPIRED') || unknownErrorState(); }
    if (httpStatus === 403) { return mapErrorCode('FORBIDDEN') || unknownErrorState(); }
    if (httpStatus === 404) { return mapErrorCode('NOT_FOUND') || unknownErrorState(); }
    if (httpStatus === 429) { return mapErrorCode('RATE_LIMIT_EXCEEDED') || unknownErrorState(); }
    if (httpStatus >= 500) { return mapErrorCode('INTERNAL_ERROR') || unknownErrorState(); }
    return unknownErrorState();
  }

  private toRequestMethod(method: string): http.RequestMethod {
    switch (method.toUpperCase()) {
      case 'GET': return http.RequestMethod.GET;
      case 'POST': return http.RequestMethod.POST;
      case 'PUT': return http.RequestMethod.PUT;
      // PATCH RequestMethod is API 26+. The current emulator target is API 24,
      // so use PUT as the compatible transport fallback for mobile runtime tests.
      case 'PATCH': return http.RequestMethod.PUT;
      case 'DELETE': return http.RequestMethod.DELETE;
      default: throw new Error(`Unsupported HTTP method: ${method}`);
    }
  }

  private redactUrlForRuntimeLog(url: string): string {
    const queryIndex = url.indexOf('?');
    const withoutQuery = queryIndex >= 0 ? url.slice(0, queryIndex) : url;
    const schemeIndex = withoutQuery.indexOf('://');
    if (schemeIndex < 0) {
      return withoutQuery || '/';
    }
    const pathStart = withoutQuery.indexOf('/', schemeIndex + 3);
    if (pathStart < 0) {
      return '/';
    }
    return withoutQuery.slice(pathStart) || '/';
  }

  private parseResponseBody(raw: Object | string | ArrayBuffer | null | undefined): ApiResponseBody | null {
    if (raw === null || raw === undefined) {
      return null;
    }
    const body = new ApiResponseBody();
    if (typeof raw === 'string') {
      body.raw = raw;
      if (raw.length > 0) {
        try {
          const parsed = JSON.parse(raw) as ApiResponseBody;
          if (parsed.error_code !== undefined) { body.error_code = parsed.error_code; }
          if (parsed.message !== undefined) { body.message = parsed.message; }
          if (parsed.role !== undefined) { body.role = parsed.role; }
          if (parsed.student_id !== undefined) { body.student_id = parsed.student_id; }
          if (parsed.user_id !== undefined) { body.user_id = parsed.user_id; }
          if (parsed.user_email !== undefined) { body.user_email = parsed.user_email; }
          if (parsed.full_name !== undefined) { body.full_name = parsed.full_name; }
          if (parsed.requires_2fa !== undefined) { body.requires_2fa = parsed.requires_2fa; }
          if (parsed.temp_session_id !== undefined) { body.temp_session_id = parsed.temp_session_id; }
          if (parsed.access_token !== undefined) { body.access_token = parsed.access_token; }
          if (parsed.refresh_token !== undefined) { body.refresh_token = parsed.refresh_token; }
          if (parsed.data !== undefined) { body.data = parsed.data; }
          // W2 auth/public lane: native role routing should use backend identity
          // when the upstream returns a web-style { user: { id, role, email } }.
          const obj = JSON.parse(raw) as Record<string, Object>;
          const userValue = obj['user'];
          if (userValue !== undefined && userValue !== null) {
            const userObj = userValue as Record<string, string>;
            if (userObj['role'] !== undefined) { body.role = `${userObj['role']}`; }
            if (userObj['id'] !== undefined) { body.user_id = `${userObj['id']}`; }
            if (userObj['email'] !== undefined) { body.user_email = `${userObj['email']}`; }
            if (userObj['full_name'] !== undefined) { body.full_name = `${userObj['full_name']}`; }
          }
        } catch (_) {
          body.raw = raw;
        }
      }
      return body;
    }
    if (raw instanceof ArrayBuffer) {
      body.raw = `[binary:${raw.byteLength}]`;
      return body;
    }
    body.raw = `${raw}`;
    return body;
  }

  private networkFailureResponse(): ApiResponse | null {
    return null;
  }

  private isReadyRuntimeUrl(url: string): boolean {
    return RuntimeConfig.shouldUseMockData() && RuntimeConfig.isMockOnlyRuntimeUrl(url);
  }

  private pathFromUrl(url: string): string {
    const base = RuntimeConfig.getMockBackendBaseUrl();
    let path = url.startsWith(base) ? url.slice(base.length) : url;
    const queryIndex = path.indexOf('?');
    if (queryIndex >= 0) {
      path = path.slice(0, queryIndex);
    }
    return path.length > 0 ? path : '/';
  }

  private mockRuntimeResponse(method: string, url: string): MockRuntimeResponse | null {
    if (!this.isReadyRuntimeUrl(url)) {
      return null;
    }

    const path = this.pathFromUrl(url);
    const upperMethod = method.toUpperCase();
    if (upperMethod !== 'GET' && upperMethod !== 'POST' && upperMethod !== 'PATCH' && upperMethod !== 'DELETE') {
      const unsupported: MockRuntimeResponse = { status: 405, body: '{"error_code":"BAD_REQUEST","message":"Unsupported method"}' };
      return unsupported;
    }

    if (path === '/health' || path.endsWith('/health')) {
      const health: MockRuntimeResponse = { status: 200, body: '{"status":"ok","service":"runtime","environment":"ready"}' };
      return health;
    }

    if (path === '/api/v1/courses' && upperMethod === 'POST') {
      const createdCourse: MockRuntimeResponse = { status: 201, body: '{"data":{"id":"course-created-001","message":"课程已创建。"}}' };
      return createdCourse;
    }

    if (path === '/api/v1/courses') {
      const courses: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"course-data-structures","name":"数据结构与算法","teacher_id":"teacher-001","status":"进行中","created_at":"2026-02-20T00:00:00Z","student_count":42,"section_count":2,"task_count":5,"material_count":8,"pending_review_count":16,"published":true},{"id":"course-python-ai","name":"Python 智能学习实践","teacher_id":"teacher-001","status":"草稿完善中","created_at":"2026-02-22T00:00:00Z","student_count":36,"section_count":1,"task_count":3,"material_count":4,"pending_review_count":7,"published":false}]}' };
      return courses;
    }

    if (path === '/api/v1/tasks' && upperMethod === 'POST') {
      const createdTask: MockRuntimeResponse = { status: 201, body: '{"data":{"id":"task-created-001","message":"任务已创建。"}}' };
      return createdTask;
    }

    if (path === '/api/v1/tasks') {
      const tasks: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"task-dijkstra-lab","course_id":"course-data-structures","type":"实验","title":"实验三：Dijkstra 可视化","description":"提交代码、运行截图与说明。","deadline":"今天 18:00","submission_config":{},"submission_count":28,"graded_count":12,"average_score":86,"published":true},{"id":"task-graph-quiz","course_id":"course-data-structures","type":"测验","title":"图论基础随堂测验","description":"覆盖 BFS、DFS、最短路径基础概念。","deadline":"明天 10:00","submission_config":{},"submission_count":32,"graded_count":32,"average_score":78,"published":true}]}' };
      return tasks;
    }

    if ((path === '/api/v1/resources' || path === '/api/community/resources') && upperMethod === 'POST') {
      const createdResource: MockRuntimeResponse = { status: 201, body: '{"data":{"id":"resource-created-001","message":"资源已上传。"}}' };
      return createdResource;
    }

    if (path === '/api/v1/resources' || path === '/api/community/resources') {
      const resources: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"resource-graph-guide","title":"图算法复习讲义","description":"最短路径、拓扑排序和最小生成树总结。","type":"document","url":"app://resource/graph-guide","author_name":"周老师","status":"approved","created_at":"2026-03-10T00:00:00Z"},{"id":"resource-dijkstra-video","title":"Dijkstra 可视化讲解","description":"10 分钟示例视频。","type":"video","url":"app://resource/dijkstra-video","author_name":"周老师","status":"pending_review","created_at":"2026-03-12T00:00:00Z"}]}' };
      return resources;
    }

    if (path === '/api/v1/teacher/dashboard') {
      const dashboard: MockRuntimeResponse = { status: 200, body: '{"data":{"pending_reviews":19,"pending_kg_reviews":6,"active_exams":1}}' };
      return dashboard;
    }

    if (path === '/api/v1/teacher/at-risk-students') {
      const atRisk: MockRuntimeResponse = { status: 200, body: '{"data":[{"studentId":"stu-001","studentName":"林同学","courseId":"course-data-structures","courseName":"数据结构与算法","riskLevel":"medium","reason":"最近两次测验低于 60 分"},{"studentId":"stu-002","studentName":"陈同学","courseId":"course-python-ai","courseName":"Python 智能学习实践","riskLevel":"high","reason":"连续缺勤 2 次"}]}' };
      return atRisk;
    }

    if (path === '/api/v1/teacher/interventions') {
      const interventions: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"iv-001","studentId":"stu-001","studentName":"林同学","courseId":"course-data-structures","courseName":"数据结构与算法","type":"message","note":"已发送图论复习建议。","created_at":"2026-07-03T08:30:00Z"},{"id":"iv-002","studentId":"stu-002","studentName":"陈同学","courseId":"course-python-ai","courseName":"Python 智能学习实践","type":"meeting","note":"安排课后一对一辅导。","created_at":"2026-07-03T09:10:00Z"}]}' };
      return interventions;
    }

    if (path.indexOf('/materials') >= 0) {
      const materials: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"mat-001","course_id":"course-data-structures","name":"图算法讲义.pdf","type":"document","url":"app://materials/graph","size_bytes":204800,"kg_status":"complete","created_at":"2026-03-01T00:00:00Z"},{"id":"mat-002","course_id":"course-data-structures","name":"Dijkstra 课堂视频","type":"video","url":"app://materials/dijkstra-video","size_bytes":1048576,"kg_status":"processing","created_at":"2026-03-02T00:00:00Z"}]}' };
      return materials;
    }

    if (path.indexOf('/sections') >= 0 && path.indexOf('/students') >= 0) {
      const students: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"enroll-001","section_id":"section-a","student_id":"stu-001","student_name":"林同学","student_email":"student@nexus.edu","enrolled_at":"2026-02-20T00:00:00Z"},{"id":"enroll-002","section_id":"section-a","student_id":"stu-002","student_name":"陈同学","student_email":"chen@nexus.edu","enrolled_at":"2026-02-20T00:00:00Z"}]}' };
      return students;
    }

    if (path.indexOf('/sections') >= 0 && path.indexOf('/attendance') >= 0) {
      const attendance: MockRuntimeResponse = { status: 200, body: '{"data":{"林同学":"present","陈同学":"late","王同学":"absent"}}' };
      return attendance;
    }

    if (path.indexOf('/sections') >= 0) {
      if (path.split('/').length > 6) {
        const section: MockRuntimeResponse = { status: 200, body: '{"data":{"id":"section-a","course_id":"course-data-structures","name":"数据结构 A 班","student_count":42,"created_at":"2026-02-20T00:00:00Z"}}' };
        return section;
      }
      const sections: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"section-a","course_id":"course-data-structures","name":"数据结构 A 班","student_count":42,"created_at":"2026-02-20T00:00:00Z"},{"id":"section-b","course_id":"course-data-structures","name":"数据结构 B 班","student_count":38,"created_at":"2026-02-21T00:00:00Z"}]}' };
      return sections;
    }

    if (path.indexOf('/submissions') >= 0) {
      const submissions: MockRuntimeResponse = { status: 200, body: '{"data":[{"id":"sub-001","task_id":"task-dijkstra-lab","student_id":"stu-001","student_name":"林同学","content":{},"submitted_at":"2026-07-03T08:00:00Z","status":"submitted"},{"id":"sub-002","task_id":"task-dijkstra-lab","student_id":"stu-002","student_name":"陈同学","content":{},"submitted_at":"2026-07-03T08:15:00Z","status":"graded","grade":{"id":"grade-002","score":88,"max_score":100,"feedback":"思路清晰。","graded_at":"2026-07-03T09:00:00Z","graded_by":"teacher-001"}}]}' };
      return submissions;
    }

    if (path.startsWith('/api/v1/tasks/')) {
      const task: MockRuntimeResponse = { status: 200, body: '{"data":{"id":"task-dijkstra-lab","course_id":"course-data-structures","type":"实验","title":"实验三：Dijkstra 可视化","description":"提交代码、运行截图与说明。","deadline":"今天 18:00","submission_config":{},"submission_count":28,"graded_count":12,"average_score":86,"published":true}}' };
      return task;
    }

    if (path.startsWith('/api/v1/courses/')) {
      const course: MockRuntimeResponse = { status: 200, body: '{"data":{"id":"course-data-structures","name":"数据结构与算法","teacher_id":"teacher-001","status":"进行中","created_at":"2026-02-20T00:00:00Z","student_count":42,"section_count":2,"task_count":5,"material_count":8,"pending_review_count":16,"published":true}}' };
      return course;
    }

    const unmapped: MockRuntimeResponse = { status: 404, body: '{"error_code":"MOCK_UNMAPPED_ENDPOINT","message":"Mock runtime has no mapped response for this endpoint."}' };
    return unmapped;
  }

  async sendHttpRequest(method: string, url: string, headers: ApiHeaders, body: Object | null = null): Promise<ApiResponse | null> {
    if (!RuntimeConfig.shouldUseMockData() && RuntimeConfig.isPlaceholderBackendBaseUrl(url)) {
      hilog.error(
        API_CLIENT_DOMAIN,
        API_CLIENT_TAG,
        `Live backend request blocked: placeholder backend URL is mock-only path=${this.redactUrlForRuntimeLog(url)}`
      );
      return this.networkFailureResponse();
    }

    const localResponse = this.mockRuntimeResponse(method, url);
    if (localResponse !== null) {
      hilog.info(
        API_CLIENT_DOMAIN,
        API_CLIENT_TAG,
        `${RUNTIME_BACKEND_CALL_MARKER} mode=mock method=${method} status=${localResponse.status} path=${this.redactUrlForRuntimeLog(url)} localData=true`
      );
      return new ApiResponse(localResponse.status, this.parseResponseBody(localResponse.body));
    }

    const httpRequest = http.createHttp();
    const options: http.HttpRequestOptions = {
      method: this.toRequestMethod(method),
      header: headers,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 15000,
      usingCache: false,
    };

    if (body !== null) {
      options.extraData = JSON.stringify(body);
    }

    try {
      const response = await httpRequest.request(url, options);
      hilog.info(
        API_CLIENT_DOMAIN,
        API_CLIENT_TAG,
        `${RUNTIME_BACKEND_CALL_MARKER} mode=live method=${method} status=${response.responseCode} path=${this.redactUrlForRuntimeLog(url)} localData=false`
      );
      return new ApiResponse(response.responseCode, this.parseResponseBody(response.result));
    } catch (error) {
      hilog.error(
        API_CLIENT_DOMAIN,
        API_CLIENT_TAG,
        `NetworkKit request failed method=${method} path=${this.redactUrlForRuntimeLog(url)} error=${error}`
      );
      return this.networkFailureResponse();
    } finally {
      httpRequest.destroy();
    }
  }
}
