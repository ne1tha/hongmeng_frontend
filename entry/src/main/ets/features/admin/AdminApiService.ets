// AdminApiService.ets — W2 admin phone lane: Admin API client extensions.
//
// Extends the W1 foundation ApiClient with admin-specific endpoint builders
// and DTO types for all 7 assigned admin API rows.
//
// Rows covered: api-admin-audit-log, api-admin-stats, api-admin-users,
//   api-admin-users-id, api-admin-users-id-role, api-admin-users-id-status,
//   api-admin-users-id-reset-password
//
// Evidence ceiling: host/static + NetworkKit adapter shape.
// ApiClient.sendHttpRequest is implemented with HarmonyOS NetworkKit; DevEco
// emulator/runtime proof is still required before claiming full mobile parity.

import { ApiClient } from '../../common/ApiClient';

// ============================================================================
// Admin DTO types — mirrors web backend contract shapes
// ============================================================================

export interface AdminStats {
  user_count: number;
  course_count: number;
  resource_count: number;
  weekly_active: number;
  weekly_xapi_events?: number;
}

export interface AdminUser {
  id: string;
  name: string;
  email: string;
  role: 'student' | 'teacher' | 'admin';
  status: 'active' | 'locked' | 'deleted';
  registered_at: string;
  last_active_at: string | null;
  locked_reason?: string | null;
}

export interface AdminUserListResponse {
  data: AdminUser[];
  pagination: {
    page: number;
    page_size: number;
    total_items: number;
    total_pages: number;
  };
}

export interface AuditLogEntry {
  id: string;
  timestamp: string;
  action: string;
  admin_name: string;
  detail: string;
}

export interface AuditLogResponse {
  data: AuditLogEntry[];
  pagination: {
    page: number;
    page_size: number;
    total_items: number;
    total_pages: number;
  };
}

export interface UpdateRoleRequest {
  role: 'student' | 'teacher' | 'admin';
}

export interface UpdateStatusRequest {
  action: 'lock' | 'unlock';
  reason?: string;
}

export interface ResetPasswordResponse {
  temp_password: string;
}

// ============================================================================
// Admin API endpoint constants
// ============================================================================

const API_V1 = '/api/v1';

export const ADMIN_ENDPOINTS = {
  AUDIT_LOG: `${API_V1}/admin/audit-log`,
  STATS: `${API_V1}/admin/stats`,
  USERS: `${API_V1}/admin/users`,
  USER_DETAIL: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}`,
  USER_ROLE: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}/role`,
  USER_STATUS: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}/status`,
  USER_RESET_PASSWORD: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}/reset-password`,
} as const;

// ============================================================================
// AdminApiService — wraps ApiClient with admin-specific request builders
// ============================================================================

export class AdminApiService {
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
  }

  // ---- Audit log ----

  buildGetAuditLogRequest(userId: string, limit: number = 20): {
    url: string;
    headers: Record<string, string>;
  } {
    const query = `?user_id=${encodeURIComponent(userId)}&limit=${limit}`;
    return {
      url: this.apiClient.buildUrl(`${ADMIN_ENDPOINTS.AUDIT_LOG}${query}`),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // ---- Stats ----

  buildGetStatsRequest(): {
    url: string;
    headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.STATS),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // ---- Users ----

  /** GET /admin/users — list users with optional filters. */
  buildGetUsersRequest(params?: {
    page?: number;
    page_size?: number;
    role?: string;
    status?: string;
    search?: string;
  }): { url: string; headers: Record<string, string> } {
    const qs: string[] = [];
    if (params) {
      if (params.page !== undefined) { qs.push(`page=${params.page}`); }
      if (params.page_size !== undefined) { qs.push(`page_size=${params.page_size}`); }
      if (params.role) { qs.push(`role=${encodeURIComponent(params.role)}`); }
      if (params.status) { qs.push(`status=${encodeURIComponent(params.status)}`); }
      if (params.search) { qs.push(`search=${encodeURIComponent(params.search)}`); }
    }
    const queryStr = qs.length > 0 ? `?${qs.join('&')}` : '';
    return {
      url: this.apiClient.buildUrl(`${ADMIN_ENDPOINTS.USERS}${queryStr}`),
      headers: this.apiClient.buildHeaders(),
    };
  }

  /** POST /admin/users — create a new user. */
  buildCreateUserRequest(body: Record<string, Object>): {
    url: string;
    headers: Record<string, string>;
    body: Record<string, Object>;
  } {
    return {
      url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USERS),
      headers: this.apiClient.buildHeaders(),
      body,
    };
  }

  // ---- User detail ----

  /** GET /admin/users/{id} — get user detail. */
  buildGetUserDetailRequest(userId: string): {
    url: string;
    headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_DETAIL(userId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  /** DELETE /admin/users/{id} — soft-delete a user. */
  buildDeleteUserRequest(userId: string): {
    url: string;
    headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_DETAIL(userId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // ---- User role ----

  /** PATCH /admin/users/{id}/role — update user role. */
  buildUpdateRoleRequest(userId: string, role: 'student' | 'teacher' | 'admin'): {
    url: string;
    headers: Record<string, string>;
    body: UpdateRoleRequest;
  } {
    return {
      url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_ROLE(userId)),
      headers: this.apiClient.buildHeaders(),
      body: { role },
    };
  }

  // ---- User status ----

  /** PATCH /admin/users/{id}/status — lock/unlock user account. */
  buildUpdateStatusRequest(userId: string, action: 'lock' | 'unlock', reason?: string): {
    url: string;
    headers: Record<string, string>;
    body: UpdateStatusRequest;
  } {
    const body: UpdateStatusRequest = { action };
    if (reason) { body.reason = reason; }
    return {
      url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_STATUS(userId)),
      headers: this.apiClient.buildHeaders(),
      body,
    };
  }

  // ---- Reset password ----

  /** POST /admin/users/{id}/reset-password — generate temp password. */
  buildResetPasswordRequest(userId: string): {
    url: string;
    headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(ADMIN_ENDPOINTS.USER_RESET_PASSWORD(userId)),
      headers: this.apiClient.buildHeaders(),
    };
  }
}
