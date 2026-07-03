// FullRouteRegistry.ets — W5 runtime route registration hardening.
//
// Combines the W1 base shell routes with student/public/auth/onboarding,
// teacher/classroom, and admin lanes. This is still shape/static evidence until
// DevEco SDK + emulator runtime prove actual @ohos.router behavior.

import { ROUTE_REGISTRY, AppRoute } from './NavShell';
import { STUDENT_LANE_ROUTES } from '../features/StudentLaneRouteRegistry';
import { ALL_TEACHER_ROUTES } from '../features/teacher/TeacherRouteRegistry';
import { ADMIN_ROUTES } from '../features/admin/AdminRoutes';

export function getFullRouteRegistry(): AppRoute[] {
  const byId = new Map<string, AppRoute>();
  for (const route of ROUTE_REGISTRY) { byId.set(route.id, route); }
  for (const route of STUDENT_LANE_ROUTES) { byId.set(route.id, route); }
  for (const route of ALL_TEACHER_ROUTES) { byId.set(route.id, route); }
  for (const route of ADMIN_ROUTES) { byId.set(route.id, route); }
  return Array.from(byId.values());
}

export const FULL_ROUTE_REGISTRY_COUNT: number = getFullRouteRegistry().length;
