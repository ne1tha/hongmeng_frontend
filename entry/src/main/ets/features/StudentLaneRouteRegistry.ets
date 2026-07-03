// StudentLaneRouteRegistry.ets — W2 Student/Public/Auth/Onboarding lane route registry.
//
// Extends W1 foundation ROUTE_REGISTRY with role-local routes for the
// student/public/auth/onboarding lane. Uses role-local module pattern
// to avoid merge conflicts with teacher and admin lanes.
//
// Evidence ceiling: shape_validated_host_static.
// Real runtime navigation requires DevEco SDK / @ohos.router.

import { AppRoute, AppRole } from '../navigation/NavShell';

// ============================================================================
// Student lane route registry — role-local, avoids shared NavShell edits
// ============================================================================

export const STUDENT_LANE_ROUTES: AppRoute[] = [
  // ---- Auth routes (P0) ----

  // /auth/2fa-verify
  { id: 'auth2faVerify', title: 'Two-Factor Verification', pagePath: 'pages/Auth2faVerifyPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: 'authLogin', icon: 'ic_security' },

  // /auth/forgot-password
  { id: 'authForgotPassword', title: 'Forgot Password', pagePath: 'pages/AuthForgotPasswordPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: 'authLogin', icon: 'ic_help' },

  // /auth/login
  { id: 'authLogin', title: 'Login', pagePath: 'pages/AuthLoginPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: null, icon: 'ic_login' },

  // /auth/register
  { id: 'authRegister', title: 'Register', pagePath: 'pages/AuthRegisterPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: null, icon: 'ic_register' },

  // /auth/reset-password
  { id: 'authResetPassword', title: 'Reset Password', pagePath: 'pages/AuthResetPasswordPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: 'authForgotPassword', icon: 'ic_lock' },

  // /auth/verify-email
  { id: 'authVerifyEmail', title: 'Verify Email', pagePath: 'pages/AuthVerifyEmailPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: 'authRegister', icon: 'ic_email' },

  // ---- Onboarding (P0) ----

  { id: 'onboarding', title: 'Onboarding', pagePath: 'pages/OnboardingPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: null, icon: 'ic_onboarding' },

  // ---- Student core routes (P0) ----

  // /dashboard (2290 LOC web → split into smaller screens)
  { id: 'dashboard', title: 'Dashboard', pagePath: 'pages/DashboardPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true,
    parentId: null, icon: 'ic_dashboard' },

  // /courses
  { id: 'courses', title: 'Courses', pagePath: 'pages/CoursesPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true,
    parentId: null, icon: 'ic_courses' },

  // /courses/[id]
  { id: 'courseDetail', title: 'Course', pagePath: 'pages/CourseDetailPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'courses', icon: 'ic_course' },

  // /notifications
  { id: 'notifications', title: 'Notifications', pagePath: 'pages/NotificationsPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true,
    parentId: null, icon: 'ic_notifications' },

  // /settings
  { id: 'settings', title: 'Settings', pagePath: 'pages/SettingsPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true,
    parentId: null, icon: 'ic_settings' },

  // /tasks
  { id: 'tasks', title: 'Tasks', pagePath: 'pages/TasksPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true,
    parentId: null, icon: 'ic_tasks' },

  // /tasks/[id]
  { id: 'taskDetail', title: 'Task', pagePath: 'pages/TaskDetailPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'tasks', icon: 'ic_task' },

  // ---- Student subscreens (P1) ----

  // /courses/[id]/attendance
  { id: 'courseAttendance', title: 'Attendance', pagePath: 'pages/CourseAttendancePage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'courseDetail', icon: 'ic_attendance' },

  // /courses/[id]/groups
  { id: 'courseGroups', title: 'Groups', pagePath: 'pages/CourseGroupsPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'courseDetail', icon: 'ic_groups' },

  // /courses/[id]/progress
  { id: 'courseProgress', title: 'Progress', pagePath: 'pages/CourseProgressPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'courseDetail', icon: 'ic_progress' },

  // /courses/[id]/sections
  { id: 'courseSections', title: 'Sections', pagePath: 'pages/CourseSectionsPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'courseDetail', icon: 'ic_sections' },

  // /discuss
  { id: 'discuss', title: 'Discuss', pagePath: 'pages/DiscussPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true,
    parentId: null, icon: 'ic_discuss' },

  // /discuss/questions/[id]
  { id: 'discussQuestion', title: 'Question', pagePath: 'pages/DiscussQuestionPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'discuss', icon: 'ic_question' },

  // /discuss/threads/[id]
  { id: 'discussThread', title: 'Thread', pagePath: 'pages/DiscussThreadPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'discuss', icon: 'ic_thread' },

  // /exams/[id]
  { id: 'exam', title: 'Exam', pagePath: 'pages/ExamPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'courseDetail', icon: 'ic_exam' },

  // /exams/[id]/reflection
  { id: 'examReflection', title: 'Exam Reflection', pagePath: 'pages/ExamReflectionPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'exam', icon: 'ic_reflection' },

  // ---- High-risk / widget-dependent routes (P1) ----

  // /knowledge-graph
  { id: 'knowledgeGraph', title: 'Knowledge Graph', pagePath: 'pages/KnowledgeGraphPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: null, icon: 'ic_graph' },

  // /knowledge-graph/[id]
  { id: 'knowledgeGraphDetail', title: 'Graph Node', pagePath: 'pages/KnowledgeGraphDetailPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'knowledgeGraph', icon: 'ic_graph_node' },

  // /poll/[pollId]
  { id: 'poll', title: 'Poll', pagePath: 'pages/PollPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: null, icon: 'ic_poll' },

  // /qa
  { id: 'qa', title: 'Q&A', pagePath: 'pages/QaPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true,
    parentId: null, icon: 'ic_qa' },

  // /review
  { id: 'review', title: 'Review', pagePath: 'pages/ReviewPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: null, icon: 'ic_review' },

  // /shortcuts
  { id: 'shortcuts', title: 'Shortcuts', pagePath: 'pages/ShortcutsPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'settings', icon: 'ic_shortcuts' },

  // /tasks/[id]/socratic
  { id: 'socraticSession', title: 'Socratic Session', pagePath: 'pages/SocraticSessionPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'taskDetail', icon: 'ic_socratic' },

  // ---- Public routes (P2 / deferred) ----

  // /
  { id: 'publicIndex', title: 'Home', pagePath: 'pages/PublicIndexPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: true,
    parentId: null, icon: 'ic_home' },

  // /courses (public)
  { id: 'publicCourses', title: 'Courses', pagePath: 'pages/PublicCoursesPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: true,
    parentId: null, icon: 'ic_courses' },

  // /courses/[id] (public)
  { id: 'publicCourseDetail', title: 'Course', pagePath: 'pages/PublicCourseDetailPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: 'publicCourses', icon: 'ic_course' },

  // /legal/privacy
  { id: 'legalPrivacy', title: 'Privacy Policy', pagePath: 'pages/LegalPrivacyPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: null, icon: 'ic_legal' },

  // /legal/terms
  { id: 'legalTerms', title: 'Terms of Service', pagePath: 'pages/LegalTermsPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: null, icon: 'ic_legal' },

  // /resources
  { id: 'resources', title: 'Resources', pagePath: 'pages/ResourcesPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: true,
    parentId: null, icon: 'ic_resources' },

  // /resources/[id]
  { id: 'resourceDetail', title: 'Resource', pagePath: 'pages/ResourceDetailPage',
    minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false,
    parentId: 'resources', icon: 'ic_resource' },

  // ---- P2 student routes (deferred but in scope) ----

  // /settings/privacy
  { id: 'settingsPrivacy', title: 'Privacy Settings', pagePath: 'pages/SettingsPrivacyPage',
    minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false,
    parentId: 'settings', icon: 'ic_privacy' },
];

// ============================================================================
// Role-lane route helper — merge with foundation routes without editing NavShell
// ============================================================================

export function mergeStudentLaneRoutes(foundationRoutes: AppRoute[]): AppRoute[] {
  // Deduplicate by route ID: lane routes take precedence over foundation defaults
  const seen = new Set<string>();
  const merged: AppRoute[] = [];

  for (const route of STUDENT_LANE_ROUTES) {
    seen.add(route.id);
    merged.push(route);
  }
  for (const route of foundationRoutes) {
    if (!seen.has(route.id)) {
      merged.push(route);
    }
  }
  return merged;
}

// ============================================================================
// Coverage ledger row ID → route ID mapping for coverage accounting
// ============================================================================

export const COVERAGE_ROUTE_MAP: Record<string, string> = {
  'route-auth-2fa-verify': 'auth2faVerify',
  'route-auth-forgot-password': 'authForgotPassword',
  'route-auth-login': 'authLogin',
  'route-auth-register': 'authRegister',
  'route-auth-reset-password': 'authResetPassword',
  'route-auth-verify-email': 'authVerifyEmail',
  'route-onboarding': 'onboarding',
  'route-courses': 'courses',
  'route-courses-id': 'courseDetail',
  'route-dashboard': 'dashboard',
  'route-notifications': 'notifications',
  'route-settings': 'settings',
  'route-tasks': 'tasks',
  'route-tasks-id': 'taskDetail',
  'route-courses-id-attendance': 'courseAttendance',
  'route-courses-id-groups': 'courseGroups',
  'route-courses-id-progress': 'courseProgress',
  'route-courses-id-sections': 'courseSections',
  'route-discuss': 'discuss',
  'route-discuss-questions-id': 'discussQuestion',
  'route-discuss-threads-id': 'discussThread',
  'route-exams-id': 'exam',
  'route-exams-id-reflection': 'examReflection',
  'route-knowledge-graph': 'knowledgeGraph',
  'route-knowledge-graph-id': 'knowledgeGraphDetail',
  'route-poll-pollId': 'poll',
  'route-qa': 'qa',
  'route-review': 'review',
  'route-shortcuts': 'shortcuts',
  'route-tasks-id-socratic': 'socraticSession',
  'route-public-index': 'publicIndex',
  'route-legal-privacy': 'legalPrivacy',
  'route-legal-terms': 'legalTerms',
  'route-resources': 'resources',
  'route-resources-id': 'resourceDetail',
  'route-settings-privacy': 'settingsPrivacy',
};

// Count of route rows covered by this registry
export const STUDENT_LANE_ROUTE_COUNT = Object.keys(COVERAGE_ROUTE_MAP).length;
