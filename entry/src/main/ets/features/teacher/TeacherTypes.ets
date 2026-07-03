// TeacherTypes.ets — W2 Teacher Lane: Domain types, DTOs, and enum definitions.
//
// Evidence ceiling: shape_validated_host_static.
// These types mirror the web source contracts for teacher role surfaces.
// Real backend hydration requires W1-BACKEND-ORCH runtime readiness.

import { CourseDTO, TaskDTO, StudentDTO } from '../../common/ApiClient';

// ============================================================================
// Teacher-specific DTOs
// ============================================================================

/** Course with teacher-specific metadata (students, sections, stats). */
export interface TeacherCourseDTO extends CourseDTO {
  student_count?: number;
  section_count?: number;
  task_count?: number;
  material_count?: number;
  pending_review_count?: number;
  published: boolean;
}

/** Section within a course. */
export interface SectionDTO {
  id: string;
  course_id: string;
  name: string;
  student_count: number;
  created_at: string;
}

/** Section student enrollment. */
export interface SectionStudentDTO {
  id: string;
  section_id: string;
  student_id: string;
  student_name: string;
  student_email: string;
  enrolled_at: string;
}

/** Material in a course. */
export interface MaterialDTO {
  id: string;
  course_id: string;
  name: string;
  type: 'document' | 'video' | 'link' | 'other';
  url?: string;
  size_bytes?: number;
  kg_status?: 'pending' | 'processing' | 'complete' | 'failed';
  created_at: string;
}

/** Material upload result. */
export interface MaterialUploadResult {
  track_id: string;
  status: 'queued' | 'processing' | 'complete' | 'failed';
  material_id?: string;
}

/** Task with teacher-specific metadata (submission counts, grading status). */
export interface TeacherTaskDTO extends TaskDTO {
  submission_count: number;
  graded_count: number;
  average_score?: number;
  published: boolean;
}

/** Task submission for grading. */
export interface TaskSubmissionDTO {
  id: string;
  task_id: string;
  student_id: string;
  student_name: string;
  content: Record<string, Object>;
  submitted_at: string;
  grade?: SubmissionGradeDTO;
  status: 'submitted' | 'grading' | 'graded' | 'returned';
}

/** Submission grade. */
export interface SubmissionGradeDTO {
  id: string;
  score: number;
  max_score: number;
  feedback?: string;
  graded_at: string;
  graded_by: string;
}

/** Announcement. */
export interface AnnouncementDTO {
  id: string;
  course_id: string;
  title: string;
  content: string;
  pinned: boolean;
  created_at: string;
}

/** Exam session. */
export interface ExamSessionDTO {
  id: string;
  exam_id: string;
  course_id: string;
  title: string;
  status: 'draft' | 'active' | 'paused' | 'ended';
  started_at?: string;
  ended_at?: string;
  duration_minutes: number;
  student_count: number;
  submitted_count: number;
}

/** Exam analytics. */
export interface ExamAnalyticsDTO {
  exam_id: string;
  average_score: number;
  median_score: number;
  max_score: number;
  min_score: number;
  std_deviation: number;
  score_distribution: Record<string, number>;
  question_stats: QuestionStatDTO[];
}

/** Question statistics. */
export interface QuestionStatDTO {
  question_id: string;
  question_text: string;
  average_score: number;
  max_score: number;
  correct_rate: number;
  difficulty_index: number;
}

/** Grade entry for gradebook. */
export interface GradeEntryDTO {
  student_id: string;
  student_name: string;
  task_id: string;
  task_title: string;
  task_type: string;
  score: number;
  max_score: number;
  graded_at?: string;
}

/** Gradebook summary. */
export interface GradeSummaryDTO {
  course_id: string;
  student_count: number;
  task_count: number;
  entries: GradeEntryDTO[];
  averages: Record<string, number>;
}

/** Question bank item. */
export interface QuestionBankDTO {
  id: string;
  title: string;
  description: string;
  question_count: number;
  tags: string[];
  created_at: string;
}

/** Question bank detail. */
export interface QuestionBankDetailDTO extends QuestionBankDTO {
  questions: QuestionDTO[];
}

/** Question. */
export interface QuestionDTO {
  id: string;
  type: 'multiple_choice' | 'true_false' | 'short_answer' | 'essay' | 'code';
  text: string;
  options?: string[];
  correct_answer?: string;
  points: number;
  difficulty: 'easy' | 'medium' | 'hard';
}

/** Poll. */
export interface PollDTO {
  id: string;
  course_id: string;
  question: string;
  options: string[];
  status: 'draft' | 'active' | 'closed';
  created_at: string;
  closes_at?: string;
  total_votes: number;
  results: Record<string, number>; // option → vote count
}

/** Exam monitoring live session. */
export interface ExamMonitorLiveDTO {
  session_id: string;
  exam_id: string;
  status: 'active' | 'paused' | 'ended';
  active_student_count: number;
  flagged_count: number;
  violations: ExamViolationDTO[];
  started_at: string;
}

/** Exam violation. */
export interface ExamViolationDTO {
  student_id: string;
  student_name: string;
  type: 'tab_switch' | 'window_blur' | 'face_not_detected' | 'multiple_faces' | 'suspicious_movement';
  timestamp: string;
  severity: 'low' | 'medium' | 'high';
}

/** KG material status. */
export interface KgMaterialDTO {
  id: string;
  name: string;
  status: 'pending' | 'processing' | 'complete' | 'failed';
  node_count?: number;
  track_id: string;
  created_at: string;
}

/** KG node. */
export interface KgNodeDTO {
  id: string;
  label: string;
  type: string;
  properties: Record<string, Object>;
  status: 'pending_review' | 'approved' | 'rejected';
  proposed_by?: string;
  created_at: string;
}

/** KG review queue item. */
export interface KgReviewQueueItemDTO {
  node_id: string;
  label: string;
  proposed_by_name: string;
  status: 'pending_review';
  created_at: string;
  course_id?: string;
}

/** Community resource. */
export interface CommunityResourceDTO {
  id: string;
  title: string;
  description: string;
  type: string;
  url?: string;
  author_name: string;
  status: 'pending_review' | 'approved' | 'rejected';
  created_at: string;
}

/** Student detail for teacher view. */
export interface TeacherStudentDTO extends StudentDTO {
  course_ids: string[];
  section_ids: string[];
  attendance_rate?: number;
  average_score?: number;
  submission_rate?: number;
  risk_level?: 'low' | 'medium' | 'high' | 'at_risk';
}

// ============================================================================
// State enums — component state management
// ============================================================================

/** Generic async data state for view models. */
export enum DataState {
  IDLE = 'IDLE',
  LOADING = 'LOADING',
  SUCCESS = 'SUCCESS',
  EMPTY = 'EMPTY',
  ERROR = 'ERROR',
  OFFLINE = 'OFFLINE',
}

// ============================================================================
// View model types — state containers for each teacher page
// ============================================================================

/** Standard async state wrapper for all teacher pages. */
export interface AsyncPageState<T> {
  data: T | null;
  state: DataState;
  errorMessage: string | null;
  retryCount: number;
  lastUpdatedAt: number | null;
}

/** Filter/query params persisted to component state. */
export interface TeacherListFilters {
  courseId?: string;
  searchQuery: string;
  sortBy: string;
  sortOrder: 'asc' | 'desc';
  status?: string;
  page: number;
  pageSize: number;
}

/** Default factory for list filters. */
export function defaultTeacherFilters(): TeacherListFilters {
  return {
    searchQuery: '',
    sortBy: 'created_at',
    sortOrder: 'desc',
    page: 1,
    pageSize: 20,
  };
}


// ============================================================================
// ArkTS-strict helper types — explicit request/body/state shapes
// ============================================================================

export interface TeacherStringBody {
  value: string;
}

export interface TeacherCourseCreateBody {
  name: string;
  status: string;
}

export interface TeacherCourseStatusBody {
  status: string;
}

export interface TeacherTaskBulkDeleteBody {
  task_ids: string[];
}

export interface TeacherTaskGradeBody {
  score: number;
  max_score: number;
  feedback?: string;
}

export interface TeacherTaskUpdateBody {
  title: string;
  description: string;
}

export interface TeacherTaskCreateBody {
  title: string;
  course_id: string;
  type: string;
  description: string;
  deadline: string;
}

export interface TeacherResourceReviewBody {
  action: string;
  reason?: string;
}

export interface TeacherResourceUploadBody {
  title: string;
  description: string;
  type: string;
}

export interface TeacherAttendanceMarkBody {
  student_ids: string[];
  status: string;
}

export interface TeacherCreatedIdDTO {
  id: string;
}

export interface TeacherAttendanceEntryDTO {
  studentId: string;
  status: string;
}

export function copyAsyncPageState<T>(source: AsyncPageState<T>): AsyncPageState<T> {
  return {
    data: source.data,
    state: source.state,
    errorMessage: source.errorMessage,
    retryCount: source.retryCount,
    lastUpdatedAt: source.lastUpdatedAt,
  };
}

export function copyTeacherListFilters(source: TeacherListFilters): TeacherListFilters {
  const filters: TeacherListFilters = {
    searchQuery: source.searchQuery,
    sortBy: source.sortBy,
    sortOrder: source.sortOrder,
    page: source.page,
    pageSize: source.pageSize,
  };
  if (source.courseId !== undefined) {
    filters.courseId = source.courseId;
  }
  if (source.status !== undefined) {
    filters.status = source.status;
  }
  return filters;
}

export function setTeacherListFilter(filters: TeacherListFilters, key: string, value: string | number): void {
  if (key === 'courseId' && typeof value === 'string') {
    filters.courseId = value;
  } else if (key === 'searchQuery' && typeof value === 'string') {
    filters.searchQuery = value;
  } else if (key === 'sortBy' && typeof value === 'string') {
    filters.sortBy = value;
  } else if (key === 'sortOrder' && value === 'asc') {
    filters.sortOrder = 'asc';
  } else if (key === 'sortOrder' && value === 'desc') {
    filters.sortOrder = 'desc';
  } else if (key === 'status' && typeof value === 'string') {
    filters.status = value;
  } else if (key === 'page' && typeof value === 'number') {
    filters.page = value;
  } else if (key === 'pageSize' && typeof value === 'number') {
    filters.pageSize = value;
  }
}
