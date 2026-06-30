// ApiClient.ets — Backend communication adapter
// Phase0 contract-based endpoint definitions and request builders.
//
// This file mirrors Phase0 backend-contract-matrix.md.
// Real HTTP calls require @kit.RemoteCommunicationKit (rcp) or @ohos.net.http.
// Replace SEND_HTTP_REQUEST placeholder with live calls once DevEco SDK is present.

// ---------------------------------------------------------------------------
// Types — mirrors packages/contracts/src/dto.ts ApiEnvelope<T> and ErrorResponse
// ---------------------------------------------------------------------------

export interface ApiEnvelope<T> {
  data: T;
  request_id?: string;
  message?: string;
}

export interface PaginatedEnvelope<T> extends ApiEnvelope<T[]> {
  pagination: PageInfo;
}

export interface PageInfo {
  page: number;
  page_size: number;
  total_items: number;
  total_pages: number;
}

export interface ErrorResponse {
  error_code: string;
  message: string;
  request_id?: string;
  details?: Record<string, Object>;
}

export interface ClientContext {
  platform: 'harmonyos';
  app_version: string;
  device_id: string;
  request_id: string;
}

export interface AuthClaims {
  sub: string;       // UUID
  role: string;      // student | teacher | admin
  course_ids: string[];
  exp?: number;
}

export interface LoginRequest {
  email: string;
  password: string;
}

export interface LoginResponse {
  access_token: string;
  refresh_token: string;
  student: StudentDTO;
}

export interface RefreshRequest {
  refresh_token: string;
}

export interface RefreshResponse {
  access_token: string;
  refresh_token: string;
}

export interface StudentDTO {
  id: string;
  email: string;
  role: string;
  trust_level: number;
  reputation_score: number;
  profile_json: Record<string, Object>;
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
  submission_config: Record<string, Object>;
}

export interface ServiceHealth {
  status: string;
  service: string;
  environment: string;
  checks?: Record<string, string>;
}

// ---------------------------------------------------------------------------
// Endpoint constants — Phase0 backend-contract-matrix.md
// ---------------------------------------------------------------------------

const AUTH_PREFIX = '/auth';
const API_V1 = '/api/v1';

export const ENDPOINTS = {
  // Auth (lms-core)
  AUTH_REGISTER: `${AUTH_PREFIX}/register`,
  AUTH_LOGIN: `${AUTH_PREFIX}/login`,
  AUTH_REFRESH: `${AUTH_PREFIX}/refresh`,

  // Courses (lms-core)
  COURSES: `${API_V1}/courses`,
  COURSE_DETAIL: (courseId: string) => `${API_V1}/courses/${courseId}`,
  COURSE_STUDENTS: (courseId: string) => `${API_V1}/courses/${courseId}/students`,

  // Tasks (lms-core)
  TASKS: `${API_V1}/tasks`,
  TASK_DETAIL: (taskId: string) => `${API_V1}/tasks/${taskId}`,
  TASK_SUBMIT: (taskId: string) => `${API_V1}/tasks/${taskId}/submit`,
  TASK_SUBMISSIONS: (taskId: string) => `${API_V1}/tasks/${taskId}/submissions`,

  // Analytics (lms-core)
  STUDENT_ANALYTICS: (studentId: string) => `${API_V1}/analytics/student/${studentId}`,
  CLASS_ANALYTICS: (courseId: string) => `${API_V1}/analytics/class/${courseId}`,
  SPACED_REPETITION_DUE: (studentId: string) => `${API_V1}/spaced-repetition/${studentId}/due`,
  SPACED_REPETITION_REVIEW: (studentId: string) => `${API_V1}/spaced-repetition/${studentId}/review-result`,

  // Student management (lms-core)
  STUDENT_UPDATE: (studentId: string) => `${API_V1}/students/${studentId}`,
  STUDENT_BATCH_IMPORT: `${API_V1}/students/batch-import`,
  STUDENT_RESOLVE_ACTOR: `${API_V1}/students/resolve-actor`,

  // Knowledge tracing (lms-core)
  KT_INTERACTIONS: `${API_V1}/kt/interactions`,
  LEARNER_STATE: (studentId: string, courseId: string) => `${API_V1}/learner-state/${studentId}/${courseId}`,

  // Video events (lms-core)
  VIDEO_EVENTS: `${API_V1}/video-events`,
  VIDEO_EVENT: `${API_V1}/video/event`,

  // Feedback events (lms-core)
  FEEDBACK_EVENTS: `${API_V1}/feedback-events`,

  // Grading (lms-core)
  GRADE_DRAFT: (submissionId: string) => `/submissions/${submissionId}/grade`,
  GRADE_DETAIL: (submissionId: string, gradeId: string) => `/submissions/${submissionId}/grade/${gradeId}`,

  // Review (lms-core)
  SUBMISSION_REVIEW: (submissionId: string) => `/submissions/${submissionId}/review`,

  // Community
  COMMUNITY_RESOURCES: `${API_V1}/resources`,
  RESOURCE_DETAIL: (resourceId: string) => `${API_V1}/resources/${resourceId}`,
  RESOURCE_REVIEW: (resourceId: string) => `${API_V1}/resources/${resourceId}/review`,
  RESOURCE_REVIEW_QUEUE: `${API_V1}/resources/review-queue`,
  COMMUNITY_FORUMS: `${API_V1}/forums/threads`,
  FORUM_POST_ENDORSE: (postId: string) => `${API_V1}/forums/posts/${postId}/endorse`,
  COMMUNITY_DISCUSSION: `${API_V1}/discussion/questions`,
  DISCUSSION_ANSWERS: (questionId: string) => `${API_V1}/discussion/questions/${questionId}/answers`,
  DISCUSSION_ACCEPT: (answerId: string) => `${API_V1}/discussion/answers/${answerId}/accept`,
  DISCUSSION_VOTE: `${API_V1}/discussion/vote`,
  COMMUNITY_ANNOTATIONS: `${API_V1}/annotations`,
  ANNOTATION_STALE: (annotationId: string) => `${API_V1}/annotations/${annotationId}/stale`,
  COMMUNITY_PEER_REVIEWS: `${API_V1}/peer-reviews`,
  PEER_REVIEW_SUBMIT: (assignmentId: string) => `${API_V1}/peer-reviews/${assignmentId}/submit`,
  PEER_REVIEW_RECEIVED: (submissionId: string) => `${API_V1}/peer-reviews/received/${submissionId}`,

  // Community moderation
  MODERATION_REPORTS: `${API_V1}/moderation/reports`,
  MODERATION_ACTION: (reportId: string) => `${API_V1}/moderation/reports/${reportId}/action`,
  NODE_PROPOSALS: `${API_V1}/node-proposals`,
  NODE_PROPOSAL_DETAIL: (proposalId: string) => `${API_V1}/node-proposals/${proposalId}`,
  NODE_PROPOSAL_VOTE: (proposalId: string) => `${API_V1}/node-proposals/${proposalId}/vote`,

  // Community internal
  REPUTATION_ADD: `${API_V1}/internal/reputation/add`,
  REPUTATION_GET: (studentId: string) => `${API_V1}/internal/reputation/${studentId}`,

  // Community quality
  CONTENT_QUALITY_AUTO: `${API_V1}/content-quality/auto-assess`,
  CONTENT_QUALITY_CROWD: `${API_V1}/content-quality/crowd-aggregate`,

  // Community rubric
  RUBRIC_CALIBRATION: (taskId: string) => `${API_V1}/rubric-reviews/task/${taskId}/calibration`,

  // Discussion service
  DISCUSSION_FORUMS: `${API_V1}/forums/threads`,
  DISCUSSION_REPLIES: (threadId: string) => `${API_V1}/forums/threads/${threadId}/replies`,

  // lightrag
  KG_GRAPH: `${API_V1}/kg/graph`,
  KG_UPLOAD_MATERIAL: `${API_V1}/kg/upload-material`,
  KG_STATUS: (trackId: string) => `${API_V1}/kg/status/${trackId}`,
  KG_CONTRIBUTE_NODE: `${API_V1}/kg/contribute-node`,
  KG_LEARNER_MAP: (studentId: string) => `${API_V1}/kg/learner-map/${studentId}`,
  QA_QUERY: `${API_V1}/qa/query`,
  KT_INFER: `${API_V1}/kt/infer`,
  LEARNING_PATH: (studentId: string) => `${API_V1}/learning-path/${studentId}`,

  // ai-tutor
  TUTOR_TURN: `${API_V1}/tutor/turn`,
  SOCRATIC_START: `${API_V1}/socratic/start`,
  SOCRATIC_RESPOND: (sessionId: string) => `${API_V1}/socratic/${sessionId}/respond`,
  SOCRATIC_PAUSE: (sessionId: string) => `${API_V1}/socratic/${sessionId}/pause`,
  SOCRATIC_RESUME: (sessionId: string) => `${API_V1}/socratic/${sessionId}/resume`,
  ANTI_COPILOT_START: `${API_V1}/anti-copilot/start-task`,
  ANTI_COPILOT_HINT: (sessionId: string) => `${API_V1}/anti-copilot/${sessionId}/request-hint`,
  ANTI_COPILOT_SUBMIT: (sessionId: string) => `${API_V1}/anti-copilot/${sessionId}/submit`,
  MISCONCEPTION_DIAGNOSE: `${API_V1}/misconception/diagnose`,
  MISCONCEPTION_UPDATE: `${API_V1}/misconception/update-learner-state`,
  METACOGNITION_SCAFFOLD: `${API_V1}/metacognition/scaffold`,
  PEER_AI_START: `${API_V1}/peer-ai/start-session`,
  PEER_AI_INTERACT: (sessionId: string) => `${API_V1}/peer-ai/${sessionId}/interact`,
  XAI_EXPLAIN: `${API_V1}/xai/explain-recommendation`,

  // ralph-lrs
  XAPI_ABOUT: '/xAPI/about',
  XAPI_STATEMENTS: '/xAPI/statements',
  XAPI_STATEMENT: (statementId: string) => `/xAPI/statements/${statementId}`,
} as const;

// ---------------------------------------------------------------------------
// Error code → HarmonyOS UX state mapping — Phase0 error-envelope-contract.md
// ---------------------------------------------------------------------------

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

const ERROR_UX_MAP: Record<string, UiErrorState> = {
  BAD_REQUEST:             { tier: ErrorDisplayTier.INLINE,     userMessage: 'Invalid request. Please check your input.',            actionLabel: null,         shouldRetry: false },
  VALIDATION_ERROR:        { tier: ErrorDisplayTier.INLINE,     userMessage: 'Please fix the highlighted fields.',                  actionLabel: null,         shouldRetry: false },
  AUTH_INVALID_CREDENTIALS:{ tier: ErrorDisplayTier.INLINE,     userMessage: 'Invalid email or password.',                          actionLabel: null,         shouldRetry: false },
  AUTH_EXPIRED:            { tier: ErrorDisplayTier.BANNER,     userMessage: 'Session expired. Please log in again.',               actionLabel: 'Log in',     shouldRetry: false },
  AUTH_REQUIRED:           { tier: ErrorDisplayTier.BANNER,     userMessage: 'Please log in to continue.',                          actionLabel: 'Log in',     shouldRetry: false },
  FORBIDDEN:               { tier: ErrorDisplayTier.TOAST,      userMessage: 'You do not have permission for this action.',         actionLabel: null,         shouldRetry: false },
  NOT_FOUND:               { tier: ErrorDisplayTier.TOAST,      userMessage: 'Resource not found.',                                 actionLabel: 'Go back',    shouldRetry: false },
  CONFLICT:                { tier: ErrorDisplayTier.TOAST,      userMessage: 'This item was modified. Please refresh.',              actionLabel: 'Refresh',    shouldRetry: false },
  RATE_LIMIT_EXCEEDED:     { tier: ErrorDisplayTier.TOAST,      userMessage: 'Too many requests. Please wait.',                      actionLabel: null,         shouldRetry: true  },
  INTERNAL_ERROR:          { tier: ErrorDisplayTier.FULL_SCREEN,userMessage: 'Something went wrong. Please try again.',               actionLabel: 'Retry',      shouldRetry: true  },
  SERVICE_UNAVAILABLE:     { tier: ErrorDisplayTier.FULL_SCREEN,userMessage: 'Service temporarily unavailable.',                     actionLabel: 'Retry',      shouldRetry: true  },
  UPSTREAM_TIMEOUT:        { tier: ErrorDisplayTier.FULL_SCREEN,userMessage: 'Request timed out. Please try again.',                  actionLabel: 'Retry',      shouldRetry: true  },
  TRUST_LEVEL_INSUFFICIENT:{ tier: ErrorDisplayTier.BANNER,     userMessage: 'Higher trust level required. Contribute more to unlock.',actionLabel: 'Learn more', shouldRetry: false },
  SESSION_LOCKED:          { tier: ErrorDisplayTier.BANNER,     userMessage: 'This session is active on another device.',             actionLabel: null,         shouldRetry: false },
  SESSION_NOT_FOUND:       { tier: ErrorDisplayTier.TOAST,      userMessage: 'Session not found. Starting a new session.',            actionLabel: null,         shouldRetry: false },
  SESSION_EXPIRED:         { tier: ErrorDisplayTier.BANNER,     userMessage: 'Session expired due to inactivity.',                    actionLabel: 'Start new',  shouldRetry: false },
  PAUSE_TIMEOUT:           { tier: ErrorDisplayTier.BANNER,     userMessage: 'Paused session has timed out.',                         actionLabel: 'Start fresh',shouldRetry: false },
  CONTEXT_LOST:            { tier: ErrorDisplayTier.BANNER,     userMessage: 'Session context was lost. Please start again.',          actionLabel: 'Restart',    shouldRetry: false },
};

// Fallback for unknown error codes
const UNKNOWN_ERROR_STATE: UiErrorState = {
  tier: ErrorDisplayTier.FULL_SCREEN,
  userMessage: 'An unexpected error occurred.',
  actionLabel: 'Retry',
  shouldRetry: true,
};

// ---------------------------------------------------------------------------
// Request builder — isolated so it can be replaced with rcp / @ohos.net.http
// ---------------------------------------------------------------------------

export class ApiClient {
  private baseUrl: string;
  private accessToken: string | null;

  constructor(baseUrl: string = '') {
    this.baseUrl = baseUrl;
    this.accessToken = null;
  }

  setBaseUrl(url: string): void {
    this.baseUrl = url;
  }

  setAccessToken(token: string | null): void {
    this.accessToken = token;
  }

  getAccessToken(): string | null {
    return this.accessToken;
  }

  // ---- URL construction ----

  buildUrl(path: string): string {
    if (!this.baseUrl) {
      throw new Error('Base URL not set. Configure backend URL before making requests.');
    }
    // Remove trailing slash from base, leading slash from path handled by paths already having /
    const base = this.baseUrl.endsWith('/') ? this.baseUrl.slice(0, -1) : this.baseUrl;
    return `${base}${path}`;
  }

  // ---- Header construction ----

  buildHeaders(extraHeaders: Record<string, string> = {}): Record<string, string> {
    const headers: Record<string, string> = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...extraHeaders,
    };
    if (this.accessToken) {
      headers['Authorization'] = `Bearer ${this.accessToken}`;
    }
    return headers;
  }

  // ---- Request builders — mirror Phase0 backend contract shapes ----

  buildHealthCheckRequest(): { url: string; headers: Record<string, string> } {
    // Health endpoint is at the service level (/health), not gated by Kong JWT
    return {
      url: this.buildUrl('/health'),
      headers: { 'Accept': 'application/json' },
    };
  }

  buildLoginRequest(email: string, password: string): { url: string; headers: Record<string, string>; body: LoginRequest } {
    return {
      url: this.buildUrl(ENDPOINTS.AUTH_LOGIN),
      headers: this.buildHeaders(),
      body: { email, password },
    };
  }

  buildRefreshRequest(refreshToken: string): { url: string; headers: Record<string, string>; body: RefreshRequest } {
    return {
      url: this.buildUrl(ENDPOINTS.AUTH_REFRESH),
      headers: this.buildHeaders(),
      body: { refresh_token: refreshToken },
    };
  }

  buildRegisterRequest(email: string, password: string, name?: string, role?: string): { url: string; headers: Record<string, string>; body: Record<string, string> } {
    const body: Record<string, string> = { email, password };
    if (name) { body['name'] = name; }
    if (role) { body['role'] = role; }
    return {
      url: this.buildUrl(ENDPOINTS.AUTH_REGISTER),
      headers: this.buildHeaders(),
      body,
    };
  }

  buildGetCoursesRequest(): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.COURSES),
      headers: this.buildHeaders(),
    };
  }

  buildGetCourseRequest(courseId: string): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.COURSE_DETAIL(courseId)),
      headers: this.buildHeaders(),
    };
  }

  buildGetTasksRequest(): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.TASKS),
      headers: this.buildHeaders(),
    };
  }

  buildSubmitTaskRequest(taskId: string, content: Record<string, Object>): { url: string; headers: Record<string, string>; body: Record<string, Object> } {
    return {
      url: this.buildUrl(ENDPOINTS.TASK_SUBMIT(taskId)),
      headers: this.buildHeaders(),
      body: content,
    };
  }

  buildGetAnalyticsRequest(studentId: string): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.STUDENT_ANALYTICS(studentId)),
      headers: this.buildHeaders(),
    };
  }

  buildTutorTurnRequest(payload: Record<string, Object>): { url: string; headers: Record<string, string>; body: Record<string, Object> } {
    return {
      url: this.buildUrl(ENDPOINTS.TUTOR_TURN),
      headers: this.buildHeaders(),
      body: payload,
    };
  }

  buildQaQueryRequest(question: string, stream: boolean = false): { url: string; headers: Record<string, string>; body: Record<string, Object> } {
    const url = `${this.buildUrl(ENDPOINTS.QA_QUERY)}${stream ? '?stream=true' : ''}`;
    return {
      url,
      headers: this.buildHeaders(),
      body: { question },
    };
  }

  buildGetResourcesRequest(): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.COMMUNITY_RESOURCES),
      headers: this.buildHeaders(),
    };
  }

  buildGetLearnerMapRequest(studentId: string): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.KG_LEARNER_MAP(studentId)),
      headers: this.buildHeaders(),
    };
  }

  buildGetLearningPathRequest(studentId: string): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.LEARNING_PATH(studentId)),
      headers: this.buildHeaders(),
    };
  }

  buildSpacedRepetitionDueRequest(studentId: string): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.SPACED_REPETITION_DUE(studentId)),
      headers: this.buildHeaders(),
    };
  }

  buildXapiStatementRequest(): { url: string; headers: Record<string, string> } {
    return {
      url: this.buildUrl(ENDPOINTS.XAPI_STATEMENTS),
      headers: this.buildHeaders(),
    };
  }

  // ---- Error normalization — Phase0 error-envelope-contract.md ----

  normalizeError(httpStatus: number, body: Record<string, Object> | null): UiErrorState {
    if (body && typeof body['error_code'] === 'string') {
      const mapped = ERROR_UX_MAP[body['error_code'] as string];
      if (mapped) {
        return mapped;
      }
    }
    // Fallback by HTTP status
    if (httpStatus === 401) { return ERROR_UX_MAP['AUTH_EXPIRED'] || UNKNOWN_ERROR_STATE; }
    if (httpStatus === 403) { return ERROR_UX_MAP['FORBIDDEN'] || UNKNOWN_ERROR_STATE; }
    if (httpStatus === 404) { return ERROR_UX_MAP['NOT_FOUND'] || UNKNOWN_ERROR_STATE; }
    if (httpStatus === 429) { return ERROR_UX_MAP['RATE_LIMIT_EXCEEDED'] || UNKNOWN_ERROR_STATE; }
    if (httpStatus >= 500) { return ERROR_UX_MAP['INTERNAL_ERROR'] || UNKNOWN_ERROR_STATE; }
    return UNKNOWN_ERROR_STATE;
  }

  // ---- SEND_HTTP_REQUEST placeholder ----
  // Replace with @kit.RemoteCommunicationKit (rcp) or @ohos.net.http once DevEco SDK is present.
  // Example rcp signature:
  //   import { rcp } from '@kit.RemoteCommunicationKit';
  //   const session = rcp.createSession();
  //   const req = session.createRequest({ method: 'GET', url: '...', headers: {...} });
  //   const resp = await session.execute(req);
  //
  // Current placeholder returns null so callers can detect missing runtime.

  async sendHttpRequest(_method: string, _url: string, _headers: Record<string, string>, _body: Record<string, Object> | null = null): Promise<{ status: number; body: Record<string, Object> | null } | null> {
    // PLACEHOLDER — real implementation uses rcp or @ohos.net.http
    return null;
  }
}
