// StudentLaneApi.ets — W2 Student Lane: contract-backed API adapter and fallback ledger.
//
// This file is intentionally lane-local. It wires student pages to the W1
// ApiClient where backend endpoints exist and centralizes explicit unsupported
// / offline / BFF-only boundaries for routes that are not live on the W2 lms-core
// backend. Local demo data must only be used when RuntimeConfig.shouldUseMockData()
// is true; live mode must never convert backend failures into unverified success.

import { ApiClient, ApiHeaders, ApiResponse, BasicRequest, CourseDTO, DirectBackendRequest, StudentDTO, TaskDTO } from '../../common/ApiClient';

export enum StudentDataState {
  IDLE = 'IDLE',
  LOADING = 'LOADING',
  SUCCESS = 'SUCCESS',
  EMPTY = 'EMPTY',
  ERROR = 'ERROR',
  OFFLINE = 'OFFLINE',
  UNAUTHORIZED = 'UNAUTHORIZED',
  FORBIDDEN = 'FORBIDDEN',
  UNSUPPORTED = 'UNSUPPORTED',
}

export enum StudentBackendBoundary {
  REAL_BACKEND = 'REAL_BACKEND',
  AUTH_REQUIRED = 'AUTH_REQUIRED',
  BFF_ONLY = 'BFF_ONLY',
  BACKEND_FAKE_DATA = 'BACKEND_FAKE_DATA',
  HARMONY_FALLBACK = 'HARMONY_FALLBACK',
  EXTERNAL_SIGNER_REQUIRED = 'EXTERNAL_SIGNER_REQUIRED',
  SERVICE_UNAVAILABLE = 'SERVICE_UNAVAILABLE',
  UNSUPPORTED_BACKEND = 'UNSUPPORTED_BACKEND',
}

export interface StudentAsyncState<T> {
  state: StudentDataState;
  data: T | null;
  errorMessage: string | null;
  boundary: StudentBackendBoundary;
  lastUpdatedAt: number | null;
}

export interface StudentRouteBoundary {
  routeId: string;
  webPath: string;
  backendPath: string;
  boundary: StudentBackendBoundary;
  evidence: string;
}

export interface StudentDashboardSnapshot {
  profile: StudentDTO | null;
  courses: CourseDTO[];
  tasks: TaskDTO[];
  unreadNotifications: number;
}

export interface StudentCourseSection {
  id: string;
  course_id: string;
  title: string;
  summary: string;
  progressPercent: number;
}

export interface StudentAttendanceRecord {
  id: string;
  course_id: string;
  label: string;
  status: string;
  occurredAt: string;
}

export interface StudentGroupProject {
  id: string;
  course_id: string;
  name: string;
  role: string;
  memberCount: number;
}

export interface StudentProgressMetric {
  id: string;
  label: string;
  value: string;
  trend: string;
}

export interface StudentDiscussionItem {
  id: string;
  title: string;
  author: string;
  repliesCount: number;
  createdAt: string;
  lastActivity: string;
  tags: string[];
}

export interface StudentNotificationItem {
  id: string;
  title: string;
  body: string;
  type: string;
  read: boolean;
  createdAt: string;
  actionUrl: string | null;
}

export interface StudentReviewItem {
  id: string;
  title: string;
  courseId: string;
  dueAt: string;
  prompt: string;
}

export interface StudentKgNodeSummary {
  id: string;
  label: string;
  mastery: string;
  relationCount: number;
}

export interface StudentPollSnapshot {
  pollId: string;
  question: string;
  options: string[];
  status: string;
  boundary: StudentBackendBoundary;
}

export interface StudentExamReflectionBody {
  q1_hardest: string;
  q2_strategy: string;
  q3_resources_needed: string;
}

function asyncState<T>(state: StudentDataState, data: T | null, message: string | null, boundary: StudentBackendBoundary): StudentAsyncState<T> {
  const result: StudentAsyncState<T> = {
    state: state,
    data: data,
    errorMessage: message,
    boundary: boundary,
    lastUpdatedAt: state === StudentDataState.SUCCESS || state === StudentDataState.EMPTY ? Date.now() : null,
  };
  return result;
}

function parseRawJson(raw: string): Object | null {
  if (raw.length === 0) {
    return null;
  }
  try {
    return JSON.parse(raw) as Object;
  } catch (_) {
    return null;
  }
}

function responsePayload(response: ApiResponse | null): Object | null {
  if (response === null || response.body === null) {
    return null;
  }
  if (response.body.data !== null) {
    return response.body.data as Object;
  }
  const parsed = parseRawJson(response.body.raw);
  if (parsed !== null) {
    return parsed;
  }
  return response.body as Object;
}

function extractArray<T>(response: ApiResponse | null): T[] {
  const payload = responsePayload(response);
  if (payload === null) {
    return [];
  }
  if (Array.isArray(payload)) {
    return payload as T[];
  }
  const maybeItems = (payload as Record<string, Object>)['items'];
  if (Array.isArray(maybeItems)) {
    return maybeItems as T[];
  }
  const maybeData = (payload as Record<string, Object>)['data'];
  if (Array.isArray(maybeData)) {
    return maybeData as T[];
  }
  const maybeSubmissions = (payload as Record<string, Object>)['submissions'];
  if (Array.isArray(maybeSubmissions)) {
    return maybeSubmissions as T[];
  }
  return [];
}

function stateForHttp<T>(response: ApiResponse | null, data: T | null, empty: boolean, fallbackMessage: string): StudentAsyncState<T> {
  if (response === null) {
    return asyncState<T>(StudentDataState.OFFLINE, null, 'Backend request failed or device is offline.', StudentBackendBoundary.REAL_BACKEND);
  }
  if (response.status === 401) {
    return asyncState<T>(StudentDataState.UNAUTHORIZED, null, 'Please sign in again to load this student data.', StudentBackendBoundary.AUTH_REQUIRED);
  }
  if (response.status === 403) {
    return asyncState<T>(StudentDataState.FORBIDDEN, null, 'Your current role cannot access this student resource.', StudentBackendBoundary.AUTH_REQUIRED);
  }
  if (response.status >= 200 && response.status < 300) {
    return asyncState<T>(empty ? StudentDataState.EMPTY : StudentDataState.SUCCESS, data, null, StudentBackendBoundary.REAL_BACKEND);
  }
  return asyncState<T>(StudentDataState.ERROR, null, fallbackMessage, StudentBackendBoundary.REAL_BACKEND);
}

export const STUDENT_ROUTE_BOUNDARIES: StudentRouteBoundary[] = [
  { routeId: 'dashboard', webPath: '/dashboard', backendPath: '/api/v1/profile/me + /api/v1/courses + /api/v1/tasks?course_id=', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'lms-core direct probes: profile/me 200, courses 200 empty for fixture, tasks requires course_id/auth' },
  { routeId: 'courses', webPath: '/courses', backendPath: '/api/v1/courses', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'matched lms-core GET /api/v1/courses' },
  { routeId: 'courseDetail', webPath: '/courses/[id]', backendPath: '/api/v1/courses/{course_id}', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'matched lms-core dynamic route via /api/lms/[...path]' },
  { routeId: 'tasks', webPath: '/tasks', backendPath: '/api/v1/tasks?course_id=', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'lms-core requires course_id; student page derives from courses first' },
  { routeId: 'taskDetail', webPath: '/tasks/[id]', backendPath: '/api/v1/tasks/{task_id}', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'matched lms-core GET /api/v1/tasks/{task_id}' },
  { routeId: 'submitCode', webPath: '/tasks/[id]', backendPath: '/api/v1/tasks/{task_id}/submit', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'matched lms-core POST /api/v1/tasks/{task_id}/submit; BFF OBS submit-code remains server-side' },
  { routeId: 'discuss', webPath: '/discuss', backendPath: '/api/v1/discussion/questions + /api/v1/forums/threads', boundary: StudentBackendBoundary.SERVICE_UNAVAILABLE, evidence: 'community/discussion service not exposed on W2 18001 direct backend' },
  { routeId: 'qa', webPath: '/qa', backendPath: '/api/v1/tutor/turn or /api/v1/qa/query', boundary: StudentBackendBoundary.SERVICE_UNAVAILABLE, evidence: 'AI tutor service route not exposed on W2 18001 direct backend; UI keeps SSE/WebSocket fallback label' },
  { routeId: 'knowledgeGraph', webPath: '/knowledge-graph', backendPath: '/api/v1/kg/graph', boundary: StudentBackendBoundary.SERVICE_UNAVAILABLE, evidence: 'lightrag KG graph is matched in contract but not mounted on lms-core 18001' },
  { routeId: 'examReflection', webPath: '/exams/[id]/reflection', backendPath: '/api/v1/exam/{session_id}/reflection', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'matched lms-core GET/POST reflection; fixture session may 500/404 and must render error' },
  { routeId: 'poll', webPath: '/poll/[pollId]', backendPath: '/api/v1/mobile/poll-events', boundary: StudentBackendBoundary.HARMONY_FALLBACK, evidence: 'contract labels poll-events as harmony_fallback/local BFF; not backend parity' },
  { routeId: 'submissionCode', webPath: '/tasks/[id]', backendPath: '/api/lms/submission-code', boundary: StudentBackendBoundary.EXTERNAL_SIGNER_REQUIRED, evidence: 'OBS/external signer required; Harmony must not embed storage secrets' },
  { routeId: 'notifications', webPath: '/notifications', backendPath: '/api/v1/classroom/announcements + /api/v1/notifications', boundary: StudentBackendBoundary.UNSUPPORTED_BACKEND, evidence: 'web calls are mixed announcements/notifications; no direct W2 student notification contract confirmed' },
  { routeId: 'settings', webPath: '/settings', backendPath: '/api/v1/profile/me', boundary: StudentBackendBoundary.REAL_BACKEND, evidence: 'profile/me direct probe succeeds with student fixture' },
];

export class StudentLaneApi {
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
  }

  getApiClient(): ApiClient {
    return this.apiClient;
  }

  getBoundary(routeId: string): StudentRouteBoundary {
    for (const row of STUDENT_ROUTE_BOUNDARIES) {
      if (row.routeId === routeId) {
        return row;
      }
    }
    return {
      routeId: routeId,
      webPath: routeId,
      backendPath: 'unmapped',
      boundary: StudentBackendBoundary.UNSUPPORTED_BACKEND,
      evidence: 'No student-lane backend contract row registered.',
    };
  }

  boundaryMessage(routeId: string): string {
    const row = this.getBoundary(routeId);
    switch (row.boundary) {
      case StudentBackendBoundary.REAL_BACKEND:
        return `Real backend path: ${row.backendPath}`;
      case StudentBackendBoundary.AUTH_REQUIRED:
        return 'Authentication is required before loading this data.';
      case StudentBackendBoundary.BFF_ONLY:
        return 'This action depends on a server BFF and is not a direct native backend call.';
      case StudentBackendBoundary.BACKEND_FAKE_DATA:
        return 'The web route is not backed by a confirmed mobile service; mobile shows an explicit fallback state.';
      case StudentBackendBoundary.HARMONY_FALLBACK:
        return 'Live backend is not available for this stream; using a labeled Harmony fallback state.';
      case StudentBackendBoundary.EXTERNAL_SIGNER_REQUIRED:
        return 'A server-side signer is required. Native code must not embed storage secrets.';
      case StudentBackendBoundary.SERVICE_UNAVAILABLE:
        return 'This service is not exposed by the W2 lms-core backend; retry when the service is deployed.';
      case StudentBackendBoundary.UNSUPPORTED_BACKEND:
        return 'No supported backend contract is available for this route yet.';
      default:
        return 'Backend boundary is unknown.';
    }
  }

  unsupportedState<T>(routeId: string): StudentAsyncState<T> {
    const row = this.getBoundary(routeId);
    return asyncState<T>(StudentDataState.UNSUPPORTED, null, this.boundaryMessage(routeId), row.boundary);
  }

  buildGetProfileRequest(): BasicRequest {
    return { url: this.apiClient.buildUrl('/api/v1/profile/me'), headers: this.apiClient.buildHeaders() };
  }

  buildGetAuthMeRequest(): BasicRequest {
    return { url: this.apiClient.buildUrl('/api/v1/auth/me'), headers: this.apiClient.buildHeaders() };
  }

  buildGetCoursesRequest(): BasicRequest {
    return this.apiClient.buildGetCoursesRequest();
  }

  buildGetCourseRequest(courseId: string): BasicRequest {
    return this.apiClient.buildGetCourseRequest(encodeURIComponent(courseId));
  }

  buildGetTasksForCourseRequest(courseId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(`/api/v1/tasks?course_id=${encodeURIComponent(courseId)}`), headers: this.apiClient.buildHeaders() };
  }

  buildGetTaskRequest(taskId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(`/api/v1/tasks/${encodeURIComponent(taskId)}`), headers: this.apiClient.buildHeaders() };
  }

  buildSubmitTaskRequest(taskId: string, body: Object): DirectBackendRequest {
    return this.apiClient.buildDirectBackendRequest('POST', `/api/v1/tasks/${encodeURIComponent(taskId)}/submit`, body);
  }

  buildSpacedRepetitionDueRequest(studentId: string, courseId: string, limit: number = 20): BasicRequest {
    return { url: this.apiClient.buildUrl(`/api/v1/spaced-repetition/${encodeURIComponent(studentId)}/due?course_id=${encodeURIComponent(courseId)}&limit=${limit}`), headers: this.apiClient.buildHeaders() };
  }

  buildSpacedRepetitionReviewRequest(studentId: string, body: Object): DirectBackendRequest {
    return this.apiClient.buildDirectBackendRequest('POST', `/api/v1/spaced-repetition/${encodeURIComponent(studentId)}/review-result`, body);
  }

  buildExamReflectionGetRequest(sessionId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(`/api/v1/exam/${encodeURIComponent(sessionId)}/reflection`), headers: this.apiClient.buildHeaders() };
  }

  buildExamReflectionSubmitRequest(sessionId: string, body: StudentExamReflectionBody): DirectBackendRequest {
    return this.apiClient.buildDirectBackendRequest('POST', `/api/v1/exam/${encodeURIComponent(sessionId)}/reflection`, body);
  }

  buildCommunityQuestionsRequest(courseId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(`/api/v1/discussion/questions?course_id=${encodeURIComponent(courseId)}&order=newest&page_size=20`), headers: this.apiClient.buildHeaders() };
  }

  buildForumThreadsRequest(courseId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(`/api/v1/forums/threads?course_id=${encodeURIComponent(courseId)}&order=newest`), headers: this.apiClient.buildHeaders() };
  }

  buildKgGraphRequest(courseId: string, studentId: string | null = null): BasicRequest {
    let path = `/api/v1/kg/graph?course_id=${encodeURIComponent(courseId)}&limit=40`;
    if (studentId !== null && studentId.length > 0) {
      path = `${path}&student_id=${encodeURIComponent(studentId)}`;
    }
    return { url: this.apiClient.buildUrl(path), headers: this.apiClient.buildHeaders() };
  }

  buildQaTurnRequest(studentId: string, query: string, courseId: string | null = null): DirectBackendRequest {
    const payload: Record<string, Object> = {
      student_id: studentId,
      capability: 'chat',
      query: query,
    };
    if (courseId !== null && courseId.length > 0) {
      payload['context'] = { course_id: courseId };
    }
    return this.apiClient.buildDirectBackendRequest('POST', '/api/v1/tutor/turn', payload);
  }

  buildSocraticRespondRequest(sessionId: string, studentResponse: string): DirectBackendRequest {
    return this.apiClient.buildDirectBackendRequest('POST', `/api/v1/socratic/${encodeURIComponent(sessionId)}/respond`, { student_response: studentResponse });
  }

  buildPollEventsRequest(courseId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(`/api/v1/mobile/poll-events?course_id=${encodeURIComponent(courseId)}`), headers: this.apiClient.buildHeaders() };
  }

  buildPollVoteFallbackRequest(pollId: string, optionId: string): DirectBackendRequest {
    return this.apiClient.buildDirectBackendRequest('POST', '/api/v1/mobile/poll-events', { poll_id: pollId, option_id: optionId });
  }

  buildSubmissionCodeRequest(contentUrl: string): BasicRequest {
    // EXTERNAL_SIGNER_REQUIRED: this documents the server signer path only.
    return { url: this.apiClient.buildUrl(`/api/v1/mobile/submission-code?url=${encodeURIComponent(contentUrl)}`), headers: this.apiClient.buildHeaders() };
  }

  async fetchProfile(): Promise<StudentAsyncState<StudentDTO>> {
    try {
      const req = this.buildGetProfileRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp !== null && resp.status >= 200 && resp.status < 300 && resp.body !== null) {
        const data = responsePayload(resp) as StudentDTO;
        return asyncState<StudentDTO>(StudentDataState.SUCCESS, data, null, StudentBackendBoundary.REAL_BACKEND);
      }
      return stateForHttp<StudentDTO>(resp, null, false, 'Unable to load the student profile.');
    } catch (_) {
      return asyncState<StudentDTO>(StudentDataState.ERROR, null, 'Network error loading the student profile.', StudentBackendBoundary.REAL_BACKEND);
    }
  }

  async fetchCourses(): Promise<StudentAsyncState<CourseDTO[]>> {
    try {
      const req = this.buildGetCoursesRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      const courses = extractArray<CourseDTO>(resp);
      return stateForHttp<CourseDTO[]>(resp, courses, courses.length === 0, 'Unable to load courses from the live backend.');
    } catch (_) {
      return asyncState<CourseDTO[]>(StudentDataState.ERROR, null, 'Network error loading courses.', StudentBackendBoundary.REAL_BACKEND);
    }
  }

  async fetchCourse(courseId: string): Promise<StudentAsyncState<CourseDTO>> {
    try {
      const req = this.buildGetCourseRequest(courseId);
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp !== null && resp.status >= 200 && resp.status < 300 && resp.body !== null) {
        const data = responsePayload(resp) as CourseDTO;
        return asyncState<CourseDTO>(StudentDataState.SUCCESS, data, null, StudentBackendBoundary.REAL_BACKEND);
      }
      return stateForHttp<CourseDTO>(resp, null, false, 'Unable to load the course from the live backend.');
    } catch (_) {
      return asyncState<CourseDTO>(StudentDataState.ERROR, null, 'Network error loading course.', StudentBackendBoundary.REAL_BACKEND);
    }
  }

  async fetchTasksForCourse(courseId: string): Promise<StudentAsyncState<TaskDTO[]>> {
    try {
      const req = this.buildGetTasksForCourseRequest(courseId);
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      const tasks = extractArray<TaskDTO>(resp);
      return stateForHttp<TaskDTO[]>(resp, tasks, tasks.length === 0, 'Unable to load tasks for this course.');
    } catch (_) {
      return asyncState<TaskDTO[]>(StudentDataState.ERROR, null, 'Network error loading tasks.', StudentBackendBoundary.REAL_BACKEND);
    }
  }

  async fetchTasksAcrossCourses(courses: CourseDTO[]): Promise<StudentAsyncState<TaskDTO[]>> {
    if (courses.length === 0) {
      return asyncState<TaskDTO[]>(StudentDataState.EMPTY, [], null, StudentBackendBoundary.REAL_BACKEND);
    }
    const allTasks: TaskDTO[] = [];
    let sawError = false;
    for (const course of courses) {
      const state = await this.fetchTasksForCourse(course.id);
      if (state.state === StudentDataState.SUCCESS || state.state === StudentDataState.EMPTY) {
        const items = state.data === null ? [] : state.data;
        for (const task of items) {
          allTasks.push(task);
        }
      } else {
        sawError = true;
      }
    }
    if (allTasks.length > 0) {
      return asyncState<TaskDTO[]>(StudentDataState.SUCCESS, allTasks, null, StudentBackendBoundary.REAL_BACKEND);
    }
    if (sawError) {
      return asyncState<TaskDTO[]>(StudentDataState.ERROR, [], 'Some course task lists could not be loaded.', StudentBackendBoundary.REAL_BACKEND);
    }
    return asyncState<TaskDTO[]>(StudentDataState.EMPTY, [], null, StudentBackendBoundary.REAL_BACKEND);
  }

  async fetchTask(taskId: string): Promise<StudentAsyncState<TaskDTO>> {
    try {
      const req = this.buildGetTaskRequest(taskId);
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp !== null && resp.status >= 200 && resp.status < 300 && resp.body !== null) {
        const data = responsePayload(resp) as TaskDTO;
        return asyncState<TaskDTO>(StudentDataState.SUCCESS, data, null, StudentBackendBoundary.REAL_BACKEND);
      }
      return stateForHttp<TaskDTO>(resp, null, false, 'Unable to load the task from the live backend.');
    } catch (_) {
      return asyncState<TaskDTO>(StudentDataState.ERROR, null, 'Network error loading task.', StudentBackendBoundary.REAL_BACKEND);
    }
  }

  async submitTask(taskId: string, content: Object): Promise<StudentAsyncState<string>> {
    try {
      const req = this.buildSubmitTaskRequest(taskId, content);
      const resp = await this.apiClient.sendHttpRequest(req.method, req.url, req.headers, content);
      if (resp !== null && resp.status >= 200 && resp.status < 300) {
        return asyncState<string>(StudentDataState.SUCCESS, 'Submission accepted by backend.', null, StudentBackendBoundary.REAL_BACKEND);
      }
      return stateForHttp<string>(resp, null, false, 'Submission was rejected by the backend.');
    } catch (_) {
      return asyncState<string>(StudentDataState.ERROR, null, 'Network error submitting task.', StudentBackendBoundary.REAL_BACKEND);
    }
  }

  async fetchDashboard(): Promise<StudentAsyncState<StudentDashboardSnapshot>> {
    const profileState = await this.fetchProfile();
    const coursesState = await this.fetchCourses();
    const courses = coursesState.data === null ? [] : coursesState.data;
    const tasksState = await this.fetchTasksAcrossCourses(courses);
    const profile = profileState.data;
    const tasks = tasksState.data === null ? [] : tasksState.data;
    if (profileState.state === StudentDataState.UNAUTHORIZED || coursesState.state === StudentDataState.UNAUTHORIZED) {
      return asyncState<StudentDashboardSnapshot>(StudentDataState.UNAUTHORIZED, null, 'Sign in required to load the dashboard.', StudentBackendBoundary.AUTH_REQUIRED);
    }
    if (profileState.state === StudentDataState.OFFLINE || coursesState.state === StudentDataState.OFFLINE) {
      return asyncState<StudentDashboardSnapshot>(StudentDataState.OFFLINE, null, 'Backend is unreachable; retry when online.', StudentBackendBoundary.REAL_BACKEND);
    }
    if (profileState.state === StudentDataState.ERROR || coursesState.state === StudentDataState.ERROR || tasksState.state === StudentDataState.ERROR) {
      return asyncState<StudentDashboardSnapshot>(StudentDataState.ERROR, null, 'Dashboard partially failed to load from backend.', StudentBackendBoundary.REAL_BACKEND);
    }
    const snapshot: StudentDashboardSnapshot = {
      profile: profile,
      courses: courses,
      tasks: tasks,
      unreadNotifications: 0,
    };
    const empty = courses.length === 0 && tasks.length === 0;
    return asyncState<StudentDashboardSnapshot>(empty ? StudentDataState.EMPTY : StudentDataState.SUCCESS, snapshot, null, StudentBackendBoundary.REAL_BACKEND);
  }
}
