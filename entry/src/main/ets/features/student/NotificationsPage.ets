// NotificationsPage.ets — W2 Student Lane: Notifications page
//
// ArkUI native notifications. Mirrors web app/(app)/notifications/page.tsx (1177 LOC).
// W0-ARCH v2 §5: split before port; WebSocket poll events → SSE poll client.
//
// Risk factors: large_page, websocket, localStorage.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState } from './StudentLaneApi';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', EMPTY = 'EMPTY', ERROR = 'ERROR', UNSUPPORTED = 'UNSUPPORTED' }

interface NotificationItem {
  id: string;
  title: string;
  body: string;
  type: string;
  read: boolean;
  createdAt: string;
  actionUrl: string | null;
}

const MOCK_NOTIFICATIONS: NotificationItem[] = [
  {
    id: 'notice-task-due',
    title: '实验三即将截止',
    body: 'Dijkstra 可视化实验将在今天 18:00 截止。',
    type: 'task',
    read: false,
    createdAt: '10 分钟前',
    actionUrl: 'pages/TasksPage',
  },
  {
    id: 'notice-qa-reply',
    title: '你的问答有新回复',
    body: '周老师补充了松弛操作的示例说明。',
    type: 'discussion',
    read: false,
    createdAt: '1 小时前',
    actionUrl: 'pages/QaPage',
  },
  {
    id: 'notice-course-material',
    title: '课程资料已更新',
    body: '图算法复习讲义已加入课程资源。',
    type: 'resource',
    read: true,
    createdAt: '昨天',
    actionUrl: 'pages/ResourcesPage',
  },
];

@Component
export struct NotificationsPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State notifications: NotificationItem[] = [];
  @State errorMessage: string = '';
  @State filterUnread: boolean = false;
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadNotifications();
  }

  private loadNotifications(): void {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.notifications = MOCK_NOTIFICATIONS;
      this.errorMessage = '';
      if (this.notifications.length > 0) {
        this.loadState = LoadState.LOADED;
      } else {
        this.loadState = LoadState.EMPTY;
      }
      return;
    }
    // Student notification backend is not confirmed in W2 contract. The web
    // page mixes localStorage/read state and announcement/notification APIs;
    // live mode must not present mock notifications as backend integration.
    this.notifications = [];
    this.errorMessage = this.studentLaneApi === null ? 'Notification service unsupported in live mode.' : this.studentLaneApi.boundaryMessage('notifications');
    this.loadState = LoadState.UNSUPPORTED;
  }

  private visibleNotifications(): NotificationItem[] {
    if (!this.filterUnread) {
      return this.notifications;
    }
    return this.notifications.filter((item: NotificationItem) => !item.read);
  }

  private markRead(itemId: string): void {
    const updated: NotificationItem[] = [];
    for (const item of this.notifications) {
      if (item.id === itemId) {
        updated.push({
          id: item.id,
          title: item.title,
          body: item.body,
          type: item.type,
          read: true,
          createdAt: item.createdAt,
          actionUrl: item.actionUrl,
        });
      } else {
        updated.push(item);
      }
    }
    this.notifications = updated;
    this.actionMessage = '通知已标记为已读。';
  }

  build() {
    Column() {
      Row() {
        Text('Notifications')
          .fontSize(24)
          .fontWeight(FontWeight.Bold);
        Blank();
        Toggle({ type: ToggleType.Switch, isOn: this.filterUnread })
          .onChange((isOn: boolean) => { this.filterUnread = isOn; });
        Text('Unread').fontSize(12).fontColor('#999999').margin({ left: 4 });
      }
      .width('100%')
      .padding(16);

      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.UNSUPPORTED) {
        Text(this.errorMessage).fontColor('#F57C00').margin(16);
        Text('Live mode does not show local mock notifications as backend data.')
          .fontSize(12).fontColor('#666666').padding({ left: 16, right: 16 });
        Button('Retry service').onClick(() => { this.loadNotifications(); });
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadNotifications(); });
      } else if (this.loadState === LoadState.EMPTY || this.notifications.length === 0) {
        Text('No notifications yet.')
          .fontSize(16).fontColor('#999999').padding(32);
      } else {
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 });
        }
        List() {
          ForEach(this.visibleNotifications(), (item: NotificationItem) => {
            ListItem() {
              Row() {
                Column() {
                  Text(item.title)
                    .fontSize(15)
                    .fontWeight(item.read ? FontWeight.Normal : FontWeight.Bold);
                  Text(item.body)
                    .fontSize(13)
                    .fontColor('#666666')
                    .maxLines(2);
                  Text(item.createdAt)
                    .fontSize(11)
                    .fontColor('#999999')
                    .margin({ top: 4 });
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1);

                if (!item.read) {
                  Text('●')
                    .fontSize(16)
                    .fontColor('#1976D2');
                }
              }
              .width('100%')
              .padding(16)
              .border({ width: { bottom: 0.5 }, color: '#E0E0E0' });
            }
            .onClick(() => { this.markRead(item.id); });
          });
        }
      }
    }
    .width('100%').height('100%');
  }
}
