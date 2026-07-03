// AdminStudentsPage.ets — W2 contract-backed admin user management.
// Live endpoints: /api/v1/admin/users, detail/status/role/reset-password.

import { ApiClient } from '../common/ApiClient';
import { RuntimeConfig } from '../common/RuntimeConfig';
import { AdminApiService, AdminUser, AdminRole, AdminDataState } from '../features/admin/AdminApiService';

@Entry
@Component
struct AdminStudentsPage {
  private apiClient: ApiClient = new ApiClient();
  private adminApi: AdminApiService = new AdminApiService(this.apiClient);

  @State loadState: AdminDataState = AdminDataState.LOADING;
  @State query: string = '';
  @State users: AdminUser[] = [];
  @State selectedUserId: string = '';
  @State nextRole: AdminRole = 'student';
  @State statusReason: string = 'admin-mobile-review';
  @State message: string = 'Loading admin users…';

  aboutToAppear(): void {
    this.loadUsers();
  }

  private async loadUsers(): Promise<void> {
    if (RuntimeConfig.shouldUseMockData()) {
      this.loadState = AdminDataState.MOCK_ONLY;
      this.message = 'User management requires mockDataMode=false; local fake user actions are disabled.';
      return;
    }
    this.loadState = AdminDataState.LOADING;
    const result = await this.adminApi.fetchUsers(1, 50, this.query.trim());
    if (result.ok && result.data !== null) {
      this.users = result.data.items;
      this.selectedUserId = this.users.length > 0 ? this.users[0].id : '';
      this.loadState = this.users.length === 0 ? AdminDataState.EMPTY : AdminDataState.SUCCESS;
      this.message = result.message;
      return;
    }
    this.users = [];
    this.loadState = result.state;
    this.message = result.message;
  }

  private async updateRole(): Promise<void> {
    if (this.selectedUserId.length === 0) { this.message = 'Select a user first.'; return; }
    const result = await this.adminApi.updateUserRole(this.selectedUserId, this.nextRole);
    this.message = result.message;
    if (result.ok) { await this.loadUsers(); } else { this.loadState = result.state; }
  }

  private async toggleStatus(action: 'lock' | 'unlock'): Promise<void> {
    if (this.selectedUserId.length === 0) { this.message = 'Select a user first.'; return; }
    const result = await this.adminApi.updateUserStatus(this.selectedUserId, action, this.statusReason);
    this.message = result.message;
    if (result.ok) { await this.loadUsers(); } else { this.loadState = result.state; }
  }

  private async resetPassword(): Promise<void> {
    if (this.selectedUserId.length === 0) { this.message = 'Select a user first.'; return; }
    const result = await this.adminApi.resetUserPassword(this.selectedUserId);
    this.message = result.message;
    if (!result.ok) { this.loadState = result.state; }
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Student & User Management').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 8 })
        Text(this.message).fontSize(13).fontColor(this.loadState === AdminDataState.ERROR ? '#C62828' : '#666666').margin({ bottom: 12 })
        TextInput({ text: this.query, placeholder: 'Search by name, email, role, or status' })
          .onChange((v: string) => { this.query = v; })
          .width('100%')
          .margin({ bottom: 8 })
        Row() {
          Button('Search / Retry')
            .layoutWeight(1)
            .margin({ right: 4 })
            .onClick(() => { this.loadUsers(); })
          Button('Lock')
            .layoutWeight(1)
            .margin({ left: 4, right: 4 })
            .onClick(() => { this.toggleStatus('lock'); })
          Button('Unlock')
            .layoutWeight(1)
            .margin({ left: 4 })
            .onClick(() => { this.toggleStatus('unlock'); })
        }.width('100%').margin({ bottom: 8 })
        Row() {
          Button('Role: student').layoutWeight(1).margin({ right: 4 }).onClick(() => { this.nextRole = 'student'; this.updateRole(); })
          Button('Role: teacher').layoutWeight(1).margin({ left: 4, right: 4 }).onClick(() => { this.nextRole = 'teacher'; this.updateRole(); })
          Button('Reset password').layoutWeight(1).margin({ left: 4 }).onClick(() => { this.resetPassword(); })
        }.width('100%').margin({ bottom: 12 })

        if (this.loadState === AdminDataState.LOADING) {
          LoadingProgress().width(40).height(40)
        } else if (this.loadState === AdminDataState.MOCK_ONLY) {
          Text('Mock-only boundary: user list/actions are not fabricated.').fontSize(14).fontColor('#B26A00').padding(12).backgroundColor('#FFF8E1').borderRadius(10)
        } else if (this.loadState === AdminDataState.EMPTY) {
          Text('No users returned by backend for this filter.').fontSize(14).fontColor('#666666').padding(16).backgroundColor('#F8FAFC').borderRadius(10)
        } else if (this.loadState === AdminDataState.ERROR || this.loadState === AdminDataState.OFFLINE || this.loadState === AdminDataState.PERMISSION) {
          Button('Retry live users').onClick(() => { this.loadUsers(); })
        } else {
          ForEach(this.users, (user: AdminUser) => {
            Column() {
              Row() {
                Toggle({ type: ToggleType.Checkbox, isOn: this.selectedUserId === user.id })
                  .onChange((checked: boolean) => { if (checked) { this.selectedUserId = user.id; } })
                Text(user.name.length > 0 ? user.name : user.email).fontSize(16).fontWeight(FontWeight.Medium).margin({ left: 8 }).layoutWeight(1)
                Text(user.role).fontSize(12).fontColor('#6A1B9A')
              }.width('100%')
              Text(user.email).fontSize(13).fontColor('#666666').margin({ top: 4 })
              Text(`Status: ${user.status} · Last active: ${user.last_active_at === null ? 'unknown' : user.last_active_at}`)
                .fontSize(12)
                .fontColor('#666666')
                .margin({ top: 4 })
            }
            .width('100%')
            .padding(12)
            .margin({ bottom: 8 })
            .backgroundColor(this.selectedUserId === user.id ? '#E3F2FD' : '#F8FAFC')
            .borderRadius(10)
          })
        }
      }
      .padding(16)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }
}
