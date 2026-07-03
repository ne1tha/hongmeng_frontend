// TeacherResourcesModel.ets — W2 Teacher Lane: View models for teacher resource pages.
//
// Covers 3 P1 resource route rows:
//   route-teacher-resources, route-teacher-resources-review (DEPRECATED legacy),
//   route-teacher-resources-upload
//
// Evidence ceiling: shape_validated_host_static.
// Real backend hydration requires W1-BACKEND-ORCH runtime readiness.

import { ApiClient, BasicRequest } from '../../../common/ApiClient';
import { DataState, AsyncPageState, CommunityResourceDTO, defaultTeacherFilters, TeacherListFilters, copyAsyncPageState, TeacherResourceReviewBody, TeacherResourceUploadBody, TeacherCreatedIdDTO } from '../TeacherTypes';

export class TeacherResourcesModel {
  resources: AsyncPageState<CommunityResourceDTO[]>;
  filters: TeacherListFilters;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.resources = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.filters = defaultTeacherFilters();
  }

  getState(): AsyncPageState<CommunityResourceDTO[]> {
    return copyAsyncPageState<CommunityResourceDTO[]>(this.resources);
  }

  async loadResources(): Promise<void> {
    this.resources.state = DataState.LOADING;
    try {
      const req = this.apiClient.buildGetResourcesRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.resources.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.resources.data = resp.body.data === null ? [] : resp.body.data as CommunityResourceDTO[];
        this.resources.state = this.resources.data.length === 0 ? DataState.EMPTY : DataState.SUCCESS;
        this.resources.lastUpdatedAt = Date.now();
      } else {
        this.resources.state = DataState.ERROR;
        this.resources.errorMessage = 'Failed to load resources.';
      }
    } catch (_e) {
      this.resources.state = DataState.ERROR;
      this.resources.errorMessage = 'Network error loading resources.';
    }
  }
}

// ============================================================================
// TeacherResourcesReviewModel — resource review queue page state
// This route is DEPRECATED legacy per row-slice notes.
// ============================================================================

export class TeacherResourcesReviewModel {
  reviewQueue: AsyncPageState<CommunityResourceDTO[]>;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.reviewQueue = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
  }

  getState(): AsyncPageState<CommunityResourceDTO[]> {
    return copyAsyncPageState<CommunityResourceDTO[]>(this.reviewQueue);
  }

  async loadReviewQueue(courseId?: string): Promise<void> {
    this.reviewQueue.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(`/api/v1/resources/review-queue${courseId ? `?course_id=${encodeURIComponent(courseId)}` : ''}`),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.reviewQueue.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.reviewQueue.data = resp.body.data === null ? [] : resp.body.data as CommunityResourceDTO[];
        this.reviewQueue.state = DataState.SUCCESS;
        this.reviewQueue.lastUpdatedAt = Date.now();
      } else {
        this.reviewQueue.state = DataState.ERROR;
        this.reviewQueue.errorMessage = 'Failed to load review queue.';
      }
    } catch (_e) {
      this.reviewQueue.state = DataState.ERROR;
      this.reviewQueue.errorMessage = 'Network error loading review queue.';
    }
  }

  async approveResource(resourceId: string): Promise<boolean> {
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(`/api/v1/resources/${resourceId}/review`),
        headers: this.apiClient.buildHeaders(),
      };
      const body: TeacherResourceReviewBody = { action: 'approve' };
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, body);
      return resp !== null && resp.status === 200;
    } catch {
      return false;
    }
  }

  async rejectResource(resourceId: string, reason?: string): Promise<boolean> {
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(`/api/v1/resources/${resourceId}/review`),
        headers: this.apiClient.buildHeaders(),
      };
      const body: TeacherResourceReviewBody = { action: 'reject' };
      if (reason) { body.reason = reason; }
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, body);
      return resp !== null && resp.status === 200;
    } catch {
      return false;
    }
  }
}

// ============================================================================
// TeacherResourcesUploadModel — resource upload page state
// ============================================================================

export class TeacherResourcesUploadModel {
  isUploading: boolean;
  uploadProgress: number;
  uploadError: string | null;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.isUploading = false;
    this.uploadProgress = 0;
    this.uploadError = null;
  }

  /**
   * Upload a resource. In production, this would use a real file picker
   * and multipart upload. For now (shape_validated_host_static), the
   * builder is defined but the actual upload requires DevEco runtime.
   */
  async uploadResource(formData: TeacherResourceUploadBody): Promise<string | null> {
    this.isUploading = true;
    this.uploadProgress = 0;
    this.uploadError = null;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl('/api/v1/resources'),
        headers: this.apiClient.buildHeaders({ contentType: 'multipart/form-data' }),
      };
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, formData);
      this.isUploading = false;
      this.uploadProgress = 100;
      if (resp !== null && resp.status === 201 && resp.body) {
        const created = resp.body.data === null ? null : resp.body.data as TeacherCreatedIdDTO;
        return created === null ? null : created.id;
      }
      this.uploadError = 'Upload failed.';
      return null;
    } catch {
      this.isUploading = false;
      this.uploadError = 'Network error during upload.';
      return null;
    }
  }
}
