// AdminModerationPage.ets — W2 shared-backend moderation affordance surface.
// This page does not fabricate moderation success; it labels shared/unsupported boundaries.

import { ApiClient } from '../common/ApiClient';
import { RuntimeConfig } from '../common/RuntimeConfig';
import { AdminApiService, ModerationQueueItem, AdminDataState, AdminUnsupportedBoundary, ADMIN_BACKEND_BOUNDARIES } from '../features/admin/AdminApiService';

@Entry
@Component
struct AdminModerationPage {
  private apiClient: ApiClient = new ApiClient();
  private adminApi: AdminApiService = new AdminApiService(this.apiClient);

  @State loadState: AdminDataState = AdminDataState.LOADING;
  @State queue: ModerationQueueItem[] = [];
  @State note: string = '';
  @State message: string = 'Loading moderation queue…';

  aboutToAppear(): void {
    this.loadQueue();
  }

  private async loadQueue(): Promise<void> {
    if (RuntimeConfig.shouldUseMockData()) {
      this.loadState = AdminDataState.MOCK_ONLY;
      this.message = 'Moderation queue requires a live backend session; offline queue success is disabled.';
      return;
    }
    this.loadState = AdminDataState.LOADING;
    const result = await this.adminApi.fetchModerationQueue();
    if (result.ok && result.data !== null) {
      this.queue = result.data.items;
      this.loadState = this.queue.length === 0 ? AdminDataState.EMPTY : AdminDataState.SUCCESS;
      this.message = result.message;
      return;
    }
    this.queue = [];
    this.loadState = result.state;
    this.message = `${result.message} Shared moderation endpoints are visible in coverage limits.`;
  }

  private moderationBoundaryRows(): AdminUnsupportedBoundary[] {
    return ADMIN_BACKEND_BOUNDARIES.filter((item) => item.key.indexOf('moderation') >= 0 || item.evidence === 'unsupported_boundary');
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Moderation Queue').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 8 })
        Text(this.message).fontSize(13).fontColor(this.loadState === AdminDataState.ERROR ? '#C62828' : '#666666').margin({ bottom: 12 })
        TextInput({ text: this.note, placeholder: 'Moderator note (sent only with explicit backend actions)' })
          .onChange((v: string) => { this.note = v; })
          .width('100%')
          .margin({ bottom: 8 })
        Button('Retry shared moderation endpoint')
          .width('100%')
          .margin({ bottom: 12 })
          .onClick(() => { this.loadQueue(); })

        if (this.loadState === AdminDataState.LOADING) {
          LoadingProgress().width(40).height(40)
        } else if (this.loadState === AdminDataState.MOCK_ONLY) {
          Text('Offline boundary: no device-only moderation queue is shown as backend data.').fontSize(14).fontColor('#B26A00').padding(12).backgroundColor('#FFF8E1').borderRadius(10)
        } else if (this.loadState === AdminDataState.EMPTY) {
          Text('No moderation reports returned by shared backend.').fontSize(14).fontColor('#666666').padding(16).backgroundColor('#F8FAFC').borderRadius(10)
        } else if (this.loadState === AdminDataState.ERROR || this.loadState === AdminDataState.OFFLINE || this.loadState === AdminDataState.PERMISSION) {
          this.BoundaryPanel()
        } else {
          ForEach(this.queue, (item: ModerationQueueItem) => {
            Column() {
              Text(item.title.length > 0 ? item.title : item.id).fontSize(16).fontWeight(FontWeight.Medium)
              Text(`${item.type} · ${item.status} · ${item.created_at}`).fontSize(13).fontColor('#666666').margin({ top: 4 })
              if (item.reason !== undefined && item.reason.length > 0) {
                Text(item.reason).fontSize(12).fontColor('#444444').margin({ top: 4 })
              }
            }
            .width('100%')
            .padding(12)
            .margin({ bottom: 8 })
            .backgroundColor('#F8FAFC')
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

  @Builder
  BoundaryPanel(): void {
    Column() {
      Text('Moderation boundary')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor('#B26A00')
      Text('The Harmony admin lane exposes the shared moderation endpoints, but does not convert a failed or unsupported queue into device-only success.')
        .fontSize(13)
        .fontColor('#666666')
        .margin({ top: 8, bottom: 8 })
      ForEach(this.moderationBoundaryRows(), (item) => {
        Text(`${item.key}: ${item.backendPath}`).fontSize(12).fontColor('#666666').margin({ bottom: 4 })
      })
    }
    .padding(12)
    .backgroundColor('#FFF8E1')
    .borderRadius(12)
  }
}
