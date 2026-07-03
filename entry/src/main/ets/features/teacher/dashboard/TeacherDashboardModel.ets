// TeacherDashboardModel.ets — W2 Teacher Lane: Dashboard view model.
//
// Covers route-teacher-dashboard (2303 LOC web source; split before port).
// Dashboard shows: course list, at-risk students, grading backlog,
// community review queue, KG node review queue, interventions.
//
// Evidence ceiling: shape_validated_host_static.
// Charts/analytics and real-time data require W1-BACKEND-ORCH runtime.

import { ApiClient } from '../../../common/ApiClient';
import { AuthClient } from '../../../common/AuthClient';
import { DataState, AsyncPageState, TeacherCourseDTO, copyAsyncPageState } from '../TeacherTypes';
import { TeacherUnsupportedBoundaries } from '../TeacherLiveContract';

export interface DashboardStats {
  totalCourses: number;
  totalStudents: number;
  pendingGrading: number;
  pendingReviews: number;
  pendingKgReviews: number;
  activeExams: number;
  atRiskStudentCount: number;
}

export interface AtRiskStudent {
  studentId: string;
  studentName: string;
  courseId: string;
  courseName: string;
  riskLevel: string;
  reason: string;
}

export interface Intervention {
  id: string;
  studentId: string;
  studentName: string;
  courseId: string;
  courseName: string;
  type: string;
  note: string;
  created_at: string;
}


export class TeacherDashboardModel {
  stats: AsyncPageState<DashboardStats>;
  courses: AsyncPageState<TeacherCourseDTO[]>;
  atRiskStudents: AsyncPageState<AtRiskStudent[]>;
  interventions: AsyncPageState<Intervention[]>;
  pendingGradingCount: number;
  pendingReviewsCount: number;
  pendingKgReviewsCount: number;
  private apiClient: ApiClient;
  private authClient: AuthClient;

  constructor(apiClient: ApiClient, authClient: AuthClient) {
    this.apiClient = apiClient;
    this.authClient = authClient;
    this.stats = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.courses = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.atRiskStudents = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.interventions = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.pendingGradingCount = 0;
    this.pendingReviewsCount = 0;
    this.pendingKgReviewsCount = 0;
  }

  getStatsState(): AsyncPageState<DashboardStats> {
    return copyAsyncPageState<DashboardStats>(this.stats);
  }

  getCoursesState(): AsyncPageState<TeacherCourseDTO[]> {
    return copyAsyncPageState<TeacherCourseDTO[]>(this.courses);
  }

  getAtRiskState(): AsyncPageState<AtRiskStudent[]> {
    return copyAsyncPageState<AtRiskStudent[]>(this.atRiskStudents);
  }

  getInterventionsState(): AsyncPageState<Intervention[]> {
    return copyAsyncPageState<Intervention[]>(this.interventions);
  }

  async loadAll(): Promise<void> {
    this.stats.state = DataState.LOADING;
    // Load courses as primary data source
    await this.loadCourses();

    // Attempt to load dashboard stats (P1: may be unavailable if backend offline)
    await this.loadStats();

    // Load at-risk students (P1)
    await this.loadAtRiskStudents();

    // Load interventions
    await this.loadInterventions();
  }

  private async loadCourses(): Promise<void> {
    this.courses.state = DataState.LOADING;
    try {
      const req = this.apiClient.buildGetCoursesRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.courses.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        const data = resp.body.data === null ? [] : resp.body.data as TeacherCourseDTO[];
        this.courses.data = data;
        this.courses.state = data.length === 0 ? DataState.EMPTY : DataState.SUCCESS;
        this.courses.lastUpdatedAt = Date.now();

        // Derived stats from course data
        this.stats.data = {
          totalCourses: data.length,
          totalStudents: data.reduce((sum, c) => sum + (c.student_count || 0), 0),
          pendingGrading: data.reduce((sum, c) => sum + (c.pending_review_count || 0), 0),
          pendingReviews: this.pendingReviewsCount,
          pendingKgReviews: this.pendingKgReviewsCount,
          activeExams: 0, // requires separate API call
          atRiskStudentCount: 0, // set by loadAtRiskStudents
        };
        this.stats.state = DataState.SUCCESS;
        this.stats.lastUpdatedAt = Date.now();
      } else {
        this.courses.state = DataState.ERROR;
        this.courses.errorMessage = 'Failed to load courses.';
        this.stats.state = DataState.ERROR;
      }
    } catch (_e) {
      this.courses.state = DataState.ERROR;
      this.courses.errorMessage = 'Network error loading courses.';
      this.stats.state = DataState.ERROR;
    }
  }

  private async loadStats(): Promise<void> {
    // Dedicated /api/v1/teacher/dashboard is absent on W2 live backend.
    // Keep derived stats from courses instead of calling a mock-only endpoint.
    void this.authClient;
    if (this.stats.data) {
      this.stats.data.pendingReviews = this.pendingReviewsCount;
      this.stats.data.pendingKgReviews = this.pendingKgReviewsCount;
      this.stats.data.activeExams = 0;
    }
  }

  private async loadAtRiskStudents(): Promise<void> {
    // No lane-level at-risk aggregate endpoint is live on W2. Student-detail can
    // call /api/v1/analytics/student/{id}; dashboard must not fake a risk list.
    this.atRiskStudents.data = [];
    this.atRiskStudents.state = DataState.EMPTY;
    this.atRiskStudents.errorMessage = TeacherUnsupportedBoundaries.DASHBOARD_TEACHER_SUMMARY;
    this.atRiskStudents.lastUpdatedAt = Date.now();
    if (this.stats.data) {
      this.stats.data.atRiskStudentCount = 0;
    }
  }

  private async loadInterventions(): Promise<void> {
    // Intervention list endpoint is absent on W2 live backend; do not show local fake entries.
    this.interventions.data = [];
    this.interventions.state = DataState.EMPTY;
    this.interventions.errorMessage = TeacherUnsupportedBoundaries.DASHBOARD_TEACHER_SUMMARY;
    this.interventions.lastUpdatedAt = Date.now();
  }
}
