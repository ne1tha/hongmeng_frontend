// AdminDashboardPage.ets — W2 admin dashboard wired to contract-backed data.
// Live evidence target: /api/v1/admin/stats, /api/v1/admin/users, /api/v1/admin/audit-log.

import { ApiClient } from '../common/ApiClient';
import { RuntimeConfig } from '../common/RuntimeConfig';
import { AdminApiService, AdminStats, AdminUser, AuditLogEntry, AdminDataState, ADMIN_BACKEND_BOUNDARIES } from '../features/admin/AdminApiService';

@Entry
@Component
struct AdminDashboardPage {
  private apiClient: ApiClient = new ApiClient();
  private adminApi: AdminApiService = new AdminApiService(this.apiClient);

  @State loadState: AdminDataState = AdminDataState.LOADING;
  @State stats: AdminStats | null = null;
  @State users: AdminUser[] = [];
  @State auditLog: AuditLogEntry[] = [];
  @State message: string = 'Loading admin dashboard…';
  @State searchText: string = '';
  @State actionMessage: string = '';

  aboutToAppear(): void {
    this.loadDashboard();
  }

  private async loadDashboard(): Promise<void> {
    this.actionMessage = '';
    if (RuntimeConfig.shouldUseMockData()) {
      this.loadState = AdminDataState.MOCK_ONLY;
      this.message = 'Admin dashboard is in mockDataMode=true. Live admin data requires mockDataMode=false and an admin Bearer session.';
      return;
    }

    this.loadState = AdminDataState.LOADING;
    this.message = 'Loading admin dashboard from backend…';
    const result = await this.adminApi.fetchDashboardBundle(1, 20);
    if (result.ok && result.data !== null) {
      this.stats = result.data.stats;
      this.users = result.data.users.items;
      this.auditLog = result.data.auditLog.items;
      this.loadState = this.users.length === 0 && this.stats === null ? AdminDataState.EMPTY : AdminDataState.SUCCESS;
      this.message = result.message;
      return;
    }
    this.users = [];
    this.auditLog = [];
    this.loadState = result.state;
    this.message = result.message;
  }

  private filteredUsers(): AdminUser[] {
    const q = this.searchText.trim().toLowerCase();
    if (q.length === 0) {
      return this.users;
    }
    return this.users.filter((user: AdminUser) =>
      user.email.toLowerCase().indexOf(q) >= 0 ||
      user.name.toLowerCase().indexOf(q) >= 0 ||
      user.role.toLowerCase().indexOf(q) >= 0 ||
      user.status.toLowerCase().indexOf(q) >= 0
    );
  }

  private firstUserId(): string {
    const list = this.filteredUsers();
    return list.length > 0 ? list[0].id : '';
  }

  private async lockFirstUser(): Promise<void> {
    const userId = this.firstUserId();
    if (userId.length === 0) {
      this.actionMessage = 'No user is available for status update.';
      return;
    }
    const result = await this.adminApi.updateUserStatus(userId, 'lock', 'admin-mobile-review');
    this.actionMessage = result.ok ? result.message : `Status update failed: ${result.message}`;
    if (result.ok) { await this.loadDashboard(); }
  }

  private async resetFirstUserPassword(): Promise<void> {
    const userId = this.firstUserId();
    if (userId.length === 0) {
      this.actionMessage = 'No user is available for password reset.';
      return;
    }
    const result = await this.adminApi.resetUserPassword(userId);
    this.actionMessage = result.ok ? result.message : `Reset failed: ${result.message}`;
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Admin Dashboard')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 8 })
        Text(this.message)
          .fontSize(13)
          .fontColor(this.loadState === AdminDataState.SUCCESS ? '#2E7D32' : '#666666')
          .margin({ bottom: 12 })

        if (this.loadState === AdminDataState.LOADING) {
          LoadingProgress().width(40).height(40).margin({ bottom: 12 })
          Text('Contacting /api/v1/admin/* endpoints…').fontSize(13).fontColor('#666666')
        } else if (this.loadState === AdminDataState.MOCK_ONLY) {
          this.MockBoundaryPanel()
        } else if (this.loadState === AdminDataState.PERMISSION) {
          this.PermissionPanel()
        } else if (this.loadState === AdminDataState.ERROR || this.loadState === AdminDataState.OFFLINE) {
          this.ErrorPanel()
        } else {
          this.StatsGrid()
          this.UserSearchAndActions()
          this.UserCards()
          this.AuditPreview()
          this.BoundarySummary()
        }
      }
      .padding(16)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  StatsGrid(): void {
    Grid() {
      GridItem() { this.StatCard('Users', `${this.stats === null ? 0 : this.stats.user_count}`) }
      GridItem() { this.StatCard('Courses', `${this.stats === null ? 0 : this.stats.course_count}`) }
      GridItem() { this.StatCard('Resources', `${this.stats === null ? 0 : this.stats.resource_count}`) }
      GridItem() { this.StatCard('Weekly Active', `${this.stats === null ? 0 : this.stats.weekly_active}`) }
    }
    .columnsTemplate('1fr 1fr')
    .rowsGap(8)
    .columnsGap(8)
    .margin({ bottom: 16 })
  }

  @Builder
  StatCard(label: string, value: string): void {
    Column() {
      Text(value).fontSize(22).fontWeight(FontWeight.Bold).fontColor('#0D47A1')
      Text(label).fontSize(12).fontColor('#666666')
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#F5F8FF')
    .borderRadius(12)
  }

  @Builder
  UserSearchAndActions(): void {
    TextInput({ text: this.searchText, placeholder: 'Search name, email, role, status' })
      .onChange((value: string) => { this.searchText = value; })
      .width('100%')
      .margin({ bottom: 8 })
    Row() {
      Button('Retry live load')
        .layoutWeight(1)
        .margin({ right: 4 })
        .onClick(() => { this.loadDashboard(); })
      Button('Lock first')
        .layoutWeight(1)
        .margin({ left: 4, right: 4 })
        .onClick(() => { this.lockFirstUser(); })
      Button('Reset first')
        .layoutWeight(1)
        .margin({ left: 4 })
        .onClick(() => { this.resetFirstUserPassword(); })
    }
    .width('100%')
    .margin({ bottom: 8 })
    if (this.actionMessage.length > 0) {
      Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 8 })
    }
  }

  private filteredUserCount(): number {
    return this.filteredUsers().length;
  }

  @Builder
  UserCards(): void {
    Text(`Users (${this.filteredUserCount()})`).fontSize(18).fontWeight(FontWeight.Medium).margin({ bottom: 8 })
    if (this.filteredUserCount() === 0) {
      Text('No users match this query.').fontSize(14).fontColor('#666666').padding(16)
    } else {
      ForEach(this.filteredUsers(), (user: AdminUser) => {
        Column() {
          Row() {
            Text(user.name.length > 0 ? user.name : user.email).fontSize(16).fontWeight(FontWeight.Medium).layoutWeight(1)
            Text(user.role).fontSize(12).fontColor('#6A1B9A')
          }.width('100%')
          Text(user.email).fontSize(13).fontColor('#666666').margin({ top: 2 })
          Text(`Status: ${user.status} · Registered: ${user.registered_at.length > 0 ? user.registered_at : 'unknown'}`)
            .fontSize(12)
            .fontColor('#666666')
            .margin({ top: 2 })
        }
        .width('100%')
        .padding(12)
        .margin({ bottom: 8 })
        .backgroundColor('#F8FAFC')
        .borderRadius(10)
      })
    }
  }

  @Builder
  AuditPreview(): void {
    Text('Audit preview').fontSize(18).fontWeight(FontWeight.Medium).margin({ top: 8, bottom: 8 })
    if (this.auditLog.length === 0) {
      Text('No audit rows returned by backend for current filter.').fontSize(13).fontColor('#666666')
    } else {
      ForEach(this.auditLog, (entry: AuditLogEntry) => {
        Text(`${entry.timestamp} · ${entry.action} · ${entry.detail}`).fontSize(12).fontColor('#444444').margin({ bottom: 4 })
      })
    }
  }

  @Builder
  BoundarySummary(): void {
    Text('Backend boundaries').fontSize(18).fontWeight(FontWeight.Medium).margin({ top: 16, bottom: 8 })
    ForEach(ADMIN_BACKEND_BOUNDARIES, (item) => {
      Text(`${item.key}: ${item.evidence}`).fontSize(12).fontColor(item.evidence === 'unsupported_boundary' ? '#B26A00' : '#2E7D32').margin({ bottom: 3 })
    })
  }

  @Builder
  MockBoundaryPanel(): void {
    Column() {
      Text('Mock-only mode')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor('#B26A00')
      Text('This page does not render fake admin success when mockDataMode=true. Launch with mockDataMode=false and a real admin session for live data.')
        .fontSize(13)
        .fontColor('#666666')
        .margin({ top: 8, bottom: 12 })
      this.BoundarySummary()
    }
    .padding(12)
    .backgroundColor('#FFF8E1')
    .borderRadius(12)
  }

  @Builder
  PermissionPanel(): void {
    Column() {
      Text('Admin permission required').fontSize(18).fontWeight(FontWeight.Medium).fontColor('#C62828')
      Text('The backend rejected this request. Sign in as an admin and retry.').fontSize(13).fontColor('#666666').margin({ top: 8, bottom: 12 })
      Button('Retry').onClick(() => { this.loadDashboard(); })
    }
    .padding(12)
    .backgroundColor('#FFEBEE')
    .borderRadius(12)
  }

  @Builder
  ErrorPanel(): void {
    Column() {
      Text('Unable to load admin dashboard').fontSize(18).fontWeight(FontWeight.Medium).fontColor('#C62828')
      Text(this.message).fontSize(13).fontColor('#666666').margin({ top: 8, bottom: 12 })
      Button('Retry').onClick(() => { this.loadDashboard(); })
    }
    .padding(12)
    .backgroundColor('#FFEBEE')
    .borderRadius(12)
  }
}
