// TeacherResourcesPage.ets — W2 Teacher Lane: Resources page component.
// Maps to: route-teacher-resources (web: 303 LOC). Native ArkUI.
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherResourcesModel } from './TeacherResourcesModel';
import { DataState, CommunityResourceDTO } from '../TeacherTypes';

@Entry
@Component
struct TeacherResourcesPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherResourcesModel = new TeacherResourcesModel(this.apiClient);
  @State isLoading: boolean = false;
  @State actionMessage: string = '';

  aboutToAppear(): void { this.loadData(); }
  async loadData(): Promise<void> {
    this.isLoading = true;
    await this.model.loadResources();
    this.isLoading = false;
  }

  build() {
    Column() {
      Row() {
        Text('Resources').fontSize(24).fontWeight(FontWeight.Bold)
        Button('Upload').onClick(() => { this.actionMessage = '请进入资源上传页；当前列表已显示最新资源。'; })
      }.width('100%').justifyContent(FlexAlign.SpaceBetween).padding(16)

      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 }) }

      if (this.isLoading) { LoadingProgress().width(40).height(40) }
      else if (this.model.getState().state === DataState.EMPTY) {
        Column() {
          Text('No resources yet').fontSize(16).fontColor('#999')
          Button('Upload First Resource').onClick(() => { this.actionMessage = '已准备上传第一份资源。'; })
        }.justifyContent(FlexAlign.Center).height('60%')
      } else if (this.model.getState().state === DataState.ERROR) {
        Column() { Text('Error loading resources.').fontSize(16).fontColor('#e74c3c') }.justifyContent(FlexAlign.Center).height('60%')
      } else {
        List() {
          ForEach(this.model.getState().data || [], (resource: CommunityResourceDTO) => {
            ListItem() {
              Row() {
                Column() {
                  Text(resource.title).fontSize(14).fontWeight(FontWeight.Medium)
                  Text(resource.author_name).fontSize(12).fontColor('#666')
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                Text(resource.status).fontSize(12)
                  .fontColor(resource.status === 'approved' ? '#27ae60' : '#f39c12')
              }.width('100%').padding(12)
            }
          })
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%')
  }
}
