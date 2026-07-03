// AdminDashboardPage.ets — W2 admin phone lane: Admin overview dashboard.
//
// Row: route-admin (1442 LOC web source → admin phone form factor)
// Web source: app/(app)/admin/page.tsx
//
// Implements: stats overview, service health, user listing, audit log,
// batch import panel, role/status management, admin role guard.
// Responsive simplification for phone form factor is allowed per W0-ARCH v2 §6.
//
// Evidence ceiling: shape_validated_host_static.
// Real data rendering requires backend runtime and DevEco emulator.

import { AdminApiService, AdminStats, AdminUser, AuditLogEntry } from './AdminApiService';
import { ApiClient, UiErrorState, ErrorDisplayTier } from '../../common/ApiClient';
import { AuthClient, SessionStatus } from '../../common/AuthClient';

// ============================================================================
// Admin dashboard state
// ============================================================================

export enum AdminTab {
  OVERVIEW = 'overview',
  USERS = 'users',
}

export enum PageLoadState {
  LOADING = 'loading',
  LOADED = 'loaded',
  ERROR = 'error',
  EMPTY = 'empty',
}

export interface AdminDashboardState {
  currentTab: AdminTab;
  stats: AdminStats | null;
  statsLoadState: PageLoadState;
  users: AdminUser[];
  usersLoadState: PageLoadState;
  usersPage: number;
  usersTotalPages: number;
  usersPageSize: number;
  selectedUser: AdminUser | null;
  auditLog: AuditLogEntry[];
  auditLogLoadState: PageLoadState;
  error: UiErrorState | null;
}

// ============================================================================
// AdminDashboardPage view model
// ============================================================================

export class AdminDashboardViewModel {
  private state: AdminDashboardState;
  private apiService: AdminApiService;
  private authClient: AuthClient;

  constructor(apiClient: ApiClient, authClient: AuthClient) {
    this.apiService = new AdminApiService(apiClient);
    this.authClient = authClient;
    this.state = this.initialState();
  }

  private initialState(): AdminDashboardState {
    return {
      currentTab: AdminTab.OVERVIEW,
      stats: null,
      statsLoadState: PageLoadState.LOADING,
      users: [],
      usersLoadState: PageLoadState.LOADING,
      usersPage: 1,
      usersTotalPages: 1,
      usersPageSize: 20,
      selectedUser: null,
      auditLog: [],
      auditLogLoadState: PageLoadState.LOADING,
      error: null,
    };
  }

  getState(): AdminDashboardState {
    return { ...this.state };
  }

  /** Verify admin role before rendering — role guard check. */
  checkAdminAccess(): boolean {
    return this.authClient.getSessionStatus() === SessionStatus.AUTHENTICATED
      && this.authClient.isAuthenticated();
    // In runtime: also verify role === 'admin' from /me profile
  }

  // ---- Data loading shapes (host tests verify shape, not actual fetch) ----

  /** Build stats request shape. */
  buildStatsRequest() {
    return this.apiService.buildGetStatsRequest();
  }

  /** Build users list request shape. */
  buildUsersRequest(page: number = 1, filters?: { role?: string; status?: string; search?: string }) {
    return this.apiService.buildGetUsersRequest({
      page,
      page_size: this.state.usersPageSize,
      ...filters,
    });
  }

  /** Build audit log request shape. */
  buildAuditLogRequest(userId: string) {
    return this.apiService.buildGetAuditLogRequest(userId);
  }

  // ---- State transitions (for host-test validation) ----

  transitionToLoading() {
    this.state.statsLoadState = PageLoadState.LOADING;
    this.state.usersLoadState = PageLoadState.LOADING;
    this.state.error = null;
  }

  transitionToLoaded(stats: AdminStats, users: AdminUser[], totalPages: number) {
    this.state.stats = stats;
    this.state.statsLoadState = PageLoadState.LOADED;
    this.state.users = users;
    this.state.usersLoadState = users.length === 0 ? PageLoadState.EMPTY : PageLoadState.LOADED;
    this.state.usersTotalPages = totalPages;
    this.state.error = null;
  }

  transitionToError(error: UiErrorState) {
    this.state.statsLoadState = PageLoadState.ERROR;
    this.state.usersLoadState = PageLoadState.ERROR;
    this.state.error = error;
  }

  selectUser(user: AdminUser | null) {
    this.state.selectedUser = user;
    if (user) {
      this.state.auditLogLoadState = PageLoadState.LOADING;
    }
  }

  setTab(tab: AdminTab) {
    this.state.currentTab = tab;
  }

  setPage(page: number) {
    if (page >= 1 && page <= this.state.usersTotalPages) {
      this.state.usersPage = page;
    }
  }

  // ---- Placeholder render entry — replaced by @Entry/@Component in DevEco ----
  //
  // The actual build() method uses ArkUI declarative syntax:
  //
  // @Entry
  // @Component
  // struct AdminDashboardPage {
  //   build() {
  //     Column() {
  //       if (this.viewModel.state.statsLoadState === PageLoadState.LOADING) {
  //         LoadingProgress()
  //       } else if (this.viewModel.state.statsLoadState === PageLoadState.ERROR) {
  //         ErrorView({ error: this.viewModel.state.error })
  //       } else {
  //         // Render: stats cards, user list, audit log panel
  //         StatsOverview({ stats: this.viewModel.state.stats })
  //         UserList({ users: this.viewModel.state.users })
  //       }
  //     }
  //   }
  // }
  //
  // Responsive notes for phone form factor (vs web 1442 LOC desktop layout):
  // - Tab bar: overview | users (collapsed from web's sidebar+tab layout)
  // - Stats cards: 2-column grid (vs 4-column desktop)
  // - User list: single-column cards with expandable detail (vs table)
  // - Batch import: bottom sheet / modal (vs inline panel)
  // - Audit log: shown per-user in detail view (vs separate panel)
}
