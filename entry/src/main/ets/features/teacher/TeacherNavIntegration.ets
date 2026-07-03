// TeacherNavIntegration.ets — W2 Teacher Lane: NavShell route extension for teacher role.
//
// Provides a function that extends the W1 ROUTE_REGISTRY with all teacher routes.
// This avoids directly editing NavShell.ets (shared file policy: prefer role-local modules).
//
// Evidence ceiling: shape_validated_host_static.

import { ALL_TEACHER_ROUTES } from './TeacherRouteRegistry';
import type { AppRoute } from '../../navigation/NavShell';

/**
 * Returns the complete route registry including all teacher routes.
 * Callers should use this instead of directly importing ROUTE_REGISTRY
 * from NavShell.ets when teacher routes are needed.
 *
 * Usage:
 *   import { getExtendedRouteRegistry } from '../features/teacher/TeacherNavIntegration';
 *   const routes = getExtendedRouteRegistry(); // W1 routes + teacher routes
 */
export function getExtendedRouteRegistry(): AppRoute[] {
  // Import W1 base routes lazily to avoid circular dependencies.
  // In production, this would be pre-merged by the build system.
  const { ROUTE_REGISTRY } = require('../../navigation/NavShell');
  return [...ROUTE_REGISTRY, ...ALL_TEACHER_ROUTES];
}

/**
 * Returns only the teacher-specific routes without W1 routes.
 */
export function getTeacherRoutes(): AppRoute[] {
  return [...ALL_TEACHER_ROUTES];
}
