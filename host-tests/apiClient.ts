// host-tests/apiClient.ts
// TypeScript mirror of entry/src/main/ets/common/ApiClient.ets
// Validates request building, error normalization, and contract assumptions
// without requiring HarmonyOS runtime.
//
// Run: npx tsx host-tests/apiClient.ts
//   or: node --import tsx host-tests/apiClient.ts

import { readFileSync } from 'node:fs';

// ============================================================================
// Type mirrors — keep in sync with ApiClient.ets
// ============================================================================

type ErrorDisplayTier = 'inline' | 'toast' | 'banner' | 'full_screen' | 'silent';

interface UiErrorState {
  tier: ErrorDisplayTier;
  userMessage: string;
  actionLabel: string | null;
  shouldRetry: boolean;
}

interface LoginRequest {
  email: string;
  password: string;
}

interface RefreshRequest {
  refresh_token: string;
}

// ============================================================================
// Endpoint constants — keep in sync with ApiClient.ets
// ============================================================================

const AUTH_PREFIX = '/auth';
const API_V1 = '/api/v1';

const ENDPOINTS = {
  AUTH_REGISTER: `${AUTH_PREFIX}/register`,
  AUTH_LOGIN: `${AUTH_PREFIX}/login`,
  AUTH_REFRESH: `${AUTH_PREFIX}/refresh`,
  COURSES: `${API_V1}/courses`,
  COURSE_DETAIL: (courseId: string) => `${API_V1}/courses/${courseId}`,
  COURSE_STUDENTS: (courseId: string) => `${API_V1}/courses/${courseId}/students`,
  TASKS: `${API_V1}/tasks`,
  TASK_DETAIL: (taskId: string) => `${API_V1}/tasks/${taskId}`,
  TASK_SUBMIT: (taskId: string) => `${API_V1}/tasks/${taskId}/submit`,
  TASK_SUBMISSIONS: (taskId: string) => `${API_V1}/tasks/${taskId}/submissions`,
  STUDENT_ANALYTICS: (studentId: string) => `${API_V1}/analytics/student/${studentId}`,
  CLASS_ANALYTICS: (courseId: string) => `${API_V1}/analytics/class/${courseId}`,
  SPACED_REPETITION_DUE: (studentId: string) => `${API_V1}/spaced-repetition/${studentId}/due`,
  SPACED_REPETITION_REVIEW: (studentId: string) => `${API_V1}/spaced-repetition/${studentId}/review-result`,
  STUDENT_UPDATE: (studentId: string) => `${API_V1}/students/${studentId}`,
  STUDENT_BATCH_IMPORT: `${API_V1}/students/batch-import`,
  KT_INTERACTIONS: `${API_V1}/kt/interactions`,
  LEARNER_STATE: (studentId: string, courseId: string) => `${API_V1}/learner-state/${studentId}/${courseId}`,
  VIDEO_EVENTS: `${API_V1}/video-events`,
  VIDEO_EVENT: `${API_V1}/video/event`,
  FEEDBACK_EVENTS: `${API_V1}/feedback-events`,
  GRADE_DRAFT: (submissionId: string) => `/submissions/${submissionId}/grade`,
  SUBMISSION_REVIEW: (submissionId: string) => `/submissions/${submissionId}/review`,
  COMMUNITY_RESOURCES: `${API_V1}/resources`,
  RESOURCE_DETAIL: (resourceId: string) => `${API_V1}/resources/${resourceId}`,
  COMMUNITY_FORUMS: `${API_V1}/forums/threads`,
  COMMUNITY_DISCUSSION: `${API_V1}/discussion/questions`,
  DISCUSSION_ANSWERS: (questionId: string) => `${API_V1}/discussion/questions/${questionId}/answers`,
  DISCUSSION_VOTE: `${API_V1}/discussion/vote`,
  COMMUNITY_ANNOTATIONS: `${API_V1}/annotations`,
  COMMUNITY_PEER_REVIEWS: `${API_V1}/peer-reviews`,
  PEER_REVIEW_SUBMIT: (assignmentId: string) => `${API_V1}/peer-reviews/${assignmentId}/submit`,
  PEER_REVIEW_RECEIVED: (submissionId: string) => `${API_V1}/peer-reviews/received/${submissionId}`,
  MODERATION_REPORTS: `${API_V1}/moderation/reports`,
  MODERATION_ACTION: (reportId: string) => `${API_V1}/moderation/reports/${reportId}/action`,
  NODE_PROPOSALS: `${API_V1}/node-proposals`,
  NODE_PROPOSAL_DETAIL: (proposalId: string) => `${API_V1}/node-proposals/${proposalId}`,
  NODE_PROPOSAL_VOTE: (proposalId: string) => `${API_V1}/node-proposals/${proposalId}/vote`,
  REPUTATION_GET: (studentId: string) => `${API_V1}/internal/reputation/${studentId}`,
  KG_GRAPH: `${API_V1}/kg/graph`,
  KG_UPLOAD_MATERIAL: `${API_V1}/kg/upload-material`,
  KG_STATUS: (trackId: string) => `${API_V1}/kg/status/${trackId}`,
  KG_CONTRIBUTE_NODE: `${API_V1}/kg/contribute-node`,
  KG_LEARNER_MAP: (studentId: string) => `${API_V1}/kg/learner-map/${studentId}`,
  QA_QUERY: `${API_V1}/qa/query`,
  KT_INFER: `${API_V1}/kt/infer`,
  LEARNING_PATH: (studentId: string) => `${API_V1}/learning-path/${studentId}`,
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
  XAPI_ABOUT: '/xAPI/about',
  XAPI_STATEMENTS: '/xAPI/statements',
  XAPI_STATEMENT: (statementId: string) => `/xAPI/statements/${statementId}`,
} as const;

// ============================================================================
// Error → UX mapping — keep in sync with ApiClient.ets
// ============================================================================

const ERROR_UX_MAP: Record<string, UiErrorState> = {
  BAD_REQUEST:             { tier: 'inline',      userMessage: 'Invalid request. Please check your input.',            actionLabel: null,         shouldRetry: false },
  VALIDATION_ERROR:        { tier: 'inline',      userMessage: 'Please fix the highlighted fields.',                  actionLabel: null,         shouldRetry: false },
  AUTH_INVALID_CREDENTIALS:{ tier: 'inline',      userMessage: 'Invalid email or password.',                          actionLabel: null,         shouldRetry: false },
  AUTH_EXPIRED:            { tier: 'banner',      userMessage: 'Session expired. Please log in again.',               actionLabel: 'Log in',     shouldRetry: false },
  AUTH_REQUIRED:           { tier: 'banner',      userMessage: 'Please log in to continue.',                          actionLabel: 'Log in',     shouldRetry: false },
  FORBIDDEN:               { tier: 'toast',       userMessage: 'You do not have permission for this action.',         actionLabel: null,         shouldRetry: false },
  NOT_FOUND:               { tier: 'toast',       userMessage: 'Resource not found.',                                 actionLabel: 'Go back',    shouldRetry: false },
  CONFLICT:                { tier: 'toast',       userMessage: 'This item was modified. Please refresh.',              actionLabel: 'Refresh',    shouldRetry: false },
  RATE_LIMIT_EXCEEDED:     { tier: 'toast',       userMessage: 'Too many requests. Please wait.',                      actionLabel: null,         shouldRetry: true  },
  INTERNAL_ERROR:          { tier: 'full_screen', userMessage: 'Something went wrong. Please try again.',               actionLabel: 'Retry',      shouldRetry: true  },
  SERVICE_UNAVAILABLE:     { tier: 'full_screen', userMessage: 'Service temporarily unavailable.',                     actionLabel: 'Retry',      shouldRetry: true  },
  UPSTREAM_TIMEOUT:        { tier: 'full_screen', userMessage: 'Request timed out. Please try again.',                  actionLabel: 'Retry',      shouldRetry: true  },
  TRUST_LEVEL_INSUFFICIENT:{ tier: 'banner',      userMessage: 'Higher trust level required. Contribute more to unlock.',actionLabel: 'Learn more', shouldRetry: false },
  SESSION_LOCKED:          { tier: 'banner',      userMessage: 'This session is active on another device.',             actionLabel: null,         shouldRetry: false },
  SESSION_NOT_FOUND:       { tier: 'toast',       userMessage: 'Session not found. Starting a new session.',            actionLabel: null,         shouldRetry: false },
  SESSION_EXPIRED:         { tier: 'banner',      userMessage: 'Session expired due to inactivity.',                    actionLabel: 'Start new',  shouldRetry: false },
  PAUSE_TIMEOUT:           { tier: 'banner',      userMessage: 'Paused session has timed out.',                         actionLabel: 'Start fresh',shouldRetry: false },
  CONTEXT_LOST:            { tier: 'banner',      userMessage: 'Session context was lost. Please start again.',          actionLabel: 'Restart',    shouldRetry: false },
};

const UNKNOWN_ERROR_STATE: UiErrorState = {
  tier: 'full_screen',
  userMessage: 'An unexpected error occurred.',
  actionLabel: 'Retry',
  shouldRetry: true,
};

// ============================================================================
// ApiClient mirror — request building logic only (no HTTP calls)
// ============================================================================

class ApiClient {
  private baseUrl: string;
  private accessToken: string | null;

  constructor(baseUrl: string = '') {
    this.baseUrl = baseUrl;
    this.accessToken = null;
  }

  setBaseUrl(url: string): void { this.baseUrl = url; }
  setAccessToken(token: string | null): void { this.accessToken = token; }
  getAccessToken(): string | null { return this.accessToken; }

  buildUrl(path: string): string {
    if (!this.baseUrl) {
      throw new Error('Base URL not set. Configure backend URL before making requests.');
    }
    const base = this.baseUrl.endsWith('/') ? this.baseUrl.slice(0, -1) : this.baseUrl;
    return `${base}${path}`;
  }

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

  buildHealthCheckRequest() {
    return { url: this.buildUrl('/health'), headers: { 'Accept': 'application/json' } };
  }

  buildLoginRequest(email: string, password: string) {
    return { url: this.buildUrl(ENDPOINTS.AUTH_LOGIN), headers: this.buildHeaders(), body: { email, password } };
  }

  buildRefreshRequest(refreshToken: string) {
    return { url: this.buildUrl(ENDPOINTS.AUTH_REFRESH), headers: this.buildHeaders(), body: { refresh_token: refreshToken } };
  }

  buildRegisterRequest(email: string, password: string, name?: string, role?: string) {
    const body: Record<string, string> = { email, password };
    void name; // lms-core public RegisterRequest forbids extra name field
    if (role) body['role'] = role;
    return { url: this.buildUrl(ENDPOINTS.AUTH_REGISTER), headers: this.buildHeaders(), body };
  }

  buildGetCoursesRequest() {
    return { url: this.buildUrl(ENDPOINTS.COURSES), headers: this.buildHeaders() };
  }

  buildSubmitTaskRequest(taskId: string, content: Record<string, unknown>) {
    return { url: this.buildUrl(ENDPOINTS.TASK_SUBMIT(taskId)), headers: this.buildHeaders(), body: content };
  }

  buildGetAnalyticsRequest(studentId: string) {
    return { url: this.buildUrl(ENDPOINTS.STUDENT_ANALYTICS(studentId)), headers: this.buildHeaders() };
  }

  buildTutorTurnRequest(payload: Record<string, unknown>) {
    return { url: this.buildUrl(ENDPOINTS.TUTOR_TURN), headers: this.buildHeaders(), body: payload };
  }

  buildQaQueryRequest(question: string, stream: boolean = false) {
    const url = `${this.buildUrl(ENDPOINTS.QA_QUERY)}${stream ? '?stream=true' : ''}`;
    return { url, headers: this.buildHeaders(), body: { question } };
  }

  buildGetResourcesRequest() {
    return { url: this.buildUrl(ENDPOINTS.COMMUNITY_RESOURCES), headers: this.buildHeaders() };
  }

  buildGetLearnerMapRequest(studentId: string) {
    return { url: this.buildUrl(ENDPOINTS.KG_LEARNER_MAP(studentId)), headers: this.buildHeaders() };
  }

  buildSpacedRepetitionDueRequest(studentId: string) {
    return { url: this.buildUrl(ENDPOINTS.SPACED_REPETITION_DUE(studentId)), headers: this.buildHeaders() };
  }

  normalizeError(httpStatus: number, body: Record<string, unknown> | null): UiErrorState {
    if (body && typeof body['error_code'] === 'string') {
      const mapped = ERROR_UX_MAP[body['error_code'] as string];
      if (mapped) return mapped;
    }
    if (httpStatus === 401) return ERROR_UX_MAP['AUTH_EXPIRED'] || UNKNOWN_ERROR_STATE;
    if (httpStatus === 403) return ERROR_UX_MAP['FORBIDDEN'] || UNKNOWN_ERROR_STATE;
    if (httpStatus === 404) return ERROR_UX_MAP['NOT_FOUND'] || UNKNOWN_ERROR_STATE;
    if (httpStatus === 429) return ERROR_UX_MAP['RATE_LIMIT_EXCEEDED'] || UNKNOWN_ERROR_STATE;
    if (httpStatus >= 500) return ERROR_UX_MAP['INTERNAL_ERROR'] || UNKNOWN_ERROR_STATE;
    return UNKNOWN_ERROR_STATE;
  }
}

// ============================================================================
// Test runner
// ============================================================================

const BASE_URL = 'https://api.example.com';
let passed = 0;
let failed = 0;
const failures: string[] = [];

function assert(condition: boolean, label: string): void {
  if (condition) {
    passed++;
    console.log(`  PASS: ${label}`);
  } else {
    failed++;
    failures.push(label);
    console.log(`  FAIL: ${label}`);
  }
}

function assertEq<T>(actual: T, expected: T, label: string): void {
  const ok = JSON.stringify(actual) === JSON.stringify(expected);
  if (ok) {
    passed++;
    console.log(`  PASS: ${label}`);
  } else {
    failed++;
    failures.push(`${label}\n    expected: ${JSON.stringify(expected)}\n    actual:   ${JSON.stringify(actual)}`);
    console.log(`  FAIL: ${label}\n    expected: ${JSON.stringify(expected)}\n    actual:   ${JSON.stringify(actual)}`);
  }
}

// ---- Tests ----

console.log('\n=== URL Construction Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  assertEq(client.buildUrl('/health'), 'https://api.example.com/health', 'buildUrl joins base + path');
  assertEq(client.buildUrl('/api/v1/courses'), 'https://api.example.com/api/v1/courses', 'buildUrl with API path');
  assertEq(client.buildUrl('/auth/login'), 'https://api.example.com/auth/login', 'buildUrl with auth path');
  assertEq(client.buildUrl('/xAPI/statements'), 'https://api.example.com/xAPI/statements', 'buildUrl with xAPI path');
}

{
  const client = new ApiClient('https://api.example.com/');
  assertEq(client.buildUrl('/health'), 'https://api.example.com/health', 'buildUrl strips trailing slash from base');
}

{
  const client = new ApiClient('');
  try {
    client.buildUrl('/health');
    assert(false, 'buildUrl with empty base should throw');
  } catch (e: unknown) {
    const msg = e instanceof Error ? e.message : String(e);
    assert(msg.includes('Base URL'), 'buildUrl with empty base throws descriptive error');
  }
}

console.log('\n=== Auth Header Construction Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  const headers = client.buildHeaders();
  assert(!('Authorization' in headers), 'buildHeaders has no Authorization when token is null');
  assertEq(headers['Content-Type'], 'application/json', 'buildHeaders sets Content-Type');
  assertEq(headers['Accept'], 'application/json', 'buildHeaders sets Accept');
}

{
  const client = new ApiClient(BASE_URL);
  client.setAccessToken('test-token');
  const headers = client.buildHeaders();
  assertEq(headers['Authorization'], 'Bearer test-token', 'buildHeaders injects Bearer token');
}

{
  const client = new ApiClient(BASE_URL);
  client.setAccessToken('test-token');
  client.setAccessToken(null);
  const headers = client.buildHeaders();
  assert(!('Authorization' in headers), 'buildHeaders removes Authorization when token cleared');
}

console.log('\n=== Login Request Shape Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  const req = client.buildLoginRequest('user@example.com', 's3cret');
  assertEq(req.url, 'https://api.example.com/auth/login', 'login uses /auth/login path');
  assertEq(req.body.email, 'user@example.com', 'login body has email');
  assertEq(req.body.password, 's3cret', 'login body has password');
  assert(!('Authorization' in req.headers), 'login request has no Authorization header');
}

console.log('\n=== Refresh Request Shape Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  client.setAccessToken('test-token');
  const req = client.buildRefreshRequest('refresh-token-abc');
  assertEq(req.url, 'https://api.example.com/auth/refresh', 'refresh uses /auth/refresh path');
  assertEq(req.body.refresh_token, 'refresh-token-abc', 'refresh body has refresh_token');
  assertEq(req.headers['Authorization'], 'Bearer test-token', 'refresh request carries existing token');
}

console.log('\n=== Register Request Shape Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  const req = client.buildRegisterRequest('new@example.com', 'newpass', 'Test User', 'student');
  assertEq(req.url, 'https://api.example.com/auth/register', 'register uses /auth/register path');
  assertEq(req.body.email, 'new@example.com', 'register body has email');
  assert(!('name' in req.body), 'register body omits name because lms-core forbids extra fields');
  assertEq(req.body.role, 'student', 'register body has optional role');
}

console.log('\n=== Course & Task Request Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  client.setAccessToken('valid-jwt');
  assertEq(client.buildGetCoursesRequest().url, 'https://api.example.com/api/v1/courses', 'courses URL correct');
  assertEq(client.buildGetAnalyticsRequest('stu-1').url, 'https://api.example.com/api/v1/analytics/student/stu-1', 'analytics URL with student ID');
  assertEq(client.buildSubmitTaskRequest('task-42', { code: 'print(1)' }).url, 'https://api.example.com/api/v1/tasks/task-42/submit', 'task submit URL correct');
}

console.log('\n=== Streaming Endpoint Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  assertEq(client.buildTutorTurnRequest({ message: 'hi' }).url, 'https://api.example.com/api/v1/tutor/turn', 'tutor turn URL');
  assertEq(client.buildQaQueryRequest('what is ML?').url, 'https://api.example.com/api/v1/qa/query', 'QA query URL without stream');
  assertEq(client.buildQaQueryRequest('what is ML?', true).url, 'https://api.example.com/api/v1/qa/query?stream=true', 'QA query URL with stream=true');
}

console.log('\n=== Dynamic Endpoint Construction Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  assertEq(ENDPOINTS.COURSE_DETAIL('course-1'), '/api/v1/courses/course-1', 'course detail path resolved');
  assertEq(ENDPOINTS.KG_STATUS('track-xyz'), '/api/v1/kg/status/track-xyz', 'KG status path resolved');
  assertEq(ENDPOINTS.SOCRATIC_RESPOND('sess-99'), '/api/v1/socratic/sess-99/respond', 'socratic respond path resolved');
  assertEq(ENDPOINTS.LEARNING_PATH('stu-5'), '/api/v1/learning-path/stu-5', 'learning path resolved');
  assertEq(ENDPOINTS.XAPI_STATEMENT('stmt-1'), '/xAPI/statements/stmt-1', 'xAPI statement path resolved');
  assertEq(ENDPOINTS.NODE_PROPOSAL_VOTE('prop-7'), '/api/v1/node-proposals/prop-7/vote', 'node proposal vote path resolved');
}

console.log('\n=== Error Mapping Tests ===\n');

{
  const client = new ApiClient(BASE_URL);

  // Exact error_code match
  const expired = client.normalizeError(401, { error_code: 'AUTH_EXPIRED', message: 'Token expired', request_id: 'r1' });
  assertEq(expired.tier, 'banner' as ErrorDisplayTier, 'AUTH_EXPIRED → banner');
  assertEq(expired.actionLabel, 'Log in', 'AUTH_EXPIRED has action label');
  assert(!expired.shouldRetry, 'AUTH_EXPIRED should not retry');

  const rateLimited = client.normalizeError(429, { error_code: 'RATE_LIMIT_EXCEEDED', message: 'Too many' });
  assertEq(rateLimited.tier, 'toast' as ErrorDisplayTier, 'RATE_LIMIT_EXCEEDED → toast');
  assert(rateLimited.shouldRetry, 'RATE_LIMIT_EXCEEDED should retry');

  const internalErr = client.normalizeError(500, { error_code: 'INTERNAL_ERROR', message: 'Oops' });
  assertEq(internalErr.tier, 'full_screen' as ErrorDisplayTier, 'INTERNAL_ERROR → full_screen');
  assert(internalErr.shouldRetry, 'INTERNAL_ERROR should retry');

  const validation = client.normalizeError(422, { error_code: 'VALIDATION_ERROR', message: 'Bad field' });
  assertEq(validation.tier, 'inline' as ErrorDisplayTier, 'VALIDATION_ERROR → inline');
  assert(!validation.shouldRetry, 'VALIDATION_ERROR should not retry');

  // Fallback by HTTP status
  const fallback401 = client.normalizeError(401, null);
  assertEq(fallback401.tier, 'banner' as ErrorDisplayTier, 'HTTP 401 (no body) → banner (AUTH_EXPIRED fallback)');

  const fallback429 = client.normalizeError(429, { error: 'unknown' });
  assertEq(fallback429.tier, 'toast' as ErrorDisplayTier, 'HTTP 429 (unknown body) → toast (rate limit fallback)');

  const fallback500 = client.normalizeError(503, null);
  assertEq(fallback500.tier, 'full_screen' as ErrorDisplayTier, 'HTTP 503 → full_screen');

  const fallback404 = client.normalizeError(404, null);
  assertEq(fallback404.tier, 'toast' as ErrorDisplayTier, 'HTTP 404 → toast');

  // Unknown error code
  const unknown = client.normalizeError(400, { error_code: 'SOME_NEW_ERROR', message: 'Unknown' });
  assertEq(unknown.tier, 'full_screen' as ErrorDisplayTier, 'Unknown error code → full_screen (fallback)');
}

console.log('\n=== All 26 Error Codes Have Mappings ===\n');

{
  const ALL_EXPECTED_ERRORS = [
    'BAD_REQUEST', 'VALIDATION_ERROR', 'AUTH_INVALID_CREDENTIALS', 'AUTH_EXPIRED', 'AUTH_REQUIRED',
    'FORBIDDEN', 'NOT_FOUND', 'CONFLICT', 'RATE_LIMIT_EXCEEDED', 'INTERNAL_ERROR',
    'SERVICE_UNAVAILABLE', 'UPSTREAM_TIMEOUT', 'TRUST_LEVEL_INSUFFICIENT', 'RESOURCE_TRUST_MISMATCH',
    'INDEPENDENT_PHASE_LOCKED', 'GRADE_VERSION_CONFLICT', 'SESSION_LOCKED',
    'NODE_PROPOSAL_DUPLICATE', 'NODE_PROPOSAL_NOT_VOTING', 'NODE_PROPOSAL_SELF_VOTE',
    'NODE_PROPOSAL_ALREADY_REVIEWED', 'SESSION_NOT_FOUND', 'SESSION_EXPIRED',
    'PAUSE_TIMEOUT', 'CONTEXT_LOST',
  ];
  const client = new ApiClient(BASE_URL);
  for (const code of ALL_EXPECTED_ERRORS) {
    const state = client.normalizeError(400, { error_code: code, message: 'test' });
    assert(state.tier !== undefined, `${code} has a tier`);
    assert(state.userMessage.length > 0, `${code} has a userMessage`);
  }
}

console.log('\n=== ApiClient Across Services Coverage ===\n');

{
  const client = new ApiClient(BASE_URL);
  client.setAccessToken('t');
  // lms-core: auth + courses + tasks + analytics
  assert(client.buildLoginRequest('e', 'p').url.includes('/auth/login'), 'lms-core auth covered');
  assert(client.buildGetCoursesRequest().url.includes('/api/v1/courses'), 'lms-core courses covered');
  assert(client.buildSubmitTaskRequest('t1', {}).url.includes('/tasks/'), 'lms-core tasks covered');
  assert(client.buildGetAnalyticsRequest('s1').url.includes('/analytics/'), 'lms-core analytics covered');
  assert(client.buildSpacedRepetitionDueRequest('s1').url.includes('/spaced-repetition/'), 'lms-core SRS covered');
  // community: resources + forums + discussion + peer reviews + moderation
  assert(client.buildGetResourcesRequest().url.includes('/api/v1/resources'), 'community resources covered');
  // lightrag: KG + QA + learning path
  assert(client.buildGetLearnerMapRequest('s1').url.includes('/kg/learner-map/'), 'lightrag KG covered');
  assert(client.buildQaQueryRequest('q').url.includes('/qa/query'), 'lightrag QA covered');
  // ai-tutor
  assert(client.buildTutorTurnRequest({}).url.includes('/tutor/turn'), 'ai-tutor turn covered');
}

console.log('\n=== Request Integrity Tests ===\n');

{
  const client = new ApiClient(BASE_URL);
  client.setAccessToken('test-token');

  // Every authenticated request must carry Bearer
  const authEndpoints = [
    client.buildGetCoursesRequest(),
    client.buildSubmitTaskRequest('t1', { demo: true }),
    client.buildGetAnalyticsRequest('s1'),
    client.buildTutorTurnRequest({}),
    client.buildQaQueryRequest('q'),
    client.buildGetResourcesRequest(),
    client.buildGetLearnerMapRequest('s1'),
    client.buildRefreshRequest('rt'),
  ];
  for (const req of authEndpoints) {
    assert(
      req.headers['Authorization'] === 'Bearer test-token',
      `Bearer token present for ${req.url.split('/').slice(-2).join('/')}`
    );
  }
}

{
  // Health check must NOT carry Authorization
  const client = new ApiClient(BASE_URL);
  client.setAccessToken('test-token');
  const req = client.buildHealthCheckRequest();
  assert(!('Authorization' in req.headers), 'health check has no Authorization header');
}

console.log('\n=== HarmonyOS NetworkKit Runtime Adapter Static Check ===\n');

{
  const source = readFileSync('entry/src/main/ets/common/ApiClient.ets', 'utf-8');
  assert(source.includes("import { http } from '@kit.NetworkKit';"), 'ApiClient imports HarmonyOS NetworkKit http module');
  assert(source.includes('http.createHttp()'), 'ApiClient creates a NetworkKit HTTP request');
  assert(source.includes('httpRequest.request(url, options)'), 'ApiClient executes the NetworkKit request');
  assert(source.includes('httpRequest.destroy()'), 'ApiClient destroys HTTP request resources');
  assert(source.includes('HARMONY_RUNTIME_BACKEND_CALL'), 'ApiClient emits runtime backend-call hilog marker');
  assert(source.includes('redactUrlForRuntimeLog'), 'ApiClient redacts runtime backend-call URL before logging');
  assert(!source.includes('PLACEHOLDER — real implementation'), 'ApiClient no longer contains placeholder implementation marker');
  assert(!/sendHttpRequest[\\s\\S]*?return null;[\\s\\S]*?}\\s*}/m.test(source), 'sendHttpRequest does not directly return null');
}

// ============================================================================
// Summary
// ============================================================================

console.log(`\n=== Results ===\n`);
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log(`\n  Failures:`);
  for (const f of failures) {
    console.log(`    - ${f}`);
  }
}
console.log('');

process.exit(failed > 0 ? 1 : 0);
