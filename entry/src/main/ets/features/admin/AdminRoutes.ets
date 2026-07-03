// AdminRoutes.ets — W2 admin phone lane: Route definitions.
//
// Defines admin-specific routes extending the W1 NavShell ROUTE_REGISTRY.
// Rows covered: route-admin, route-admin-academic-years, route-admin-semesters
//
// Evidence ceiling: shape_validated_host_static.
// Actual page rendering requires DevEco runtime.

import { AppRoute, AppRole } from '../../navigation/NavShell';

// ============================================================================
// Admin route definitions — extends NavShell ROUTE_REGISTRY
// ============================================================================

export const ADMIN_ROUTES: AppRoute[] = [
  {
    id: 'adminDashboard',
    title: 'Admin',
    pagePath: 'pages/AdminDashboardPage',
    minRole: AppRole.ADMIN,
    requiresAuth: true,
    showInNav: true,
    parentId: null,
    icon: 'ic_admin',
  },
  {
    id: 'adminAcademicYears',
    title: 'Academic Years',
    pagePath: 'pages/AdminAcademicYearsPage',
    minRole: AppRole.ADMIN,
    requiresAuth: true,
    showInNav: false,
    parentId: 'adminDashboard',
    icon: 'ic_calendar',
  },
  {
    id: 'adminSemesters',
    title: 'Semesters',
    pagePath: 'pages/AdminSemestersPage',
    minRole: AppRole.ADMIN,
    requiresAuth: true,
    showInNav: false,
    parentId: 'adminDashboard',
    icon: 'ic_semester',
  },
  {
    id: 'adminStudents',
    title: 'Student Management',
    pagePath: 'pages/AdminStudentsPage',
    minRole: AppRole.ADMIN,
    requiresAuth: true,
    showInNav: false,
    parentId: 'adminDashboard',
    icon: 'ic_admin_students',
  },
  {
    id: 'adminModeration',
    title: 'Moderation',
    pagePath: 'pages/AdminModerationPage',
    minRole: AppRole.ADMIN,
    requiresAuth: true,
    showInNav: false,
    parentId: 'adminDashboard',
    icon: 'ic_moderation',
  },
];

// ============================================================================
// Admin route helpers
// ============================================================================

/**
 * Get all admin route IDs for coverage accounting.
 */
export function getAdminRouteIds(): string[] {
  return ADMIN_ROUTES.map(r => r.id);
}

/**
 * Check if a route ID belongs to the admin lane.
 */
export function isAdminRoute(routeId: string): boolean {
  return ADMIN_ROUTES.some(r => r.id === routeId);
}

/**
 * Filter to admin-themed routes from a full route registry.
 */
export function filterAdminRoutes(allRoutes: AppRoute[]): AppRoute[] {
  return allRoutes.filter(r =>
    ADMIN_ROUTES.some(ar => ar.id === r.id) || r.minRole === AppRole.ADMIN
  );
}
