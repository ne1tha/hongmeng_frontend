// TeacherDashboardModel.ets — W2 Teacher Lane: Dashboard view model.
//
// Covers route-teacher-dashboard (2303 LOC web source; split before port).
// Dashboard shows: course list, at-risk students, grading backlog,
// community review queue, KG node review queue, interventions.
//
// Evidence ceiling: shape_validated_host_static.
// Charts/analytics and real-time data require W1-BACKEND-ORCH runtime.

import { ApiClient, BasicRequest } from '../../../common/ApiClient';
import { AuthClient } from '../../../common/AuthClient';
import { DataState, AsyncPageState, TeacherCourseDTO, copyAsyncPageState } from '../TeacherTypes';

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

interface DashboardStatsBackendData {
  pending_reviews: number;
  pending_kg_reviews: number;
  active_exams: number;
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
    // Dashboard stats may be available via /api/v1/teacher/dashboard endpoint
    // This is a best-effort call; if it fails, stats are derived from course data above.
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl('/api/v1/teacher/dashboard'),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp !== null && resp.status === 200 && resp.body) {
        const stats = resp.body.data === null ? null : resp.body.data as DashboardStatsBackendData;
        if (stats === null) { return; }
        this.pendingReviewsCount = stats.pending_reviews || 0;
        this.pendingKgReviewsCount = stats.pending_kg_reviews || 0;
        // Merge into existing stats data
        if (this.stats.data) {
          this.stats.data.pendingReviews = this.pendingReviewsCount;
          this.stats.data.pendingKgReviews = this.pendingKgReviewsCount;
          this.stats.data.activeExams = stats.active_exams || 0;
        }
      }
    } catch {
      // Non-fatal — dashboard degrades gracefully.
    }
  }

  private async loadAtRiskStudents(): Promise<void> {
    this.atRiskStudents.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl('/api/v1/teacher/at-risk-students'),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.atRiskStudents.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        const data = resp.body.data === null ? [] : resp.body.data as AtRiskStudent[];
        this.atRiskStudents.data = data;
        this.atRiskStudents.state = DataState.SUCCESS;
        this.atRiskStudents.lastUpdatedAt = Date.now();
        if (this.stats.data) {
          this.stats.data.atRiskStudentCount = data.length;
        }
      }
    } catch {
      this.atRiskStudents.state = DataState.ERROR;
    }
  }

  private async loadInterventions(): Promise<void> {
    this.interventions.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl('/api/v1/teacher/interventions'),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.interventions.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        const data = resp.body.data === null ? [] : resp.body.data as Intervention[];
        this.interventions.data = data;
        this.interventions.state = DataState.SUCCESS;
        this.interventions.lastUpdatedAt = Date.now();
      }
    } catch {
      this.interventions.state = DataState.ERROR;
    }
  }
}
