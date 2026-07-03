// AdminSemestersPage.ets — W2 admin phone lane: Semesters management.
//
// Row: route-admin-semesters (640 LOC web source)
// Web source: app/(app)/admin/semesters/page.tsx
//
// CRUD for semesters per academic year with expand/collapse hierarchy:
// list years → expand year → list semesters → create/edit/delete/set-current.
// Admin role guard required.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, UiErrorState } from '../../common/ApiClient';
import { AuthClient, SessionStatus } from '../../common/AuthClient';
import { AcademicYear } from './AdminAcademicYearsPage';

// ============================================================================
// Semester DTO
// ============================================================================

export interface Semester {
  semester_id: string;
  academic_year_id: string;
  name: string;
  term_order: number;
  start_date: string;
  end_date: string;
  enrollment_start: string;
  enrollment_end: string;
  is_current: boolean;
}

export interface SemesterListResponse {
  data: Semester[];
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

export enum SemestersLoadState {
  LOADING = 'loading',
  LOADED = 'loaded',
  ERROR = 'error',
  EMPTY = 'empty',
}

export interface SemestersPageState {
  years: AcademicYear[];
  semesters: Semester[];
  expandedYearIds: Set<string>;
  loadState: SemestersLoadState;
  showCreateForm: boolean;
  selectedYearId: string | null;
  editingId: string | null;
  error: UiErrorState | null;
  deletingId: string | null;
}

// ============================================================================
// Semesters API endpoints
// ============================================================================

const API_V1 = '/api/v1';

export const SEMESTERS_ENDPOINTS = {
  LIST: `${API_V1}/admin/semesters`,
  CREATE: `${API_V1}/admin/semesters`,
  UPDATE: (semesterId: string) => `${API_V1}/admin/semesters/${encodeURIComponent(semesterId)}`,
  DELETE: (semesterId: string) => `${API_V1}/admin/semesters/${encodeURIComponent(semesterId)}`,
  SET_CURRENT: (semesterId: string) => `${API_V1}/admin/semesters/${encodeURIComponent(semesterId)}/set-current`,
} as const;

// ============================================================================
// SemestersViewModel
// ============================================================================

export class SemestersViewModel {
  private state: SemestersPageState;
  private apiClient: ApiClient;
  private authClient: AuthClient;

  constructor(apiClient: ApiClient, authClient: AuthClient) {
    this.apiClient = apiClient;
    this.authClient = authClient;
    this.state = {
      years: [],
      semesters: [],
      expandedYearIds: new Set(),
      loadState: SemestersLoadState.LOADING,
      showCreateForm: false,
      selectedYearId: null,
      editingId: null,
      error: null,
      deletingId: null,
    };
  }

  getState(): SemestersPageState {
    return {
      ...this.state,
      expandedYearIds: new Set(this.state.expandedYearIds),
    };
  }

  checkAdminAccess(): boolean {
    return this.authClient.getSessionStatus() === SessionStatus.AUTHENTICATED
      && this.authClient.isAuthenticated();
  }

  // ---- Request builders ----

  buildListRequest(): { url: string; headers: Record<string, string> } {
    return {
      url: this.apiClient.buildUrl(SEMESTERS_ENDPOINTS.LIST),
      headers: this.apiClient.buildHeaders(),
    };
  }

  buildCreateRequest(body: {
    academic_year_id: string;
    name: string;
    term_order: number;
    start_date: string;
    end_date: string;
    enrollment_start: string;
    enrollment_end: string;
  }): { url: string; headers: Record<string, string>; body: Record<string, Object> } {
    return {
      url: this.apiClient.buildUrl(SEMESTERS_ENDPOINTS.CREATE),
      headers: this.apiClient.buildHeaders(),
      body: body as Record<string, Object>,
    };
  }

  buildDeleteRequest(semesterId: string): { url: string; headers: Record<string, string> } {
    return {
      url: this.apiClient.buildUrl(SEMESTERS_ENDPOINTS.DELETE(semesterId)),
      headers: this.apiClient.buildHeaders(),
    };
  }

  // ---- Group semesters by academic year ----

  getSemestersByYear(yearId: string): Semester[] {
    return this.state.semesters.filter(s => s.academic_year_id === yearId);
  }

  // ---- Expand/collapse ----

  toggleYear(yearId: string): void {
    if (this.state.expandedYearIds.has(yearId)) {
      this.state.expandedYearIds.delete(yearId);
    } else {
      this.state.expandedYearIds.add(yearId);
    }
  }

  isExpanded(yearId: string): boolean {
    return this.state.expandedYearIds.has(yearId);
  }

  // ---- State transitions ----

  transitionToLoading(): void {
    this.state.loadState = SemestersLoadState.LOADING;
    this.state.error = null;
  }

  transitionToLoaded(years: AcademicYear[], semesters: Semester[]): void {
    this.state.years = years;
    this.state.semesters = semesters;
    const hasData = years.length > 0 || semesters.length > 0;
    this.state.loadState = hasData ? SemestersLoadState.LOADED : SemestersLoadState.EMPTY;
    // Auto-expand first year
    if (years.length > 0 && this.state.expandedYearIds.size === 0) {
      this.state.expandedYearIds.add(years[0].academic_year_id);
    }
    this.state.error = null;
  }

  transitionToError(error: UiErrorState): void {
    this.state.loadState = SemestersLoadState.ERROR;
    this.state.error = error;
  }

  showCreate(yearId: string): void {
    this.state.showCreateForm = true;
    this.state.selectedYearId = yearId;
    this.state.editingId = null;
  }

  hideCreate(): void {
    this.state.showCreateForm = false;
    this.state.selectedYearId = null;
  }

  startEdit(semesterId: string): void {
    this.state.editingId = semesterId;
  }

  cancelEdit(): void {
    this.state.editingId = null;
  }

  setDeleting(semesterId: string | null): void {
    this.state.deletingId = semesterId;
  }

  // ---- Placeholder render ----
  //
  // @Entry @Component struct AdminSemestersPage {
  //   build() {
  //     Column() {
  //       if (vm.state.loadState === SemestersLoadState.LOADING) { LoadingProgress() }
  //       else if (vm.state.loadState === SemestersLoadState.ERROR) { ErrorView({...}) }
  //       else if (vm.state.loadState === SemestersLoadState.EMPTY) { EmptyState({...}) }
  //       else {
  //         ForEach(vm.state.years, (year: AcademicYear) => {
  //           // Expandable year section
  //           YearHeader({ year, expanded: vm.isExpanded(year.id), onToggle })
  //           if (vm.isExpanded(year.id)) {
  //             ForEach(vm.getSemestersByYear(year.id), (sem: Semester) => {
  //               SemesterCard({ sem, onEdit, onDelete, onSetCurrent })
  //             })
  //           }
  //         })
  //       }
  //     }
  //   }
  // }
}
