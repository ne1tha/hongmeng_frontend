// TeacherLiveContract.ets — W2 Teacher Lane backend contract boundary.
//
// Source of truth for teacher pages after W2 migration. Pages must route all
// backend-backed actions through these endpoint helpers, and must use the
// explicit unsupported messages for gaps that are not live on the W2 backend
// at http://127.0.0.1:18001. This prevents app-local unverified success from being
// mistaken for contract-backed integration.

const API_V1 = '/api/v1';

export enum TeacherBackendSupport {
  LIVE = 'live_backend_18001',
  LIVE_READ_ONLY = 'live_backend_18001_read_only',
  UNSUPPORTED = 'unsupported_on_w2_backend_18001',
}

export class TeacherLiveEndpoints {
  // Course / section lane — verified in W2 lms-core OpenAPI.
  static readonly COURSES: string = `${API_V1}/courses`;
  static COURSE_DETAIL(courseId: string): string { return `${API_V1}/courses/${encodeURIComponent(courseId)}`; }
  static COURSE_PUBLISH(courseId: string): string { return `${API_V1}/courses/${encodeURIComponent(courseId)}/publish`; }
  static COURSE_STUDENTS(courseId: string): string { return `${API_V1}/courses/${encodeURIComponent(courseId)}/students`; }
  static COURSE_SECTIONS(courseId: string): string { return `${API_V1}/courses/${encodeURIComponent(courseId)}/sections`; }
  static SECTION_DETAIL(sectionId: string): string { return `${API_V1}/sections/${encodeURIComponent(sectionId)}`; }
  static SECTION_ENROLLMENTS(sectionId: string, pageSize: number = 200): string {
    return `${API_V1}/sections/${encodeURIComponent(sectionId)}/enrollments?page_size=${pageSize}`;
  }
  static SECTION_ATTENDANCE_SESSIONS(sectionId: string): string { return `${API_V1}/sections/${encodeURIComponent(sectionId)}/attendance-sessions`; }
  static ATTENDANCE_SESSION_CLOSE(sessionId: string): string { return `${API_V1}/attendance-sessions/${encodeURIComponent(sessionId)}/close`; }
  static ATTENDANCE_CHECKIN(sessionId: string): string { return `${API_V1}/attendance-sessions/${encodeURIComponent(sessionId)}/checkin`; }

  // Tasks / submissions / grade lane — verified in W2 lms-core OpenAPI.
  static TASKS(courseId: string = ''): string {
    return courseId.length > 0 ? `${API_V1}/tasks?course_id=${encodeURIComponent(courseId)}` : `${API_V1}/tasks`;
  }
  static TASK_DETAIL(taskId: string): string { return `${API_V1}/tasks/${encodeURIComponent(taskId)}`; }
  static TASK_SUBMISSIONS(taskId: string): string { return `${API_V1}/tasks/${encodeURIComponent(taskId)}/submissions`; }
  static SUBMISSION_GRADE(submissionId: string): string { return `${API_V1}/submissions/${encodeURIComponent(submissionId)}/grade`; }

  // Resources / materials lane — resources are live; KG material ingestion is unsupported here.
  static RESOURCES(courseId: string = ''): string {
    return courseId.length > 0 ? `${API_V1}/resources?course_id=${encodeURIComponent(courseId)}` : `${API_V1}/resources`;
  }
  static RESOURCE_DETAIL(resourceId: string): string { return `${API_V1}/resources/${encodeURIComponent(resourceId)}`; }

  // Exam lane — grading/generation/monitor actions are live; passkey/proctoring gaps are not.
  static readonly EXAM_GENERATE: string = `${API_V1}/exam/generate`;
  static EXAM_SESSIONS_LOOKUP(taskId: string, studentId: string): string {
    return `${API_V1}/exam/sessions/lookup?task_id=${encodeURIComponent(taskId)}&student_id=${encodeURIComponent(studentId)}`;
  }
  static EXAM_GRADING_OVERVIEW(examId: string): string { return `${API_V1}/exam/${encodeURIComponent(examId)}/grading/overview`; }
  static EXAM_GRADING_PUBLISH(examId: string): string { return `${API_V1}/exam/${encodeURIComponent(examId)}/grading/publish`; }
  static EXAM_GRADING_QUESTION_SUBMISSIONS(examId: string, questionId: string): string {
    return `${API_V1}/exam/${encodeURIComponent(examId)}/grading/question/${encodeURIComponent(questionId)}/submissions`;
  }
  static EXAM_GRADING_QUESTION_GRADE(examId: string, questionId: string): string {
    return `${API_V1}/exam/${encodeURIComponent(examId)}/grading/question/${encodeURIComponent(questionId)}/grade`;
  }
  static EXAM_GRADING_DELEGATE(examId: string): string { return `${API_V1}/exam/${encodeURIComponent(examId)}/grading/delegate`; }
  static EXAM_MONITOR_EXTEND(sessionId: string): string { return `${API_V1}/exam/${encodeURIComponent(sessionId)}/monitor/extend`; }
  static EXAM_MONITOR_FORCE_SUBMIT(sessionId: string): string { return `${API_V1}/exam/${encodeURIComponent(sessionId)}/monitor/force-submit`; }
  static EXAM_MONITOR_NOTIFY(sessionId: string): string { return `${API_V1}/exam/${encodeURIComponent(sessionId)}/monitor/notify`; }

  // Gradebook / student-detail lane — live read paths.
  static CLASS_ANALYTICS(courseId: string): string { return `${API_V1}/analytics/class/${encodeURIComponent(courseId)}`; }
  static STUDENT_ANALYTICS(studentId: string, courseId: string = ''): string {
    return courseId.length > 0
      ? `${API_V1}/analytics/student/${encodeURIComponent(studentId)}?course_id=${encodeURIComponent(courseId)}`
      : `${API_V1}/analytics/student/${encodeURIComponent(studentId)}`;
  }
  static MOTIVATION_TRIGGER(studentId: string, courseId: string = ''): string {
    return courseId.length > 0
      ? `${API_V1}/motivation/fogg-trigger/${encodeURIComponent(studentId)}?course_id=${encodeURIComponent(courseId)}`
      : `${API_V1}/motivation/fogg-trigger/${encodeURIComponent(studentId)}`;
  }

  // Question-bank lane — verified live.
  static readonly QUESTION_BANKS: string = `${API_V1}/question-banks`;
  static QUESTION_BANK_DETAIL(bankId: string): string { return `${API_V1}/question-banks/${encodeURIComponent(bankId)}`; }
  static QUESTION_BANK_QUESTIONS(bankId: string): string { return `${API_V1}/question-banks/${encodeURIComponent(bankId)}/questions`; }
  static QUESTION_DETAIL(questionId: string): string { return `${API_V1}/questions/${encodeURIComponent(questionId)}`; }
  static QUESTION_APPROVE(questionId: string): string { return `${API_V1}/questions/${encodeURIComponent(questionId)}/approve`; }
}

export class TeacherUnsupportedBoundaries {
  static readonly COURSE_MATERIALS_KG_INGEST: string = 'KG material ingestion/status is not live on the W2 lms-core backend; use resources list/upload only.';
  static readonly RESOURCE_REVIEW_QUEUE: string = 'Community resource review queue/review decision endpoint is not exposed on W2 lms-core port 18001.';
  static readonly KNOWLEDGE_GRAPH_EDIT: string = 'Knowledge-graph graph editing/review endpoints are not live on W2 lms-core; do not mutate local graph as success.';
  static readonly POLL_REALTIME: string = 'Classroom poll create/open/close/live vote endpoints are not live on W2 lms-core; poll UI is disabled with explicit unsupported state.';
  static readonly ANNOUNCEMENTS: string = 'Classroom announcement create/list/read endpoints are not live on W2 lms-core; publishing is disabled rather than reported without service confirmation.';
  static readonly EXAM_PASSKEY_PROCTORING: string = 'Passkey/proctoring lock-down evidence is not live in W2; exam monitor actions call backend endpoints but do not claim passkey-grade security.';
  static readonly DASHBOARD_TEACHER_SUMMARY: string = 'Dedicated /api/v1/teacher/dashboard and intervention endpoints are absent; dashboard derives from live courses/resources/tasks only.';
  static readonly TASK_DELETE: string = 'Task delete/bulk-delete endpoints are absent in W2 lms-core OpenAPI; delete buttons must report unsupported instead of local removal.';
  static readonly STUDENT_FEEDBACK_MESSAGE: string = 'Teacher-to-student feedback message endpoint is not live; student detail can read analytics but cannot report sent feedback without service confirmation.';
  static readonly ATTENDANCE_RECORD_LIST: string = 'Attendance session create/checkin/close endpoints are live, but a safe attendance-record listing endpoint is not exposed in W2 lms-core OpenAPI.';
  static readonly TASK_EXAM_TYPE: string = 'POST /api/v1/tasks accepts assignment/quiz/video/document/report only; exam task creation must use /api/v1/exam/generate and cannot be reported as task success without service confirmation.';
}

export function teacherBackendActionMessage(method: string, path: string): string {
  return `${method.toUpperCase()} ${path} · real backend call path`;
}

export function teacherUnsupportedMessage(feature: string, detail: string): string {
  return `${feature} 暂不可用：${detail}`;
}

export function teacherMissingIdMessage(feature: string): string {
  return `${feature} 需要真实课程/任务/学生 ID；当前未收到路由参数，已停止请求而不是使用本地假成功。`;
}
