// TeacherTasksModel.ets — W2 Teacher Lane: View models for teacher task pages.
//
// Covers 5 P1 task route rows:
//   route-teacher-tasks, route-teacher-tasks-id, route-teacher-tasks-id-edit,
//   route-teacher-tasks-id-grade, route-teacher-tasks-new
//
// Evidence ceiling: shape_validated_host_static.
// Real backend hydration requires W1-BACKEND-ORCH runtime readiness.

import { ApiClient, BasicRequest } from '../../../common/ApiClient';
import { DataState, AsyncPageState, TeacherTaskDTO, TaskSubmissionDTO, defaultTeacherFilters, TeacherListFilters, copyAsyncPageState, copyTeacherListFilters, setTeacherListFilter, TeacherTaskBulkDeleteBody, TeacherTaskGradeBody, TeacherTaskUpdateBody, TeacherTaskCreateBody, TeacherCreatedIdDTO } from '../TeacherTypes';
import { TeacherLiveEndpoints, teacherMissingIdMessage } from '../TeacherLiveContract';

// ============================================================================
// TeacherTasksModel — task list page state
// ============================================================================

export class TeacherTasksModel {
  tasks: AsyncPageState<TeacherTaskDTO[]>;
  filters: TeacherListFilters;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.tasks = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.filters = defaultTeacherFilters();
  }

  getState(): AsyncPageState<TeacherTaskDTO[]> {
    return copyAsyncPageState<TeacherTaskDTO[]>(this.tasks);
  }

  getFilters(): TeacherListFilters {
    return copyTeacherListFilters(this.filters);
  }

  setFilter(key: string, value: string | number): void {
    setTeacherListFilter(this.filters, key, value);
  }

  async loadTasks(courseId?: string): Promise<void> {
    if (!courseId || courseId.length === 0) {
      this.tasks.data = [];
      this.tasks.state = DataState.ERROR;
      this.tasks.errorMessage = teacherMissingIdMessage('任务列表');
      this.tasks.retryCount += 1;
      return;
    }
    this.tasks.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASKS(courseId || '')),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.tasks.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        let tasks = resp.body.data === null ? [] : resp.body.data as TeacherTaskDTO[];
        if (courseId) { tasks = tasks.filter(t => t.course_id === courseId); }
        this.tasks.data = tasks;
        this.tasks.state = tasks.length === 0 ? DataState.EMPTY : DataState.SUCCESS;
        this.tasks.lastUpdatedAt = Date.now();
      } else {
        this.tasks.state = DataState.ERROR;
        this.tasks.errorMessage = 'Failed to load tasks.';
      }
    } catch (_e) {
      this.tasks.state = DataState.ERROR;
      this.tasks.errorMessage = 'Network error loading tasks.';
    }
  }

  async deleteTask(taskId: string): Promise<boolean> {
    void taskId;
    // DELETE /api/v1/tasks/{id} is absent in the W2 live OpenAPI.
    // Return false so UI shows unsupported/failure instead of local removal.
    return false;
  }

  async bulkDelete(taskIds: string[]): Promise<boolean> {
    const body: TeacherTaskBulkDeleteBody = { task_ids: taskIds };
    void body;
    // Bulk delete is absent in the W2 live OpenAPI.
    return false;
  }
}

// ============================================================================
// TeacherTaskDetailModel — single task detail page state
// ============================================================================

export class TeacherTaskDetailModel {
  task: AsyncPageState<TeacherTaskDTO>;
  submissions: AsyncPageState<TaskSubmissionDTO[]>;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.task = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.submissions = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
  }

  getTaskState(): AsyncPageState<TeacherTaskDTO> {
    return copyAsyncPageState<TeacherTaskDTO>(this.task);
  }

  getSubmissionsState(): AsyncPageState<TaskSubmissionDTO[]> {
    return copyAsyncPageState<TaskSubmissionDTO[]>(this.submissions);
  }

  async loadTask(taskId: string): Promise<void> {
    this.task.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASK_DETAIL(taskId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.task.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.task.data = resp.body.data as TeacherTaskDTO;
        this.task.state = DataState.SUCCESS;
        this.task.lastUpdatedAt = Date.now();
      } else if (resp.status === 404) {
        this.task.state = DataState.ERROR;
        this.task.errorMessage = 'Task not found.';
      } else {
        this.task.state = DataState.ERROR;
        this.task.errorMessage = 'Failed to load task.';
      }
    } catch (_e) {
      this.task.state = DataState.ERROR;
      this.task.errorMessage = 'Network error loading task.';
    }

    await this.loadSubmissions(taskId);
  }

  private async loadSubmissions(taskId: string): Promise<void> {
    this.submissions.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASK_SUBMISSIONS(taskId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.submissions.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.submissions.data = resp.body.data === null ? [] : resp.body.data as TaskSubmissionDTO[];
        this.submissions.state = DataState.SUCCESS;
        this.submissions.lastUpdatedAt = Date.now();
      }
    } catch (_e) {
      this.submissions.state = DataState.ERROR;
      this.submissions.errorMessage = 'Network error loading submissions.';
    }
  }
}

// ============================================================================
// TeacherTaskEditModel — edit task page state (with code editor widget risk)
// ============================================================================

export class TeacherTaskEditModel {
  task: AsyncPageState<TeacherTaskDTO>;
  isSaving: boolean;
  private apiClient: ApiClient;
  // Widget debt: code editor (Monaco) — W0-ARCH v2 §5 critical-path widget.
  // ArkWeb bridge required; falls under W4-WIDGETS. For now: native text fallback.
  widgetMode: 'native_text' | 'arkweb_bridge';

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.task = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.isSaving = false;
    this.widgetMode = 'native_text'; // fallback until ArkWeb bridge is verified
  }

  getState(): AsyncPageState<TeacherTaskDTO> {
    return copyAsyncPageState<TeacherTaskDTO>(this.task);
  }

  async loadTask(taskId: string): Promise<void> {
    this.task.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASK_DETAIL(taskId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.task.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.task.data = resp.body.data as TeacherTaskDTO;
        this.task.state = DataState.SUCCESS;
        this.task.lastUpdatedAt = Date.now();
      } else {
        this.task.state = DataState.ERROR;
        this.task.errorMessage = 'Failed to load task for editing.';
      }
    } catch (_e) {
      this.task.state = DataState.ERROR;
      this.task.errorMessage = 'Network error loading task.';
    }
  }

  async saveTask(taskId: string, updates: TeacherTaskUpdateBody): Promise<boolean> {
    this.isSaving = true;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASK_DETAIL(taskId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('PATCH', req.url, req.headers, updates);
      this.isSaving = false;
      return resp !== null && resp.status === 200;
    } catch {
      this.isSaving = false;
      return false;
    }
  }
}

// ============================================================================
// TeacherTaskGradeModel — grading page state (with code diff viewer widget risk)
// ============================================================================

export class TeacherTaskGradeModel {
  task: AsyncPageState<TeacherTaskDTO>;
  submissions: AsyncPageState<TaskSubmissionDTO[]>;
  selectedSubmission: TaskSubmissionDTO | null;
  isSaving: boolean;
  private apiClient: ApiClient;
  // Widget debt: code diff viewer — W0-ARCH v2 §5 critical-path widget.
  widgetMode: 'native_text' | 'arkweb_bridge';

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.task = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.submissions = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.selectedSubmission = null;
    this.isSaving = false;
    this.widgetMode = 'native_text'; // fallback until ArkWeb bridge is verified
  }

  getTaskState(): AsyncPageState<TeacherTaskDTO> {
    return copyAsyncPageState<TeacherTaskDTO>(this.task);
  }

  getSubmissionsState(): AsyncPageState<TaskSubmissionDTO[]> {
    return copyAsyncPageState<TaskSubmissionDTO[]>(this.submissions);
  }

  async loadTask(taskId: string): Promise<void> {
    this.task.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASK_DETAIL(taskId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.task.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.task.data = resp.body.data as TeacherTaskDTO;
        this.task.state = DataState.SUCCESS;
        this.task.lastUpdatedAt = Date.now();
      } else {
        this.task.state = DataState.ERROR;
        this.task.errorMessage = 'Failed to load task.';
      }
    } catch (_e) {
      this.task.state = DataState.ERROR;
      this.task.errorMessage = 'Network error loading task.';
    }

    await this.loadSubmissions(taskId);
  }

  private async loadSubmissions(taskId: string): Promise<void> {
    this.submissions.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASK_SUBMISSIONS(taskId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.submissions.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.submissions.data = resp.body.data === null ? [] : resp.body.data as TaskSubmissionDTO[];
        this.submissions.state = this.submissions.data.length === 0 ? DataState.EMPTY : DataState.SUCCESS;
        this.submissions.lastUpdatedAt = Date.now();
      }
    } catch (_e) {
      this.submissions.state = DataState.ERROR;
      this.submissions.errorMessage = 'Network error loading submissions.';
    }
  }

  selectSubmission(submission: TaskSubmissionDTO | null): void {
    this.selectedSubmission = submission;
  }

  async submitGrade(submissionId: string, score: number, maxScore: number, feedback?: string): Promise<boolean> {
    this.isSaving = true;
    const body: TeacherTaskGradeBody = { score: score, max_score: maxScore };
    if (feedback) { body.feedback = feedback; }
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.SUBMISSION_GRADE(submissionId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, body);
      this.isSaving = false;
      return resp !== null && resp.status === 200;
    } catch {
      this.isSaving = false;
      return false;
    }
  }
}

// ============================================================================
// TeacherTaskNewModel — create new task page state
// ============================================================================

export class TeacherTaskNewModel {
  isSaving: boolean;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.isSaving = false;
  }

  async createTask(taskData: TeacherTaskCreateBody): Promise<string | null> {
    this.isSaving = true;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.TASKS()),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, taskData);
      this.isSaving = false;
      if (resp !== null && resp.status === 201 && resp.body) {
        const created = resp.body.data === null ? null : resp.body.data as TeacherCreatedIdDTO;
        return created === null ? null : created.id;
      }
      return null;
    } catch {
      this.isSaving = false;
      return null;
    }
  }
}
