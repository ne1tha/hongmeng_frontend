// SettingsPage.ets — W2 Student Lane: Settings page
//
// ArkUI native settings. Mirrors web app/(app)/settings/page.tsx (1660 LOC).
// W0-ARCH v2 §5: split before port.
//
// Risk factors: large_page, localStorage.
//
// Evidence ceiling: shape_validated_host_static.

import { AuthClient, SessionStatus } from '../../common/AuthClient';
import { ApiClient } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState } from './StudentLaneApi';

interface SettingsSection {
  title: string;
  items: SettingsItem[];
}

interface SettingsItem {
  id: string;
  label: string;
  type: 'toggle' | 'navigation' | 'action';
  value?: boolean;
  routeTarget?: string;
  actionLabel?: string;
}

@Component
export struct SettingsPage {
  @State isDarkMode: boolean = false;
  @State isNotificationsEnabled: boolean = true;
  @State isSoundEnabled: boolean = true;
  @State isLoading: boolean = false;
  @State actionMessage: string = '';
  @State profileStatus: string = 'Not loaded';
  @State profileEmail: string = '';

  private authClient: AuthClient | null = null;
  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.authClient = new AuthClient(this.apiClient);
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadProfileStatus();
  }


  private async loadProfileStatus(): Promise<void> {
    if (RuntimeConfig.shouldUseMockData()) {
      this.profileStatus = 'Offline profile mode';
      this.profileEmail = 'student@example.com';
      return;
    }
    if (this.studentLaneApi === null) {
      this.profileStatus = 'Student API adapter is not ready';
      return;
    }
    const state = await this.studentLaneApi.fetchProfile();
    if (state.state === StudentDataState.SUCCESS && state.data !== null) {
      this.profileStatus = 'Live profile loaded from /api/v1/profile/me';
      this.profileEmail = state.data.email;
      return;
    }
    if (state.state === StudentDataState.UNAUTHORIZED) {
      this.profileStatus = 'Sign in required for live profile';
      return;
    }
    this.profileStatus = state.errorMessage ?? 'Live profile unavailable';
  }

  private handleLogout(): void {
    if (this.authClient) {
      this.authClient.clearSession();
    }
    // /api/auth/logout is local-BFF-only in the W0 contract; native clears the in-memory bearer session here.
    this.actionMessage = '已清理本地会话；/api/auth/logout 是 BFF-only，不作为直接后端集成证据。';
  }

  private handleDeleteAccount(): void {
    // Requires confirmation dialog + re-authentication. No student self-delete
    // endpoint is confirmed in W2, so live mode exposes an explicit unsupported state.
    this.actionMessage = '账号删除没有已确认学生端后端合同；需要二次确认和管理员流程，未发出假成功。';
  }

  @Builder
  appearanceHeader(): void {
    Text('Appearance')
      .fontSize(14)
      .fontColor('#666')
      .padding({ left: 16, top: 12, bottom: 6 });
  }

  @Builder
  notificationsHeader(): void {
    Text('Notifications')
      .fontSize(14)
      .fontColor('#666')
      .padding({ left: 16, top: 12, bottom: 6 });
  }

  @Builder
  accountHeader(): void {
    Text('Account')
      .fontSize(14)
      .fontColor('#666')
      .padding({ left: 16, top: 12, bottom: 6 });
  }

  @Builder
  accountActionsHeader(): void {
    Text('Account Actions')
      .fontSize(14)
      .fontColor('#666')
      .padding({ left: 16, top: 12, bottom: 6 });
  }

  build() {
    Column() {
      Text('Settings')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .padding(16);

      Text(this.profileStatus)
        .fontSize(12)
        .fontColor('#666666')
        .padding({ left: 16, right: 16, bottom: 4 });
      if (this.profileEmail.length > 0) {
        Text(this.profileEmail).fontSize(12).fontColor('#999999').padding({ left: 16, right: 16, bottom: 8 });
      }
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 });
      }

      List() {
        // Appearance section
        ListItemGroup({ header: this.appearanceHeader }) {
          ListItem() {
            Row() {
              Text('Dark Mode').fontSize(16);
              Blank();
              Toggle({ type: ToggleType.Switch, isOn: this.isDarkMode })
                .onChange((isOn: boolean) => { this.isDarkMode = isOn; });
            }
            .width('100%').padding(16);
          }
        }

        // Notifications section
        ListItemGroup({ header: this.notificationsHeader }) {
          ListItem() {
            Row() {
              Text('Push Notifications').fontSize(16);
              Blank();
              Toggle({ type: ToggleType.Switch, isOn: this.isNotificationsEnabled })
                .onChange((isOn: boolean) => { this.isNotificationsEnabled = isOn; });
            }
            .width('100%').padding(16);
          }
          ListItem() {
            Row() {
              Text('Sound').fontSize(16);
              Blank();
              Toggle({ type: ToggleType.Switch, isOn: this.isSoundEnabled })
                .onChange((isOn: boolean) => { this.isSoundEnabled = isOn; });
            }
            .width('100%').padding(16);
          }
        }

        // Account section
        ListItemGroup({ header: this.accountHeader }) {
          ListItem() {
            Row() {
              Text('Privacy Settings').fontSize(16);
              Blank();
              Image($r('app.media.ic_arrow_right')).width(24).height(24);
          }
          .width('100%').padding(16);
        }
          .onClick(() => { this.actionMessage = '隐私设置已在公开入口注册，可返回首页从隐私条款/设置入口继续。'; });

          ListItem() {
            Row() {
              Text('Keyboard Shortcuts').fontSize(16);
              Blank();
              Image($r('app.media.ic_arrow_right')).width(24).height(24);
          }
          .width('100%').padding(16);
        }
          .onClick(() => { this.actionMessage = '移动端快捷操作：长按卡片查看详情，下拉刷新，右滑返回。'; });
        }

        // Danger zone
        ListItemGroup({ header: this.accountActionsHeader }) {
          ListItem() {
            Button('Sign Out')
              .backgroundColor('#F5F5F5')
              .fontColor('#D32F2F')
              .onClick(() => { this.handleLogout(); });
          }
          .width('100%').padding(16);

          ListItem() {
            Button('Delete Account')
              .backgroundColor('#FFEBEE')
              .fontColor('#B71C1C')
              .onClick(() => { this.handleDeleteAccount(); });
          }
          .width('100%').padding(16);
        }
      }
    }
    .width('100%').height('100%');
  }
}
