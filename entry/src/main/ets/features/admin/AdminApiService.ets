// AdminApiService.ets — W2 admin lane contract-backed API adapter.
//
// This file centralizes every admin-lane backend boundary used by Harmony pages.
// Live backend target for W2 evidence: http://127.0.0.1:18001 with mockDataMode=false.
// Secret rule: the service forwards only an already-held Bearer token from ApiClient;
// it never persists, logs, or fabricates credential values.

import { ApiClient, ApiHeaders, BasicRequest, StringBodyRequest, ApiResponse, UiErrorState, ErrorDisplayTier } from '../../common/ApiClient';

// ============================================================================
// Shared admin data/state types
// ============================================================================

export type AdminRole = 'student' | 'teacher' | 'admin';
export type AdminUserStatus = 'active' | 'locked' | 'deleted' | 'disabled' | 'unknown';
export type AdminEndpointEvidence = 'real_backend' | 'shared_non_admin_backend' | 'unsupported_boundary';

export enum AdminDataState {
  IDLE = 'IDLE',
  LOADING = 'LOADING',
  SUCCESS = 'SUCCESS',
  EMPTY = 'EMPTY',
  ERROR = 'ERROR',
  OFFLINE = 'OFFLINE',
  PERMISSION = 'PERMISSION',
  MOCK_ONLY = 'OFFLINE_ONLY',
}

export interface AdminAsyncState<T> {
  data: T | null;
  state: AdminDataState;
  error: UiErrorState | null;
  message: string;
  lastUpdatedAt: number | null;
}

export interface AdminDataResult<T> {
  ok: boolean;
  status: number;
  data: T | null;
  state: AdminDataState;
  error: UiErrorState | null;
  message: string;
  evidencePath: string;
}

export interface AdminActionResult {
  ok: boolean;
  status: number;
  state: AdminDataState;
  message: string;
  error: UiErrorState | null;
  evidencePath: string;
}

export interface AdminPagedResponse<T> {
  items: T[];
  page: number;
  pageSize: number;
  total: number;
  totalPages: number;
  envelope: 'items' | 'data' | 'unknown';
}

// ============================================================================
// DTO types — accepts both web/BFF and W2 direct-lms-core response envelopes
// ============================================================================

export interface AdminStats {
  user_count: number;
  course_count: number;
  resource_count: number;
  weekly_active: number;
  weekly_xapi_events?: number | null;
}

export interface AdminUser {
  id: string;
  name: string;
  email: string;
  role: AdminRole;
  status: AdminUserStatus;
  account_status?: string;
  registered_at: string;
  created_at?: string;
  last_active_at: string | null;
  last_login_at?: string | null;
  locked_reason?: string | null;
}

export interface AuditLogEntry {
  id: string;
  timestamp: string;
  action: string;
  admin_name: string;
  detail: string;
}

export interface AcademicYear {
  academic_year_id: string;
  name: string;
  start_date: string;
  end_date: string;
  is_current: boolean;
  created_at: string;
}

export interface Semester {
  semester_id: string;
  academic_year_id: string;
  name: string;
  term_order: number;
  start_date: string;
  end_date: string;
  enrollment_start: string;
  enrollment_end: string;
  is_current: boolean;
}

export interface ModerationQueueItem {
  id: string;
  title: string;
  type: string;
  status: string;
  created_at: string;
  actor_name?: string;
  reason?: string;
}

export interface AdminDashboardBundle {
  stats: AdminStats | null;
  users: AdminPagedResponse<AdminUser>;
  auditLog: AdminPagedResponse<AuditLogEntry>;
}

export interface UpdateRoleRequest {
  role: AdminRole;
}

export interface UpdateStatusRequest {
  action: 'lock' | 'unlock';
  reason?: string;
}

export interface ResetPasswordResponse {
  temp_password?: string;
  expires_at?: string;
}

export interface AcademicYearCreateRequest {
  name: string;
  start_date: string;
  end_date: string;
  is_current?: boolean;
}

export interface SemesterCreateRequest {
  academic_year_id: string;
  name: string;
  term_order: number;
  start_date: string;
  end_date: string;
  enrollment_start: string;
  enrollment_end: string;
  is_current?: boolean;
}

export interface AdminUnsupportedBoundary {
  key: string;
  evidence: AdminEndpointEvidence;
  backendPath: string;
  uiBehavior: string;
  notes: string;
}

// ============================================================================
// Endpoint constants — pinned to W0 API contract + W2 live probes
// ============================================================================

const API_V1 = '/api/v1';

export class ADMIN_ENDPOINTS {
  static readonly AUDIT_LOG: string = `${API_V1}/admin/audit-log`;
  static readonly STATS: string = `${API_V1}/admin/stats`;
  static readonly USERS: string = `${API_V1}/admin/users`;
  static USER_DETAIL(userId: string): string { return `${API_V1}/admin/users/${encodeURIComponent(userId)}`; }
  static USER_ROLE(userId: string): string { return `${API_V1}/admin/users/${encodeURIComponent(userId)}/role`; }
  static USER_STATUS(userId: string): string { return `${API_V1}/admin/users/${encodeURIComponent(userId)}/status`; }
  static USER_RESET_PASSWORD(userId: string): string { return `${API_V1}/admin/users/${encodeURIComponent(userId)}/reset-password`; }
}

export class ADMIN_ACADEMIC_ENDPOINTS {
  // Important: the real lms-core contract is not admin-prefixed for academic years.
  static readonly YEARS: string = `${API_V1}/academic-years`;
  static YEAR_DETAIL(yearId: string): string { return `${API_V1}/academic-years/${encodeURIComponent(yearId)}`; }
  static YEAR_SEMESTERS(yearId: string): string { return `${API_V1}/academic-years/${encodeURIComponent(yearId)}/semesters`; }
  static readonly SEMESTERS: string = `${API_V1}/semesters`;
  static readonly CURRENT_SEMESTER: string = `${API_V1}/semesters/current`;
  static SEMESTER_DETAIL(semesterId: string): string { return `${API_V1}/semesters/${encodeURIComponent(semesterId)}`; }
}

export class ADMIN_MODERATION_ENDPOINTS {
  // Shared moderation/community routes used by admin affordances. They are not
  // web /admin pages, so the UI labels them as shared-backend affordances.
  static readonly REPORTS: string = `${API_V1}/moderation/reports`;
  static REPORT_ACTION(reportId: string): string { return `${API_V1}/moderation/reports/${encodeURIComponent(reportId)}/action`; }
  static readonly RESOURCE_REVIEW_QUEUE: string = `${API_V1}/resources/review-queue`;
  static RESOURCE_REVIEW(resourceId: string): string { return `${API_V1}/resources/${encodeURIComponent(resourceId)}/review`; }
  static readonly NODE_PROPOSALS: string = `${API_V1}/node-proposals`;
  static NODE_PROPOSAL_VOTE(proposalId: string): string { return `${API_V1}/node-proposals/${encodeURIComponent(proposalId)}/vote`; }
}

export const ADMIN_BACKEND_BOUNDARIES: AdminUnsupportedBoundary[] = [
  {
    key: 'dashboard-stats-users-audit',
    evidence: 'real_backend',
    backendPath: '/api/v1/admin/stats, /api/v1/admin/users, /api/v1/admin/audit-log',
    uiBehavior: 'Live call path with loading/empty/error/retry/permission states.',
    notes: 'W2 probes against port 18001 returned 200 with admin Bearer token.',
  },
  {
    key: 'user-detail-status-role-reset',
    evidence: 'real_backend',
    backendPath: '/api/v1/admin/users/{id}[,/status,/role,/reset-password]',
    uiBehavior: 'Actions are visible but require explicit admin session; temporary password values must be handled ephemerally and not logged.',
    notes: 'GET detail is live on W2 backend; mutation commands are wired but not destructively exercised by host tests.',
  },
  {
    key: 'academic-years-semesters',
    evidence: 'real_backend',
    backendPath: '/api/v1/academic-years and /api/v1/semesters',
    uiBehavior: 'Admin UI uses contract-backed academic routes without /admin prefix.',
    notes: 'W2 probes returned 200 with empty data arrays; /api/v1/semesters/current returns explicit NO_CURRENT_SEMESTER when unset.',
  },
  {
    key: 'moderation-affordances',
    evidence: 'shared_non_admin_backend',
    backendPath: '/api/v1/moderation/reports, /api/v1/resources/review-queue, /api/v1/node-proposals',
    uiBehavior: 'Moderation page shows shared-backend queue boundaries; unsupported queue load failures are visible, not converted to unverified success.',
    notes: 'Web admin page count is small; Harmony keeps moderation affordances as a labeled shared-backend surface.',
  },
  {
    key: 'batch-csv-import',
    evidence: 'unsupported_boundary',
    backendPath: 'Web BatchImportPanel/lmsApi.batchImportStudents; no admin-specific W2 live probe executed.',
    uiBehavior: 'Dashboard links to user/course context and labels CSV import as deferred instead of simulating a successful import.',
    notes: 'Avoids device-only success for file upload/service worker behavior not proven in Harmony runtime.',
  },
];

// ============================================================================
// AdminApiService — request builders, response normalizers, live fetch helpers
// ============================================================================

export class AdminApiService {
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
  }

  // ---- Request builders: admin users/stats/audit ----

  buildGetAuditLogRequest(userId: string = '', limit: number = 20): BasicRequest {
    const query: string[] = [];
    if (userId.length > 0) { query.push(`user_id=${encodeURIComponent(userId)}`); }
    query.push(`limit=${limit}`);
    const suffix = query.length > 0 ? `?${query.join('&')}` : '';
    return { url: this.apiClient.buildUrl(`${ADMIN_ENDPOINTS.AUDIT_LOG}${suffix}`), headers: this.apiClient.buildHeaders() };
  }

  buildGetStatsRequest(): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.STATS), headers: this.apiClient.buildHeaders() };
  }

  buildGetUsersRequest(params?: { page?: number; page_size?: number; role?: string; status?: string; search?: string }): BasicRequest {
    const qs: string[] = [];
    if (params) {
      if (params.page !== undefined) { qs.push(`page=${params.page}`); }
      if (params.page_size !== undefined) { qs.push(`page_size=${params.page_size}`); }
      if (params.role) { qs.push(`role=${encodeURIComponent(params.role)}`); }
      if (params.status) { qs.push(`status=${encodeURIComponent(params.status)}`); }
      if (params.search) { qs.push(`search=${encodeURIComponent(params.search)}`); }
    }
    const queryStr = qs.length > 0 ? `?${qs.join('&')}` : '';
    return { url: this.apiClient.buildUrl(`${ADMIN_ENDPOINTS.USERS}${queryStr}`), headers: this.apiClient.buildHeaders() };
  }

  buildCreateUserRequest(body: Record<string, Object>): StringBodyRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USERS), headers: this.apiClient.buildHeaders(), body: body };
  }

  buildGetUserDetailRequest(userId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_DETAIL(userId)), headers: this.apiClient.buildHeaders() };
  }

  buildDeleteUserRequest(userId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_DETAIL(userId)), headers: this.apiClient.buildHeaders() };
  }

  buildUpdateRoleRequest(userId: string, role: AdminRole): StringBodyRequest {
    const body: UpdateRoleRequest = { role: role };
    return { url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_ROLE(userId)), headers: this.apiClient.buildHeaders(), body: body as Object };
  }

  buildUpdateStatusRequest(userId: string, action: 'lock' | 'unlock', reason?: string): StringBodyRequest {
    const body: UpdateStatusRequest = { action: action };
    if (reason !== undefined && reason.length > 0) { body.reason = reason; }
    return { url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_STATUS(userId)), headers: this.apiClient.buildHeaders(), body: body as Object };
  }

  buildResetPasswordRequest(userId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_RESET_PASSWORD(userId)), headers: this.apiClient.buildHeaders() };
  }

  // ---- Request builders: academic years / semesters ----

  buildAcademicYearsRequest(page: number = 1, pageSize: number = 100): BasicRequest {
    return { url: this.apiClient.buildUrl(`${ADMIN_ACADEMIC_ENDPOINTS.YEARS}?page=${page}&page_size=${pageSize}`), headers: this.apiClient.buildHeaders() };
  }

  buildCreateAcademicYearRequest(body: AcademicYearCreateRequest): StringBodyRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ACADEMIC_ENDPOINTS.YEARS), headers: this.apiClient.buildHeaders(), body: body as Object };
  }

  buildUpdateAcademicYearRequest(yearId: string, body: AcademicYearCreateRequest): StringBodyRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ACADEMIC_ENDPOINTS.YEAR_DETAIL(yearId)), headers: this.apiClient.buildHeaders(), body: body as Object };
  }

  buildDeleteAcademicYearRequest(yearId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ACADEMIC_ENDPOINTS.YEAR_DETAIL(yearId)), headers: this.apiClient.buildHeaders() };
  }

  buildSemestersRequest(page: number = 1, pageSize: number = 500): BasicRequest {
    return { url: this.apiClient.buildUrl(`${ADMIN_ACADEMIC_ENDPOINTS.SEMESTERS}?page=${page}&page_size=${pageSize}`), headers: this.apiClient.buildHeaders() };
  }

  buildYearSemestersRequest(yearId: string, page: number = 1, pageSize: number = 100): BasicRequest {
    return { url: this.apiClient.buildUrl(`${ADMIN_ACADEMIC_ENDPOINTS.YEAR_SEMESTERS(yearId)}?page=${page}&page_size=${pageSize}`), headers: this.apiClient.buildHeaders() };
  }

  buildCurrentSemesterRequest(): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ACADEMIC_ENDPOINTS.CURRENT_SEMESTER), headers: this.apiClient.buildHeaders() };
  }

  buildCreateSemesterRequest(body: SemesterCreateRequest): StringBodyRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ACADEMIC_ENDPOINTS.SEMESTERS), headers: this.apiClient.buildHeaders(), body: body as Object };
  }

  buildUpdateSemesterRequest(semesterId: string, body: SemesterCreateRequest): StringBodyRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ACADEMIC_ENDPOINTS.SEMESTER_DETAIL(semesterId)), headers: this.apiClient.buildHeaders(), body: body as Object };
  }

  buildDeleteSemesterRequest(semesterId: string): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_ACADEMIC_ENDPOINTS.SEMESTER_DETAIL(semesterId)), headers: this.apiClient.buildHeaders() };
  }

  // ---- Request builders: moderation/shared admin affordances ----

  buildModerationReportsRequest(): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_MODERATION_ENDPOINTS.REPORTS), headers: this.apiClient.buildHeaders() };
  }

  buildModerationActionRequest(reportId: string, action: string, reason: string = ''): StringBodyRequest {
    const body: Record<string, Object> = { action: action };
    if (reason.length > 0) { body.reason = reason; }
    return { url: this.apiClient.buildUrl(ADMIN_MODERATION_ENDPOINTS.REPORT_ACTION(reportId)), headers: this.apiClient.buildHeaders(), body: body };
  }

  buildResourceReviewQueueRequest(): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_MODERATION_ENDPOINTS.RESOURCE_REVIEW_QUEUE), headers: this.apiClient.buildHeaders() };
  }

  buildNodeProposalsRequest(): BasicRequest {
    return { url: this.apiClient.buildUrl(ADMIN_MODERATION_ENDPOINTS.NODE_PROPOSALS), headers: this.apiClient.buildHeaders() };
  }

  // ---- Live fetch helpers used by pages ----

  async fetchDashboardBundle(page: number = 1, pageSize: number = 20): Promise<AdminDataResult<AdminDashboardBundle>> {
    const statsResult = await this.fetchStats();
    const usersResult = await this.fetchUsers(page, pageSize);
    const auditResult = await this.fetchAuditLog('', 20);
    const bundle: AdminDashboardBundle = {
      stats: statsResult.data,
      users: usersResult.data ?? this.emptyPage<AdminUser>('unknown'),
      auditLog: auditResult.data ?? this.emptyPage<AuditLogEntry>('unknown'),
    };
    if (statsResult.ok || usersResult.ok || auditResult.ok) {
      return this.success(bundle, 200, 'Admin dashboard loaded from contract-backed endpoints.', '/api/v1/admin/stats + /api/v1/admin/users + /api/v1/admin/audit-log');
    }
    return this.failure<AdminDashboardBundle>(usersResult.status || statsResult.status || auditResult.status, 'Unable to load admin dashboard.', usersResult.error ?? statsResult.error ?? auditResult.error, '/api/v1/admin/*');
  }

  async fetchStats(): Promise<AdminDataResult<AdminStats>> {
    const req = this.buildGetStatsRequest();
    const resp = await this.send('GET', req.url, req.headers);
    if (!this.isOk(resp)) { return this.fromFailure<AdminStats>(resp, ADMIN_ENDPOINTS.STATS); }
    const obj = this.parseObject(resp);
    const stats: AdminStats = {
      user_count: this.numberField(obj, 'user_count'),
      course_count: this.numberField(obj, 'course_count'),
      resource_count: this.numberField(obj, 'resource_count'),
      weekly_active: this.numberField(obj, 'weekly_active'),
      weekly_xapi_events: this.optionalNumberField(obj, 'weekly_xapi_events'),
    };
    return this.success(stats, resp!.status, 'Admin stats loaded.', ADMIN_ENDPOINTS.STATS);
  }

  async fetchUsers(page: number = 1, pageSize: number = 20, search: string = ''): Promise<AdminDataResult<AdminPagedResponse<AdminUser>>> {
    const req = this.buildGetUsersRequest({ page: page, page_size: pageSize, search: search });
    const resp = await this.send('GET', req.url, req.headers);
    if (!this.isOk(resp)) { return this.fromFailure<AdminPagedResponse<AdminUser>>(resp, ADMIN_ENDPOINTS.USERS); }
    const data = this.normalizePagedUsers(this.parseObject(resp));
    return this.success(data, resp!.status, data.items.length === 0 ? 'No users returned.' : 'Admin users loaded.', ADMIN_ENDPOINTS.USERS);
  }

  async fetchUserDetail(userId: string): Promise<AdminDataResult<AdminUser>> {
    const req = this.buildGetUserDetailRequest(userId);
    const resp = await this.send('GET', req.url, req.headers);
    if (!this.isOk(resp)) { return this.fromFailure<AdminUser>(resp, ADMIN_ENDPOINTS.USER_DETAIL('{id}')); }
    return this.success(this.normalizeUser(this.parseObject(resp)), resp!.status, 'User detail loaded.', ADMIN_ENDPOINTS.USER_DETAIL('{id}'));
  }

  async fetchAuditLog(userId: string = '', limit: number = 20): Promise<AdminDataResult<AdminPagedResponse<AuditLogEntry>>> {
    const req = this.buildGetAuditLogRequest(userId, limit);
    const resp = await this.send('GET', req.url, req.headers);
    if (!this.isOk(resp)) { return this.fromFailure<AdminPagedResponse<AuditLogEntry>>(resp, ADMIN_ENDPOINTS.AUDIT_LOG); }
    return this.success(this.normalizePagedAudit(this.parseObject(resp)), resp!.status, 'Audit log loaded.', ADMIN_ENDPOINTS.AUDIT_LOG);
  }

  async fetchAcademicYears(): Promise<AdminDataResult<AdminPagedResponse<AcademicYear>>> {
    const req = this.buildAcademicYearsRequest();
    const resp = await this.send('GET', req.url, req.headers);
    if (!this.isOk(resp)) { return this.fromFailure<AdminPagedResponse<AcademicYear>>(resp, ADMIN_ACADEMIC_ENDPOINTS.YEARS); }
    const data = this.normalizePagedAcademicYears(this.parseObject(resp));
    return this.success(data, resp!.status, data.items.length === 0 ? 'No academic years configured.' : 'Academic years loaded.', ADMIN_ACADEMIC_ENDPOINTS.YEARS);
  }

  async fetchSemesters(): Promise<AdminDataResult<AdminPagedResponse<Semester>>> {
    const req = this.buildSemestersRequest();
    const resp = await this.send('GET', req.url, req.headers);
    if (!this.isOk(resp)) { return this.fromFailure<AdminPagedResponse<Semester>>(resp, ADMIN_ACADEMIC_ENDPOINTS.SEMESTERS); }
    const data = this.normalizePagedSemesters(this.parseObject(resp));
    return this.success(data, resp!.status, data.items.length === 0 ? 'No semesters configured.' : 'Semesters loaded.', ADMIN_ACADEMIC_ENDPOINTS.SEMESTERS);
  }

  async fetchModerationQueue(): Promise<AdminDataResult<AdminPagedResponse<ModerationQueueItem>>> {
    const req = this.buildModerationReportsRequest();
    const resp = await this.send('GET', req.url, req.headers);
    if (!this.isOk(resp)) { return this.fromFailure<AdminPagedResponse<ModerationQueueItem>>(resp, ADMIN_MODERATION_ENDPOINTS.REPORTS); }
    return this.success(this.normalizePagedModeration(this.parseObject(resp)), resp!.status, 'Moderation reports loaded.', ADMIN_MODERATION_ENDPOINTS.REPORTS);
  }

  async updateUserRole(userId: string, role: AdminRole): Promise<AdminActionResult> {
    const req = this.buildUpdateRoleRequest(userId, role);
    return this.action('PATCH', req.url, req.headers, req.body, ADMIN_ENDPOINTS.USER_ROLE('{id}'), 'User role updated by backend.');
  }

  async updateUserStatus(userId: string, action: 'lock' | 'unlock', reason: string = ''): Promise<AdminActionResult> {
    const req = this.buildUpdateStatusRequest(userId, action, reason);
    return this.action('PATCH', req.url, req.headers, req.body, ADMIN_ENDPOINTS.USER_STATUS('{id}'), `User ${action} request accepted by backend.`);
  }

  async resetUserPassword(userId: string): Promise<AdminActionResult> {
    const req = this.buildResetPasswordRequest(userId);
    // Do not expose temp_password in UI/log artifacts; caller shows a generic success.
    return this.action('POST', req.url, req.headers, null, ADMIN_ENDPOINTS.USER_RESET_PASSWORD('{id}'), 'Temporary password generated by backend; value intentionally hidden from logs.');
  }

  async createAcademicYear(body: AcademicYearCreateRequest): Promise<AdminActionResult> {
    const req = this.buildCreateAcademicYearRequest(body);
    return this.action('POST', req.url, req.headers, req.body, ADMIN_ACADEMIC_ENDPOINTS.YEARS, 'Academic year created by backend.');
  }

  async createSemester(body: SemesterCreateRequest): Promise<AdminActionResult> {
    const req = this.buildCreateSemesterRequest(body);
    return this.action('POST', req.url, req.headers, req.body, ADMIN_ACADEMIC_ENDPOINTS.SEMESTERS, 'Semester created by backend.');
  }

  // ---- Normalizers intentionally exported through instance for host/static tests ----

  normalizePagedUsers(obj: Record<string, Object>): AdminPagedResponse<AdminUser> {
    const source = this.arrayField(obj, 'items').length > 0 || obj['items'] !== undefined ? 'items' : (obj['data'] !== undefined ? 'data' : 'unknown');
    const rawItems = source === 'items' ? this.arrayField(obj, 'items') : this.arrayField(obj, 'data');
    const items: AdminUser[] = rawItems.map((item: Object) => this.normalizeUser(item as Record<string, Object>));
    return this.pageFromObject<AdminUser>(obj, items, source);
  }

  normalizePagedAudit(obj: Record<string, Object>): AdminPagedResponse<AuditLogEntry> {
    const source = this.arrayField(obj, 'items').length > 0 || obj['items'] !== undefined ? 'items' : (obj['data'] !== undefined ? 'data' : 'unknown');
    const rawItems = source === 'items' ? this.arrayField(obj, 'items') : this.arrayField(obj, 'data');
    const items: AuditLogEntry[] = rawItems.map((item: Object) => {
      const row = item as Record<string, Object>;
      return {
        id: this.stringField(row, 'id'),
        timestamp: this.stringField(row, 'timestamp', this.stringField(row, 'created_at')),
        action: this.stringField(row, 'action', this.stringField(row, 'event_type')),
        admin_name: this.stringField(row, 'admin_name', this.stringField(row, 'actor_name')),
        detail: this.stringField(row, 'detail', this.stringField(row, 'message')),
      };
    });
    return this.pageFromObject<AuditLogEntry>(obj, items, source);
  }

  normalizePagedAcademicYears(obj: Record<string, Object>): AdminPagedResponse<AcademicYear> {
    const rawItems = this.arrayField(obj, 'data');
    const items: AcademicYear[] = rawItems.map((item: Object) => {
      const row = item as Record<string, Object>;
      return {
        academic_year_id: this.stringField(row, 'academic_year_id', this.stringField(row, 'id')),
        name: this.stringField(row, 'name'),
        start_date: this.stringField(row, 'start_date'),
        end_date: this.stringField(row, 'end_date'),
        is_current: this.booleanField(row, 'is_current'),
        created_at: this.stringField(row, 'created_at'),
      };
    });
    return this.pageFromObject<AcademicYear>(obj, items, 'data');
  }

  normalizePagedSemesters(obj: Record<string, Object>): AdminPagedResponse<Semester> {
    const rawItems = this.arrayField(obj, 'data');
    const items: Semester[] = rawItems.map((item: Object) => this.normalizeSemester(item as Record<string, Object>));
    return this.pageFromObject<Semester>(obj, items, 'data');
  }

  normalizePagedModeration(obj: Record<string, Object>): AdminPagedResponse<ModerationQueueItem> {
    const source = this.arrayField(obj, 'items').length > 0 || obj['items'] !== undefined ? 'items' : (obj['data'] !== undefined ? 'data' : 'unknown');
    const rawItems = source === 'items' ? this.arrayField(obj, 'items') : this.arrayField(obj, 'data');
    const items: ModerationQueueItem[] = rawItems.map((item: Object) => {
      const row = item as Record<string, Object>;
      return {
        id: this.stringField(row, 'id', this.stringField(row, 'report_id')),
        title: this.stringField(row, 'title', this.stringField(row, 'content_title')),
        type: this.stringField(row, 'type', this.stringField(row, 'category')),
        status: this.stringField(row, 'status', 'pending'),
        created_at: this.stringField(row, 'created_at'),
        actor_name: this.stringField(row, 'actor_name'),
        reason: this.stringField(row, 'reason'),
      };
    });
    return this.pageFromObject<ModerationQueueItem>(obj, items, source);
  }

  // ---- Private helpers ----

  private async send(method: string, url: string, headers: ApiHeaders, body: Object | null = null): Promise<ApiResponse | null> {
    try {
      return await this.apiClient.sendHttpRequest(method, url, headers, body);
    } catch (_) {
      return null;
    }
  }

  private async action(method: string, url: string, headers: ApiHeaders, body: Object | null, evidencePath: string, successMessage: string): Promise<AdminActionResult> {
    const resp = await this.send(method, url, headers, body);
    if (resp === null) {
      return { ok: false, status: 0, state: AdminDataState.OFFLINE, message: 'Backend unavailable. Please retry.', error: this.offlineError(), evidencePath: evidencePath };
    }
    if (resp.status >= 200 && resp.status < 300) {
      return { ok: true, status: resp.status, state: AdminDataState.SUCCESS, message: successMessage, error: null, evidencePath: evidencePath };
    }
    const ui = this.apiClient.normalizeError(resp.status, resp.body);
    return { ok: false, status: resp.status, state: this.stateForStatus(resp.status), message: ui.userMessage, error: ui, evidencePath: evidencePath };
  }

  private isOk(resp: ApiResponse | null): boolean {
    return resp !== null && resp.status >= 200 && resp.status < 300;
  }

  private parseObject(resp: ApiResponse | null): Record<string, Object> {
    if (resp === null || resp.body === null || resp.body.raw.length === 0) {
      return {};
    }
    try {
      return JSON.parse(resp.body.raw) as Record<string, Object>;
    } catch (_) {
      return {};
    }
  }

  private success<T>(data: T, status: number, message: string, evidencePath: string): AdminDataResult<T> {
    return { ok: true, status: status, data: data, state: AdminDataState.SUCCESS, error: null, message: message, evidencePath: evidencePath };
  }

  private failure<T>(status: number, message: string, error: UiErrorState | null, evidencePath: string): AdminDataResult<T> {
    return { ok: false, status: status, data: null, state: this.stateForStatus(status), error: error, message: message, evidencePath: evidencePath };
  }

  private fromFailure<T>(resp: ApiResponse | null, evidencePath: string): AdminDataResult<T> {
    if (resp === null) {
      return this.failure<T>(0, 'Backend unavailable. Please retry.', this.offlineError(), evidencePath);
    }
    const ui = this.apiClient.normalizeError(resp.status, resp.body);
    return this.failure<T>(resp.status, ui.userMessage, ui, evidencePath);
  }

  private stateForStatus(status: number): AdminDataState {
    if (status === 0) { return AdminDataState.OFFLINE; }
    if (status === 401 || status === 403) { return AdminDataState.PERMISSION; }
    return AdminDataState.ERROR;
  }

  private offlineError(): UiErrorState {
    return { tier: ErrorDisplayTier.FULL_SCREEN, userMessage: 'Backend unavailable. Please check network and retry.', actionLabel: 'Retry', shouldRetry: true };
  }

  private emptyPage<T>(envelope: 'items' | 'data' | 'unknown'): AdminPagedResponse<T> {
    return { items: [], page: 1, pageSize: 0, total: 0, totalPages: 0, envelope: envelope };
  }

  private pageFromObject<T>(obj: Record<string, Object>, items: T[], envelope: 'items' | 'data' | 'unknown'): AdminPagedResponse<T> {
    const page = this.numberField(obj, 'page', 1);
    const pageSize = this.numberField(obj, 'page_size', this.numberField(obj, 'pageSize', items.length));
    let total = this.numberField(obj, 'total', -1);
    if (total < 0) { total = this.numberField(obj, 'total_items', items.length); }
    const totalPages = this.numberField(obj, 'total_pages', pageSize > 0 ? Math.ceil(total / pageSize) : 0);
    return { items: items, page: page, pageSize: pageSize, total: total, totalPages: totalPages, envelope: envelope };
  }

  private normalizeUser(obj: Record<string, Object>): AdminUser {
    const status = this.stringField(obj, 'status', this.stringField(obj, 'account_status', 'unknown')) as AdminUserStatus;
    const created = this.stringField(obj, 'registered_at', this.stringField(obj, 'created_at'));
    return {
      id: this.stringField(obj, 'id', this.stringField(obj, 'user_id')),
      name: this.stringField(obj, 'name', this.stringField(obj, 'full_name')),
      email: this.stringField(obj, 'email'),
      role: this.stringField(obj, 'role', 'student') as AdminRole,
      status: status,
      account_status: this.stringField(obj, 'account_status'),
      registered_at: created,
      created_at: this.stringField(obj, 'created_at'),
      last_active_at: this.nullableStringField(obj, 'last_active_at', this.nullableStringField(obj, 'last_login_at', null)),
      last_login_at: this.nullableStringField(obj, 'last_login_at', null),
      locked_reason: this.nullableStringField(obj, 'locked_reason', null),
    };
  }

  private normalizeSemester(obj: Record<string, Object>): Semester {
    return {
      semester_id: this.stringField(obj, 'semester_id', this.stringField(obj, 'id')),
      academic_year_id: this.stringField(obj, 'academic_year_id'),
      name: this.stringField(obj, 'name'),
      term_order: this.numberField(obj, 'term_order', 0),
      start_date: this.stringField(obj, 'start_date'),
      end_date: this.stringField(obj, 'end_date'),
      enrollment_start: this.stringField(obj, 'enrollment_start'),
      enrollment_end: this.stringField(obj, 'enrollment_end'),
      is_current: this.booleanField(obj, 'is_current'),
    };
  }

  private stringField(obj: Record<string, Object>, key: string, fallback: string = ''): string {
    const value = obj[key];
    if (value === undefined || value === null) { return fallback; }
    return `${value}`;
  }

  private nullableStringField(obj: Record<string, Object>, key: string, fallback: string | null = null): string | null {
    const value = obj[key];
    if (value === undefined || value === null) { return fallback; }
    const text = `${value}`;
    return text.length === 0 ? fallback : text;
  }

  private numberField(obj: Record<string, Object>, key: string, fallback: number = 0): number {
    const value = obj[key];
    if (typeof value === 'number') { return value; }
    if (typeof value === 'string') {
      const parsed = Number(value);
      return Number.isFinite(parsed) ? parsed : fallback;
    }
    return fallback;
  }

  private optionalNumberField(obj: Record<string, Object>, key: string): number | null {
    const value = obj[key];
    if (value === undefined || value === null) { return null; }
    if (typeof value === 'number') { return value; }
    if (typeof value === 'string') {
      const parsed = Number(value);
      return Number.isFinite(parsed) ? parsed : null;
    }
    return null;
  }

  private booleanField(obj: Record<string, Object>, key: string, fallback: boolean = false): boolean {
    const value = obj[key];
    if (typeof value === 'boolean') { return value; }
    if (typeof value === 'string') { return value === 'true' || value === '1'; }
    if (typeof value === 'number') { return value === 1; }
    return fallback;
  }

  private arrayField(obj: Record<string, Object>, key: string): Object[] {
    const value = obj[key];
    if (Array.isArray(value)) { return value as Object[]; }
    return [];
  }
}
