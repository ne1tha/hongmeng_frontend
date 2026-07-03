// AdminAcademicYearsPage.ets — W2 admin phone lane: Academic years management.
//
// Row: route-admin-academic-years (466 LOC web source)
// Web source: app/(app)/admin/academic-years/page.tsx
//
// CRUD for academic years: list, create, edit name/dates, set current, delete.
// Admin role guard required.
//
// Evidence ceiling: host/static plus W2 live HTTP probe for list endpoint on port 18001.

import { ApiClient, UiErrorState } from '../../common/ApiClient';
import { AuthClient, SessionStatus } from '../../common/AuthClient';

// ============================================================================
// Academic year DTO
// ============================================================================

export interface AcademicYear {
  academic_year_id: string;
  name: string;
  start_date: string;
  end_date: string;
  is_current: boolean;
  created_at: string;
}

export interface AcademicYearListResponse {
  data: AcademicYear[];
  pagination: {
    page: number;
    page_size: number;
    total_items: number;
    total_pages: number;
  };
}

// ============================================================================
// Page state
// ============================================================================

export enum AcademicYearsLoadState {
  LOADING = 'loading',
  LOADED = 'loaded',
  ERROR = 'error',
  EMPTY = 'empty',
}

export interface AcademicYearsPageState {
  years: AcademicYear[];
  loadState: AcademicYearsLoadState;
  showCreateForm: boolean;
  editingId: string | null;
  error: UiErrorState | null;
  deletingId: string | null;
}

// ============================================================================
// Academic Years API endpoints
// ============================================================================

const API_V1 = '/api/v1';

export const ACADEMIC_YEARS_ENDPOINTS = {
  LIST: `${API_V1}/academic-years`,
  CREATE: `${API_V1}/academic-years`,
  UPDATE: (yearId: string) => `${API_V1}/academic-years/${encodeURIComponent(yearId)}`,
  DELETE: (yearId: string) => `${API_V1}/academic-years/${encodeURIComponent(yearId)}`,
  YEAR_SEMESTERS: (yearId: string) => `${API_V1}/academic-years/${encodeURIComponent(yearId)}/semesters`,
} as const;

// ============================================================================
// AcademicYearsViewModel
// ============================================================================

export class AcademicYearsViewModel {
  private state: AcademicYearsPageState;
  private apiClient: ApiClient;
  private authClient: AuthClient;

  constructor(apiClient: ApiClient, authClient: AuthClient) {
    this.apiClient = apiClient;
    this.authClient = authClient;
    this.state = {
      years: [],
      loadState: AcademicYearsLoadState.LOADING,
      showCreateForm: false,
      editingId: null,
      error: null,
      deletingId: null,
    };
  }

  getState(): AcademicYearsPageState {
    return { ...this.state };
  }

  checkAdminAccess(): boolean {
    return this.authClient.getSessionStatus() === SessionStatus.AUTHENTICATED
      && this.authClient.isAuthenticated();
  }

  // ---- Request builders ----

  buildListRequest(): { url: string; headers: Record<string, string> } {
    return {
      url: this.apiClient.buildUrl(ACADEMIC_YEARS_ENDPOINTS.LIST),
      headers: this.apiClient.buildHeaders(),
    };
  }

  buildCreateRequest(name: string, startDate: string, endDate: string): {
    url: string;
    headers: Record<string, string>;
    body: Record<string, string>;
  } {
    return {
      url: this.apiClient.buildUrl(ACADEMIC_YEARS_ENDPOINTS.CREATE),
      headers: this.apiClient.buildHeaders(),
      body: { name, start_date: startDate, end_date: endDate },
    };
  }

  buildDeleteRequest(yearId: string): { url: string; headers: Record<string, string> } {
    return {
      url: this.apiClient.buildUrl(ACADEMIC_YEARS_ENDPOINTS.DELETE(yearId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // ---- State transitions ----

  transitionToLoading(): void {
    this.state.loadState = AcademicYearsLoadState.LOADING;
    this.state.error = null;
  }

  transitionToLoaded(years: AcademicYear[]): void {
    this.state.years = years;
    this.state.loadState = years.length === 0
      ? AcademicYearsLoadState.EMPTY
      : AcademicYearsLoadState.LOADED;
    this.state.error = null;
  }

  transitionToError(error: UiErrorState): void {
    this.state.loadState = AcademicYearsLoadState.ERROR;
    this.state.error = error;
  }

  showCreate(): void {
    this.state.showCreateForm = true;
    this.state.editingId = null;
  }

  hideCreate(): void {
    this.state.showCreateForm = false;
  }

  startEdit(yearId: string): void {
    this.state.editingId = yearId;
  }

  cancelEdit(): void {
    this.state.editingId = null;
  }

  setDeleting(yearId: string | null): void {
    this.state.deletingId = yearId;
  }

  // ---- Placeholder render ----
  //
  // @Entry @Component struct AdminAcademicYearsPage {
  //   build() {
  //     Column() {
  //       if (vm.state.loadState === AcademicYearsLoadState.LOADING) {
  //         LoadingProgress()
  //       } else if (vm.state.loadState === AcademicYearsLoadState.ERROR) {
  //         ErrorView({ error: vm.state.error })
  //       } else if (vm.state.loadState === AcademicYearsLoadState.EMPTY) {
  //         EmptyState({ message: 'No academic years configured' })
  //         CreateButton({ onTap: () => vm.showCreate() })
  //       } else {
  //         // List of academic year cards with create/edit/delete actions
  //         ForEach(vm.state.years, (year: AcademicYear) => {
  //           AcademicYearCard({ year, onEdit, onDelete, onSetCurrent })
  //         })
  //         if (vm.state.showCreateForm) {
  //           CreateAcademicYearForm({ onSubmit: ..., onCancel: ... })
  //         }
  //       }
  //     }
  //   }
  // }
}
