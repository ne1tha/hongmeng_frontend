// TeacherApiClient.ets — W2 Teacher Lane: API client extensions for teacher-specific endpoints.
//
// Extends the W1 ApiClient with builder methods for all teacher-assigned API rows.
// Evidence ceiling: shape_validated_host_static — builders produce request shapes;
// real HTTP calls require W1-BACKEND-ORCH runtime readiness.
//
// Covers 19 API rows from row-slice.json:
//   P1: video-upload, exam-sessions-lookup, exam-delegate,
//       kg-materials, kg-nodes, kg-review-queue, kg-status-trackId,
//       kg-upload-material, community-resources, community-resources-resourceId,
//       community-resources-review-queue
//   P2: exam-analytics, exam-grading-overview, exam-grading-publish,
//       exam-grading-question-grade, exam-grading-question-submissions,
//       exam-monitor-extend, exam-monitor-force-submit, exam-monitor-notify,
//       exam-monitor-live

import { ApiClient } from '../../common/ApiClient';

// ============================================================================
// Teacher-specific endpoint constants
// ============================================================================

const API_V1 = '/api/v1';

export const TEACHER_ENDPOINTS = {
  // LMS — video upload (teacher only)
  LMS_VIDEO_UPLOAD: `${API_V1}/resources`,

  // LMS — exam session lookup
  LMS_EXAM_SESSIONS_LOOKUP: (taskId: string, studentId: string) => `${API_V1}/exam/sessions/lookup?task_id=${encodeURIComponent(taskId)}&student_id=${encodeURIComponent(studentId)}`,

  // Exam — delegate
  EXAM_DELEGATE: (examId: string) => `${API_V1}/exam/${examId}/grading/delegate`,

  // Exam — analytics
  EXAM_ANALYTICS: (examId: string) => `${API_V1}/exam/${examId}/grading/overview`,

  // Exam — grading overview
  EXAM_GRADING_OVERVIEW: (examId: string) => `${API_V1}/exam/${examId}/grading/overview`,

  // Exam — grading publish
  EXAM_GRADING_PUBLISH: (examId: string) => `${API_V1}/exam/${examId}/grading/publish`,

  // Exam — grading question-grade
  EXAM_GRADING_QUESTION_GRADE: (examId: string, questionId: string) =>
    `${API_V1}/exam/${examId}/grading/question/${questionId}/grade`,

  // Exam — grading question submissions
  EXAM_GRADING_QUESTION_SUBMISSIONS: (examId: string, questionId: string) =>
    `${API_V1}/exam/${examId}/grading/question/${questionId}/submissions`,

  // Exam — monitor extend
  EXAM_MONITOR_EXTEND: (sessionId: string) => `${API_V1}/exam/${sessionId}/monitor/extend`,

  // Exam — monitor force-submit
  EXAM_MONITOR_FORCE_SUBMIT: (sessionId: string) => `${API_V1}/exam/${sessionId}/monitor/force-submit`,

  // Exam — monitor notify
  EXAM_MONITOR_NOTIFY: (sessionId: string) => `${API_V1}/exam/${sessionId}/monitor/notify`,

  // Exam — monitor live
  EXAM_MONITOR_LIVE: (taskId: string, studentId: string) => `${API_V1}/exam/sessions/lookup?task_id=${encodeURIComponent(taskId)}&student_id=${encodeURIComponent(studentId)}`,

  // KG — materials list
  KG_MATERIALS: `${API_V1}/kg/materials`,

  // KG — nodes (CRUD)
  KG_NODES: `${API_V1}/kg/nodes`,

  // KG — review queue
  KG_REVIEW_QUEUE: `${API_V1}/kg/review-queue`,

  // KG — status by trackId
  KG_STATUS: (trackId: string) => `${API_V1}/kg/status/${trackId}`,

  // KG — upload material
  KG_UPLOAD_MATERIAL: `${API_V1}/kg/upload-material`,

  // Community — resources (list)
  COMMUNITY_RESOURCES: `${API_V1}/resources`,

  // Community — resource detail
  COMMUNITY_RESOURCE_DETAIL: (resourceId: string) => `${API_V1}/resources/${resourceId}`,

  // Community — review queue
  COMMUNITY_RESOURCES_REVIEW_QUEUE: `${API_V1}/resources/review-queue`,
} as const;

// ============================================================================
// TeacherApiClient — extends ApiClient with teacher-specific builders
// ============================================================================

export class TeacherApiClient {
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
  }

  getApiClient(): ApiClient {
    return this.apiClient;
  }

  // ---- Request builders for all 19 teacher-specific API rows ----

  // P1: Video upload
  buildVideoUploadRequest(formData: Record<string, Object>): {
    url: string; headers: Record<string, string>; body: Record<string, Object>;
  } {
    const headers = this.apiClient.buildHeaders({
      'Content-Type': 'multipart/form-data',
    });
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.LMS_VIDEO_UPLOAD),
      headers,
      body: formData,
    };
  }

  // P1: Exam sessions lookup
  buildExamSessionsLookupRequest(taskId: string, studentId: string): {
    url: string; headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.LMS_EXAM_SESSIONS_LOOKUP(taskId, studentId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P1: Exam delegate
  buildExamDelegateRequest(examId: string, delegateToId: string): {
    url: string; headers: Record<string, string>; body: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_DELEGATE(examId)),
      headers: this.apiClient.buildHeaders(),
      body: { delegate_to: delegateToId },
    };
  }

  // P2: Exam analytics
  buildExamAnalyticsRequest(examId: string): {
    url: string; headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_ANALYTICS(examId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P2: Exam grading overview
  buildExamGradingOverviewRequest(examId: string): {
    url: string; headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_GRADING_OVERVIEW(examId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P2: Exam grading publish
  buildExamGradingPublishRequest(examId: string): {
    url: string; headers: Record<string, string>; body: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_GRADING_PUBLISH(examId)),
      headers: this.apiClient.buildHeaders(),
      body: {},
    };
  }

  // P2: Exam grading question-grade
  buildExamGradingQuestionGradeRequest(examId: string, questionId: string, studentId: string, score: number, feedback?: string): {
    url: string; headers: Record<string, string>; body: Record<string, Object>;
  } {
    const body: Record<string, Object> = { student_id: studentId, score };
    if (feedback) { body['feedback'] = feedback; }
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_GRADING_QUESTION_GRADE(examId, questionId)),
      headers: this.apiClient.buildHeaders(),
      body,
    };
  }

  // P2: Exam grading question submissions
  buildExamGradingQuestionSubmissionsRequest(examId: string, questionId: string): {
    url: string; headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_GRADING_QUESTION_SUBMISSIONS(examId, questionId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P1: Exam monitor extend
  buildExamMonitorExtendRequest(sessionId: string, minutes: number): {
    url: string; headers: Record<string, string>; body: Record<string, number>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_MONITOR_EXTEND(sessionId)),
      headers: this.apiClient.buildHeaders(),
      body: { minutes },
    };
  }

  // P1: Exam monitor force-submit
  buildExamMonitorForceSubmitRequest(sessionId: string, studentId: string): {
    url: string; headers: Record<string, string>; body: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_MONITOR_FORCE_SUBMIT(sessionId)),
      headers: this.apiClient.buildHeaders(),
      body: { student_id: studentId },
    };
  }

  // P1: Exam monitor notify
  buildExamMonitorNotifyRequest(sessionId: string, message: string, targetStudents?: string[]): {
    url: string; headers: Record<string, string>; body: Record<string, Object>;
  } {
    const body: Record<string, Object> = { message };
    if (targetStudents) { body['target_students'] = targetStudents; }
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_MONITOR_NOTIFY(sessionId)),
      headers: this.apiClient.buildHeaders(),
      body,
    };
  }

  // P2: Exam monitor live
  buildExamMonitorLiveRequest(taskId: string, studentId: string): {
    url: string; headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.EXAM_MONITOR_LIVE(taskId, studentId)),
      headers: this.apiClient.buildHeaders({ 'Accept': 'text/event-stream' }),
    };
  }

  // P1: KG materials
  buildKgMaterialsRequest(courseId?: string): {
    url: string; headers: Record<string, string>;
  } {
    let path = TEACHER_ENDPOINTS.KG_MATERIALS;
    if (courseId) { path += `?course_id=${encodeURIComponent(courseId)}`; }
    return {
      url: this.apiClient.buildUrl(path),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P1: KG nodes (multi-method — GET/POST/PUT/DELETE)
  buildKgNodesGetRequest(filters?: Record<string, string>): {
    url: string; headers: Record<string, string>;
  } {
    let path = TEACHER_ENDPOINTS.KG_NODES;
    if (filters && Object.keys(filters).length > 0) {
      const params = new URLSearchParams(filters);
      path += `?${params.toString()}`;
    }
    return {
      url: this.apiClient.buildUrl(path),
      headers: this.apiClient.buildHeaders(),
    };
  }

  buildKgNodeCreateRequest(node: Record<string, Object>): {
    url: string; headers: Record<string, string>; body: Record<string, Object>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.KG_NODES),
      headers: this.apiClient.buildHeaders(),
      body: node,
    };
  }

  // P1: KG review queue
  buildKgReviewQueueRequest(courseId?: string): {
    url: string; headers: Record<string, string>;
  } {
    let path = TEACHER_ENDPOINTS.KG_REVIEW_QUEUE;
    if (courseId) { path += `?course_id=${encodeURIComponent(courseId)}`; }
    return {
      url: this.apiClient.buildUrl(path),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P1: KG status by trackId
  buildKgStatusRequest(trackId: string): {
    url: string; headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.KG_STATUS(trackId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P1: KG upload material
  buildKgUploadMaterialRequest(formData: Record<string, Object>): {
    url: string; headers: Record<string, string>; body: Record<string, Object>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.KG_UPLOAD_MATERIAL),
      headers: this.apiClient.buildHeaders({ 'Content-Type': 'multipart/form-data' }),
      body: formData,
    };
  }

  // P1: Community resources (list)
  buildCommunityResourcesRequest(filters?: Record<string, string>): {
    url: string; headers: Record<string, string>;
  } {
    let path = TEACHER_ENDPOINTS.COMMUNITY_RESOURCES;
    if (filters && Object.keys(filters).length > 0) {
      const params = new URLSearchParams(filters);
      path += `?${params.toString()}`;
    }
    return {
      url: this.apiClient.buildUrl(path),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P1: Community resource detail
  buildCommunityResourceDetailRequest(resourceId: string): {
    url: string; headers: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(TEACHER_ENDPOINTS.COMMUNITY_RESOURCE_DETAIL(resourceId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // P1: Community review queue
  buildCommunityReviewQueueRequest(courseId?: string): {
    url: string; headers: Record<string, string>;
  } {
    let path = TEACHER_ENDPOINTS.COMMUNITY_RESOURCES_REVIEW_QUEUE;
    if (courseId) { path += `?course_id=${encodeURIComponent(courseId)}`; }
    return {
      url: this.apiClient.buildUrl(path),
      headers: this.apiClient.buildHeaders(),
    };
  }
}
