// TeacherRouteRegistry.ets — W2 Teacher Lane: Route definitions for all 28 teacher route rows.
//
// Extends W1 ROUTE_REGISTRY with teacher-specific routes.
// Evidence ceiling: shape_validated_host_static.
// P1 routes: full definition with page paths. P2/deferred routes: shape-defined, marked deferred.

import { AppRoute, AppRole } from '../../navigation/NavShell';

// ============================================================================
// Teacher route definitions — 28 route rows from row-slice.json
// ============================================================================

// ---- P1: Core teacher routes (16 rows) ----

export const TEACHER_ROUTES_P1: AppRoute[] = [
  // Dashboard
  {
    id: 'teacherDashboard',
    title: 'Teacher Dashboard',
    pagePath: 'features/teacher/dashboard/TeacherDashboardPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: true,
    parentId: null,
    icon: 'ic_teacher_dashboard',
  },

  // Courses
  {
    id: 'teacherCourses',
    title: 'Courses',
    pagePath: 'features/teacher/courses/TeacherCoursesPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: true,
    parentId: null,
    icon: 'ic_courses',
  },
  {
    id: 'teacherCourseDetail',
    title: 'Course Detail',
    pagePath: 'features/teacher/courses/TeacherCourseDetailPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherCourses',
    icon: 'ic_course',
  },
  {
    id: 'teacherCourseMaterials',
    title: 'Course Materials',
    pagePath: 'features/teacher/courses/TeacherCourseMaterialsPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherCourseDetail',
    icon: 'ic_materials',
  },
  {
    id: 'teacherCourseSections',
    title: 'Sections',
    pagePath: 'features/teacher/courses/TeacherCourseSectionsPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherCourseDetail',
    icon: 'ic_sections',
  },
  {
    id: 'teacherCourseSectionDetail',
    title: 'Section Detail',
    pagePath: 'features/teacher/courses/TeacherCourseSectionDetailPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherCourseSections',
    icon: 'ic_section',
  },
  {
    id: 'teacherCourseAttendance',
    title: 'Attendance',
    pagePath: 'features/teacher/courses/TeacherCourseAttendancePage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherCourseSectionDetail',
    icon: 'ic_attendance',
  },
  {
    id: 'teacherCourseNew',
    title: 'Create Course',
    pagePath: 'features/teacher/courses/TeacherCourseNewPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherCourses',
    icon: 'ic_add',
  },

  // Tasks
  {
    id: 'teacherTasks',
    title: 'Tasks',
    pagePath: 'features/teacher/tasks/TeacherTasksPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: true,
    parentId: null,
    icon: 'ic_tasks',
  },
  {
    id: 'teacherTaskDetail',
    title: 'Task Detail',
    pagePath: 'features/teacher/tasks/TeacherTaskDetailPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherTasks',
    icon: 'ic_task',
  },
  {
    id: 'teacherTaskEdit',
    title: 'Edit Task',
    pagePath: 'features/teacher/tasks/TeacherTaskEditPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherTaskDetail',
    icon: 'ic_edit',
  },
  {
    id: 'teacherTaskGrade',
    title: 'Grade Submissions',
    pagePath: 'features/teacher/tasks/TeacherTaskGradePage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherTaskDetail',
    icon: 'ic_grade',
  },
  {
    id: 'teacherTaskNew',
    title: 'Create Task',
    pagePath: 'features/teacher/tasks/TeacherTaskNewPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherTasks',
    icon: 'ic_add',
  },

  // Resources
  {
    id: 'teacherResources',
    title: 'Resources',
    pagePath: 'features/teacher/resources/TeacherResourcesPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: true,
    parentId: null,
    icon: 'ic_resources',
  },
  {
    id: 'teacherResourcesReview',
    title: 'Review Resources',
    pagePath: 'features/teacher/resources/TeacherResourcesReviewPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherResources',
    icon: 'ic_review',
  },
  {
    id: 'teacherResourcesUpload',
    title: 'Upload Resource',
    pagePath: 'features/teacher/resources/TeacherResourcesUploadPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherResources',
    icon: 'ic_upload',
  },
];

// ---- P2 / Deferred teacher routes (12 rows) ----

export const TEACHER_ROUTES_P2: AppRoute[] = [
  {
    id: 'teacherAnnouncements',
    title: 'Announcements',
    pagePath: 'features/teacher/announcements/TeacherAnnouncementsPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherCourseDetail',
    icon: 'ic_announcement',
  },
  {
    id: 'teacherExamsGenerate',
    title: 'Generate Exam',
    pagePath: 'features/teacher/exams/TeacherExamsGeneratePage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_exam',
  },
  {
    id: 'teacherExamsAnalytics',
    title: 'Exam Analytics',
    pagePath: 'features/teacher/exams/TeacherExamsAnalyticsPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_analytics',
  },
  {
    id: 'teacherExamsGrade',
    title: 'Exam Grade',
    pagePath: 'features/teacher/exams/TeacherExamsGradePage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_grade',
  },
  {
    id: 'teacherExamsMonitor',
    title: 'Exam Monitor',
    pagePath: 'features/teacher/exams/TeacherExamsMonitorPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_monitor',
  },
  {
    id: 'teacherGrades',
    title: 'Grades',
    pagePath: 'features/teacher/grades/TeacherGradesPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: true,
    parentId: null,
    icon: 'ic_grades',
  },
  {
    id: 'teacherKnowledgeGraphEdit',
    title: 'KG Edit',
    pagePath: 'features/teacher/knowledge-graph/TeacherKnowledgeGraphEditPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_kg',
  },
  {
    id: 'teacherKnowledgeGraphReview',
    title: 'KG Review',
    pagePath: 'features/teacher/knowledge-graph/TeacherKnowledgeGraphReviewPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_kg_review',
  },
  {
    id: 'teacherPoll',
    title: 'Poll',
    pagePath: 'features/teacher/poll/TeacherPollPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_poll',
  },
  {
    id: 'teacherQuestionBanks',
    title: 'Question Banks',
    pagePath: 'features/teacher/question-banks/TeacherQuestionBanksPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_question_bank',
  },
  {
    id: 'teacherQuestionBankDetail',
    title: 'Question Bank',
    pagePath: 'features/teacher/question-banks/TeacherQuestionBankDetailPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: 'teacherQuestionBanks',
    icon: 'ic_question_bank',
  },
  {
    id: 'teacherStudentDetail',
    title: 'Student Detail',
    pagePath: 'features/teacher/students/TeacherStudentDetailPage',
    minRole: AppRole.TEACHER,
    requiresAuth: true,
    showInNav: false,
    parentId: null,
    icon: 'ic_student',
  },
];

// ============================================================================
// Combined — all teacher routes (28)
// ============================================================================

export const ALL_TEACHER_ROUTES: AppRoute[] = [
  ...TEACHER_ROUTES_P1,
  ...TEACHER_ROUTES_P2,
];

// ============================================================================
// Route lookup helpers
// ============================================================================

export function getTeacherRouteById(routeId: string): AppRoute | undefined {
  return ALL_TEACHER_ROUTES.find(r => r.id === routeId);
}

export function getTeacherRoutesByParentId(parentId: string): AppRoute[] {
  return ALL_TEACHER_ROUTES.filter(r => r.parentId === parentId);
}
