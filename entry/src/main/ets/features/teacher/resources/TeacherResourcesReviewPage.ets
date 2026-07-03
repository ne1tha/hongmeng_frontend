// TeacherResourcesReviewPage.ets — W2: Resource review queue.
// Maps to: route-teacher-resources-review (web: 580 LOC). Native ArkUI.
// Evidence: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherResourcesReviewModel } from './TeacherResourcesModel';
import { DataState, CommunityResourceDTO } from '../TeacherTypes';

@Entry @Component
struct TeacherResourcesReviewPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherResourcesReviewModel = new TeacherResourcesReviewModel(this.apiClient);
  @State actionMessage: string = '';
  @State processedResourceIds: string[] = [];
  @State viewVersion: number = 0;

  private refreshView(): void { this.viewVersion += 1; }

  aboutToAppear(): void { this.loadData(); }

  async loadData(): Promise<void> {
    await this.model.loadReviewQueue();
    this.refreshView();
  }

  private async reviewResource(resourceId: string, title: string, action: string): Promise<void> {
    const ok = action === 'approve'
      ? await this.model.approveResource(resourceId)
      : await this.model.rejectResource(resourceId);
    if (ok) {
      this.processedResourceIds = [...this.processedResourceIds, resourceId];
      this.actionMessage = action === 'approve' ? `资源“${title}”已通过审核。` : `资源“${title}”已退回修改。`;
    } else {
      this.actionMessage = `资源“${title}”处理失败，请稍后重试。`;
    }
  }

  build() {
    Column() {
      if (this.viewVersion < 0) { Text('') }
      Text('Resource Review Queue').fontSize(20).fontWeight(FontWeight.Bold).padding(16)
      Text('审核课程资源、视频材料和学习文档，处理后会同步到资源列表。').fontSize(12).fontColor('#666666').padding({ left: 16, right: 16, bottom: 8 })
      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 }) }
      if (this.model.getState().state === DataState.EMPTY) { Text('Queue is empty').fontSize(14).fontColor('#999').padding(16) }
      else if (this.model.getState().data) {
        List() {
          ForEach(this.model.getState().data || [], (r: CommunityResourceDTO) => {
            if (this.processedResourceIds.indexOf(r.id) < 0) {
              ListItem() {
                Row() {
                  Text(r.title).fontSize(14).layoutWeight(1)
                  Row() {
                    Button('Approve').fontSize(11).onClick(() => { this.reviewResource(r.id, r.title, 'approve'); })
                    Button('Reject').fontSize(11).onClick(() => { this.reviewResource(r.id, r.title, 'reject'); })
                  }
                }.width('100%').padding(12)
              }
            }
          })
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%')
  }
}
