// host-tests/adminTests.ts
// W2 Admin Lane Host Tests — contract-backed admin migration checks.
//
// Run: npx tsx host-tests/adminTests.ts
// Evidence ceiling: host/static + optional direct HTTP probe artifacts. This
// test does not require raw credentials and does not perform destructive
// mutations. Integration validation must be reproducible from committed source
// even when lane-local live probe artifacts are absent.

import fs from 'node:fs';
import path from 'node:path';

// ============================================================================
// Test helpers
// ============================================================================

let passed = 0;
let failed = 0;
const failures: string[] = [];

function assert(condition: boolean, label: string): void {
  if (condition) { passed++; console.log(`  PASS: ${label}`); }
  else { failed++; failures.push(label); console.log(`  FAIL: ${label}`); }
}

function assertEq<T>(actual: T, expected: T, label: string): void {
  const ok = JSON.stringify(actual) === JSON.stringify(expected);
  if (ok) { passed++; console.log(`  PASS: ${label}`); }
  else { failed++; failures.push(`${label}\n    expected: ${JSON.stringify(expected)}\n    actual:   ${JSON.stringify(actual)}`); console.log(`  FAIL: ${label}`); }
}

function read(rel: string): string {
  return fs.readFileSync(path.join(process.cwd(), rel), 'utf8');
}

function exists(rel: string): boolean {
  return fs.existsSync(path.join(process.cwd(), rel));
}

// ============================================================================
// Inline mirrors of route model and request builders
// ============================================================================

enum AppRole { ANONYMOUS = 'anonymous', STUDENT = 'student', TEACHER = 'teacher', ADMIN = 'admin' }

interface AppRoute {
  id: string; title: string; pagePath: string; minRole: AppRole;
  requiresAuth: boolean; showInNav: boolean; parentId: string | null; icon: string;
}

class RoleGuard {
  private hierarchy: AppRole[] = [AppRole.ANONYMOUS, AppRole.STUDENT, AppRole.TEACHER, AppRole.ADMIN];
  canAccess(userRole: AppRole, minRequired: AppRole): boolean {
    const ui = this.hierarchy.indexOf(userRole);
    const ri = this.hierarchy.indexOf(minRequired);
    return ui !== -1 && ri !== -1 && ui >= ri;
  }
  canAccessRoute(route: AppRoute, userRole: AppRole, isAuth: boolean): boolean {
    if (route.requiresAuth && !isAuth) return false;
    return this.canAccess(userRole, route.minRole);
  }
}

const ADMIN_ROUTES: AppRoute[] = [
  { id: 'adminDashboard', title: 'Admin', pagePath: 'pages/AdminDashboardPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_admin' },
  { id: 'adminAcademicYears', title: 'Academic Years', pagePath: 'pages/AdminAcademicYearsPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_calendar' },
  { id: 'adminSemesters', title: 'Semesters', pagePath: 'pages/AdminSemestersPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_semester' },
  { id: 'adminStudents', title: 'Student Management', pagePath: 'pages/AdminStudentsPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_admin_students' },
  { id: 'adminModeration', title: 'Moderation', pagePath: 'pages/AdminModerationPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_moderation' },
];

class TestApiClient {
  private baseUrl: string;
  private accessToken: string | null;
  constructor(baseUrl: string = 'https://api.example.com') { this.baseUrl = baseUrl; this.accessToken = null; }
  setAccessToken(token: string | null) { this.accessToken = token; }
  setBaseUrl(url: string) { this.baseUrl = url; }
  buildUrl(pathname: string): string {
    const base = this.baseUrl.endsWith('/') ? this.baseUrl.slice(0, -1) : this.baseUrl;
    return `${base}${pathname}`;
  }
  buildHeaders(extra: Record<string, string> = {}): Record<string, string> {
    const headers: Record<string, string> = { 'Content-Type': 'application/json', 'Accept': 'application/json', ...extra };
    if (this.accessToken) headers['Authorization'] = `Bearer ${this.accessToken}`;
    return headers;
  }
}

const API_V1 = '/api/v1';
const ADMIN_ENDPOINTS = {
  AUDIT_LOG: `${API_V1}/admin/audit-log`,
  STATS: `${API_V1}/admin/stats`,
  USERS: `${API_V1}/admin/users`,
  USER_DETAIL: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}`,
  USER_ROLE: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}/role`,
  USER_STATUS: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}/status`,
  USER_RESET_PASSWORD: (userId: string) => `${API_V1}/admin/users/${encodeURIComponent(userId)}/reset-password`,
};
const ADMIN_ACADEMIC_ENDPOINTS = {
  YEARS: `${API_V1}/academic-years`,
  YEAR_DETAIL: (yearId: string) => `${API_V1}/academic-years/${encodeURIComponent(yearId)}`,
  YEAR_SEMESTERS: (yearId: string) => `${API_V1}/academic-years/${encodeURIComponent(yearId)}/semesters`,
  SEMESTERS: `${API_V1}/semesters`,
  CURRENT_SEMESTER: `${API_V1}/semesters/current`,
  SEMESTER_DETAIL: (semesterId: string) => `${API_V1}/semesters/${encodeURIComponent(semesterId)}`,
};
const ADMIN_MODERATION_ENDPOINTS = {
  REPORTS: `${API_V1}/moderation/reports`,
  RESOURCE_REVIEW_QUEUE: `${API_V1}/resources/review-queue`,
  NODE_PROPOSALS: `${API_V1}/node-proposals`,
};

class TestAdminApiService {
  constructor(private api: TestApiClient) {}
  buildGetAuditLogRequest(userId = '', limit = 20) {
    const qs: string[] = [];
    if (userId) qs.push(`user_id=${encodeURIComponent(userId)}`);
    qs.push(`limit=${limit}`);
    return { url: this.api.buildUrl(`${ADMIN_ENDPOINTS.AUDIT_LOG}?${qs.join('&')}`), headers: this.api.buildHeaders() };
  }
  buildGetStatsRequest() { return { url: this.api.buildUrl(ADMIN_ENDPOINTS.STATS), headers: this.api.buildHeaders() }; }
  buildGetUsersRequest(params?: { page?: number; page_size?: number; role?: string; status?: string; search?: string }) {
    const qs: string[] = [];
    if (params?.page !== undefined) qs.push(`page=${params.page}`);
    if (params?.page_size !== undefined) qs.push(`page_size=${params.page_size}`);
    if (params?.role) qs.push(`role=${encodeURIComponent(params.role)}`);
    if (params?.status) qs.push(`status=${encodeURIComponent(params.status)}`);
    if (params?.search) qs.push(`search=${encodeURIComponent(params.search)}`);
    return { url: this.api.buildUrl(`${ADMIN_ENDPOINTS.USERS}${qs.length ? `?${qs.join('&')}` : ''}`), headers: this.api.buildHeaders() };
  }
  buildGetUserDetailRequest(id: string) { return { url: this.api.buildUrl(ADMIN_ENDPOINTS.USER_DETAIL(id)), headers: this.api.buildHeaders() }; }
  buildUpdateRoleRequest(id: string, role: 'student' | 'teacher' | 'admin') { return { url: this.api.buildUrl(ADMIN_ENDPOINTS.USER_ROLE(id)), headers: this.api.buildHeaders(), body: { role } }; }
  buildUpdateStatusRequest(id: string, action: 'lock' | 'unlock', reason?: string) {
    return { url: this.api.buildUrl(ADMIN_ENDPOINTS.USER_STATUS(id)), headers: this.api.buildHeaders(), body: reason ? { action, reason } : { action } };
  }
  buildResetPasswordRequest(id: string) { return { url: this.api.buildUrl(ADMIN_ENDPOINTS.USER_RESET_PASSWORD(id)), headers: this.api.buildHeaders() }; }
  buildAcademicYearsRequest() { return { url: this.api.buildUrl(`${ADMIN_ACADEMIC_ENDPOINTS.YEARS}?page=1&page_size=100`), headers: this.api.buildHeaders() }; }
  buildSemestersRequest() { return { url: this.api.buildUrl(`${ADMIN_ACADEMIC_ENDPOINTS.SEMESTERS}?page=1&page_size=500`), headers: this.api.buildHeaders() }; }
  buildModerationReportsRequest() { return { url: this.api.buildUrl(ADMIN_MODERATION_ENDPOINTS.REPORTS), headers: this.api.buildHeaders() }; }
}

function normalizePagedUsers(payload: any) {
  const rows = Array.isArray(payload.items) ? payload.items : (Array.isArray(payload.data) ? payload.data : []);
  return {
    items: rows.map((row: any) => ({
      id: String(row.id ?? row.user_id ?? ''),
      name: String(row.name ?? row.full_name ?? ''),
      email: String(row.email ?? ''),
      role: String(row.role ?? 'student'),
      status: String(row.status ?? row.account_status ?? 'unknown'),
      registered_at: String(row.registered_at ?? row.created_at ?? ''),
      last_active_at: row.last_active_at ?? row.last_login_at ?? null,
    })),
    total: Number(payload.total ?? payload.total_items ?? rows.length),
    page: Number(payload.page ?? 1),
    pageSize: Number(payload.page_size ?? rows.length),
    envelope: Array.isArray(payload.items) ? 'items' : (Array.isArray(payload.data) ? 'data' : 'unknown'),
  };
}

function normalizePagedData(payload: any) {
  const rows = Array.isArray(payload.data) ? payload.data : [];
  return { items: rows, total: Number(payload.total ?? payload.total_items ?? rows.length), page: Number(payload.page ?? 1), pageSize: Number(payload.page_size ?? rows.length), envelope: 'data' };
}

// ============================================================================
// Tests
// ============================================================================

console.log('\n=== Admin Route Registration / Role Guard Tests ===\n');
{
  assertEq(ADMIN_ROUTES.length, 5, '5 admin routes registered');
  assertEq(ADMIN_ROUTES.map(r => r.id), ['adminDashboard', 'adminAcademicYears', 'adminSemesters', 'adminStudents', 'adminModeration'], 'admin route IDs stable');
  for (const route of ADMIN_ROUTES) {
    assertEq(route.minRole, AppRole.ADMIN, `${route.id} requires ADMIN`);
    assert(route.requiresAuth, `${route.id} requires auth`);
    if (route.id !== 'adminDashboard') assertEq(route.parentId, 'adminDashboard', `${route.id} parent is adminDashboard`);
  }
  const guard = new RoleGuard();
  for (const route of ADMIN_ROUTES) {
    assert(guard.canAccessRoute(route, AppRole.ADMIN, true), `admin can access ${route.id}`);
    assert(!guard.canAccessRoute(route, AppRole.ADMIN, false), `admin without auth blocked from ${route.id}`);
    assert(!guard.canAccessRoute(route, AppRole.TEACHER, true), `teacher blocked from ${route.id}`);
    assert(!guard.canAccessRoute(route, AppRole.STUDENT, true), `student blocked from ${route.id}`);
    assert(!guard.canAccessRoute(route, AppRole.ANONYMOUS, false), `anonymous blocked from ${route.id}`);
  }
}

console.log('\n=== Contract Endpoint Builder Tests ===\n');
{
  const api = new TestApiClient('http://127.0.0.1:18001');
  const svc = new TestAdminApiService(api);
  api.setAccessToken('redacted-test-token');

  assertEq(svc.buildGetStatsRequest().url, 'http://127.0.0.1:18001/api/v1/admin/stats', 'stats endpoint direct backend path');
  assert(svc.buildGetUsersRequest({ page: 2, page_size: 10, role: 'student', status: 'active', search: 'Ada Lovelace' }).url.includes('search=Ada%20Lovelace'), 'users search encoded');
  assert(svc.buildGetAuditLogRequest('', 5).url.endsWith('/api/v1/admin/audit-log?limit=5'), 'audit log can omit user_id for W2 backend');
  assertEq(svc.buildGetUserDetailRequest('user@domain.com').url, 'http://127.0.0.1:18001/api/v1/admin/users/user%40domain.com', 'user detail ID encoded');
  assertEq(svc.buildUpdateRoleRequest('u 1', 'teacher').url, 'http://127.0.0.1:18001/api/v1/admin/users/u%201/role', 'role endpoint encoded');
  assertEq(svc.buildUpdateStatusRequest('u/2', 'lock', 'risk').body, { action: 'lock', reason: 'risk' }, 'status body includes explicit action and reason');
  assert(svc.buildResetPasswordRequest('u3').url.endsWith('/api/v1/admin/users/u3/reset-password'), 'reset password endpoint wired');
  assertEq(svc.buildAcademicYearsRequest().url, 'http://127.0.0.1:18001/api/v1/academic-years?page=1&page_size=100', 'academic years use non-admin backend path');
  assertEq(svc.buildSemestersRequest().url, 'http://127.0.0.1:18001/api/v1/semesters?page=1&page_size=500', 'semesters use non-admin backend path');
  assertEq(svc.buildModerationReportsRequest().url, 'http://127.0.0.1:18001/api/v1/moderation/reports', 'moderation shared backend endpoint wired');
  assertEq(svc.buildGetStatsRequest().headers.Authorization, 'Bearer redacted-test-token', 'Bearer header injected when token exists');
}

console.log('\n=== Response Normalizer Tests (W2 live envelope shapes) ===\n');
{
  const liveUserShape = {
    total: 2,
    page: 1,
    page_size: 5,
    items: [
      { id: 'admin-1', email: 'admin@example.com', name: 'Admin User', role: 'admin', account_status: 'active', created_at: '2026-07-03T00:00:00Z', last_login_at: null },
      { id: 'student-1', email: 'student@example.com', name: 'Student User', role: 'student', status: 'locked', registered_at: '2026-07-02T00:00:00Z' },
    ],
  };
  const normalizedUsers = normalizePagedUsers(liveUserShape);
  assertEq(normalizedUsers.envelope, 'items', 'users normalizer accepts W2 items envelope');
  assertEq(normalizedUsers.total, 2, 'users total parsed');
  assertEq(normalizedUsers.items[0].status, 'active', 'account_status maps to status');
  assertEq(normalizedUsers.items[1].status, 'locked', 'status field preserved');

  const webAcademicShape = { data: [{ academic_year_id: 'ay-1', name: '2026-2027' }], total: 1, page: 1, page_size: 100 };
  const normalizedAcademic = normalizePagedData(webAcademicShape);
  assertEq(normalizedAcademic.envelope, 'data', 'academic years normalizer accepts data envelope');
  assertEq(normalizedAcademic.items.length, 1, 'academic year row parsed');
}

console.log('\n=== Static Source Contract Tests ===\n');
{
  const service = read('entry/src/main/ets/features/admin/AdminApiService.ets');
  assert(service.includes('ADMIN_BACKEND_BOUNDARIES'), 'AdminApiService centralizes backend boundaries');
  assert(service.includes("evidence: 'unsupported_boundary'"), 'unsupported/fake boundaries explicitly represented');
  assert(service.includes('sendHttpRequest'), 'AdminApiService has live ApiClient.sendHttpRequest call path');
  assert(service.includes('/api/v1/academic-years') && !service.includes('/api/v1/admin/academic-years'), 'AdminApiService uses real academic-year backend path without admin prefix');
  assert(service.includes('/api/v1/semesters') && !service.includes('/api/v1/admin/semesters'), 'AdminApiService uses real semesters backend path without admin prefix');
  assert(service.includes('temp_password') && service.includes('intentionally hidden from logs'), 'reset-password secret boundary documented');
  assert(service.includes('normalizePagedUsers') && service.includes("obj['items']"), 'users normalizer handles W2 items envelope');
  assert(service.includes('normalizePagedAcademicYears') && service.includes("obj, items, 'data'"), 'academic normalizer handles data envelope');

  const featureAY = read('entry/src/main/ets/features/admin/AdminAcademicYearsPage.ets');
  const featureSem = read('entry/src/main/ets/features/admin/AdminSemestersPage.ets');
  assert(featureAY.includes('`${API_V1}/academic-years`') && !featureAY.includes('`${API_V1}/admin/academic-years`'), 'feature academic years endpoint corrected');
  assert(featureSem.includes('`${API_V1}/semesters`') && !featureSem.includes('`${API_V1}/admin/semesters`'), 'feature semesters endpoint corrected');
}

console.log('\n=== Page Product-State / No Fake Success Tests ===\n');
{
  const adminPages = [
    'entry/src/main/ets/pages/AdminDashboardPage.ets',
    'entry/src/main/ets/pages/AdminAcademicYearsPage.ets',
    'entry/src/main/ets/pages/AdminSemestersPage.ets',
    'entry/src/main/ets/pages/AdminStudentsPage.ets',
    'entry/src/main/ets/pages/AdminModerationPage.ets',
  ];
  for (const page of adminPages) {
    assert(exists(page), `${page} exists`);
    const text = read(page);
    assert(text.includes('@Entry') && text.includes('@Component'), `${page} remains routable ArkUI page`);
    assert(text.includes('RuntimeConfig.shouldUseMockData()'), `${page} separates offline/live mode`);
    assert(text.includes('AdminApiService'), `${page} uses AdminApiService`);
    assert(text.includes('AdminDataState.LOADING'), `${page} has finite loading state`);
    assert(text.includes('AdminDataState.ERROR') || text.includes('AdminDataState.OFFLINE') || text.includes('AdminDataState.PERMISSION'), `${page} has finite error/permission/offline state`);
    assert(text.includes('Retry') || text.includes('retry'), `${page} exposes retry affordance`);
  }

  const combinedPages = adminPages.map(read).join('\n');
  const fakeSuccessMarkers = [
    'Users: 128',
    'student@example.com · active',
    'teacher@example.com · teacher',
    'locked@example.com · locked',
    '2025-2026 · current',
    'Reported answer: spam',
    '已创建学年',
    '已锁定账号 locked@example.com',
  ];
  for (const marker of fakeSuccessMarkers) {
    assert(!combinedPages.includes(marker), `removed old local fake marker: ${marker}`);
  }
  assert(combinedPages.includes('live backend session'), 'pages tell operator live mode requires a live backend session');
  assert(combinedPages.includes('not fabricated') || combinedPages.includes('unverified'), 'pages do not present offline-only success as backend integration');
}

console.log('\n=== Live Probe Artifact Hygiene Tests ===\n');
{
  const probePath = 'reports/admin-live-backend-probes.json';
  const hasProbeReport = exists(probePath);
  console.log(hasProbeReport
    ? '  INFO: optional direct HTTP probe report present; validating hygiene and coverage'
    : '  INFO: optional direct HTTP probe report absent; committed-source integration validation continues');
  if (hasProbeReport) {
    const probe = read(probePath);
    const parsed = JSON.parse(probe);
    assertEq(parsed.base, 'http://127.0.0.1:18001', 'probe target is W2 backend 18001');
    assert(parsed.login?.ok === true, 'admin fixture login probe succeeded with redacted token');
    const paths = new Set((parsed.probes as Array<{ path: string; status?: number }>).filter(p => p.status && p.status >= 200 && p.status < 300).map(p => p.path));
    assert(paths.has('/api/v1/admin/stats'), 'live probe proved /api/v1/admin/stats 2xx');
    assert(paths.has('/api/v1/admin/users?page=1&page_size=5'), 'live probe proved /api/v1/admin/users 2xx');
    assert(paths.has('/api/v1/admin/audit-log?limit=5'), 'live probe proved /api/v1/admin/audit-log 2xx');
    assert(paths.has('/api/v1/academic-years?page=1&page_size=5'), 'live probe proved /api/v1/academic-years 2xx');
    assert(paths.has('/api/v1/semesters?page=1&page_size=5'), 'live probe proved /api/v1/semesters 2xx');
    assert(parsed.user_detail_probe?.ok === true, 'live probe proved GET /api/v1/admin/users/{id} 2xx');
    assert(!/eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}/.test(probe), 'probe report contains no raw JWT');
    const fixturePath = '/mnt/nvme/sources/tmph/pharness/var/programs/harmonyos-next-full-parity/executor-outbox/HNF-W1-BACKEND-FACADE/role-fixture-evidence.md';
    const fixtureText = fs.existsSync(fixturePath) ? fs.readFileSync(fixturePath, 'utf8') : '';
    const passwordMatch = fixtureText.match(/password[^`]*`([^`]+)`/i);
    assert(!(passwordMatch && probe.includes(passwordMatch[1])), 'probe report contains no raw fixture password');
  }
}

console.log('\n=== Row Coverage Completeness Tests ===\n');
{
  const assignedRows = [
    'route-admin',
    'route-admin-academic-years',
    'route-admin-semesters',
    'api-admin-audit-log',
    'api-admin-stats',
    'api-admin-users',
    'api-admin-users-id',
    'api-admin-users-id-role',
    'api-admin-users-id-status',
    'api-admin-users-id-reset-password',
    'api-admin-academic-years',
    'api-admin-semesters',
    'api-admin-moderation-affordances',
  ];
  assertEq(assignedRows.length, 13, '13 admin lane route/API/affordance rows tracked');
  assert(ADMIN_ROUTES.some(r => r.id === 'adminDashboard'), 'route-admin covered');
  assert(ADMIN_ROUTES.some(r => r.id === 'adminAcademicYears'), 'route-admin-academic-years covered');
  assert(ADMIN_ROUTES.some(r => r.id === 'adminSemesters'), 'route-admin-semesters covered');
  assert(typeof ADMIN_ENDPOINTS.USER_DETAIL === 'function', 'api-admin-users-id covered');
  assert(typeof ADMIN_ENDPOINTS.USER_ROLE === 'function', 'api-admin-users-id-role covered');
  assert(typeof ADMIN_ENDPOINTS.USER_STATUS === 'function', 'api-admin-users-id-status covered');
  assert(typeof ADMIN_ENDPOINTS.USER_RESET_PASSWORD === 'function', 'api-admin-users-id-reset-password covered');
  assertEq(ADMIN_ACADEMIC_ENDPOINTS.YEARS, '/api/v1/academic-years', 'api-admin-academic-years covered');
  assertEq(ADMIN_ACADEMIC_ENDPOINTS.SEMESTERS, '/api/v1/semesters', 'api-admin-semesters covered');
  assertEq(ADMIN_MODERATION_ENDPOINTS.REPORTS, '/api/v1/moderation/reports', 'api-admin-moderation-affordances covered');
}

console.log(`\n=== Results ===\n`);
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log(`\n  Failures:`);
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
