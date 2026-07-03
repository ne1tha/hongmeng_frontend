// TeacherCourseMaterialsPage.ets — W2: Course materials page (1088 LOC; split before port).
// Maps to: route-teacher-courses-id-materials. Native ArkUI with file upload, KG status.
// Risk: file_upload, large_page, teacher_role_guard. Evidence: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherCourseMaterialsModel } from './TeacherCoursesModel';
import { DataState, MaterialDTO } from '../TeacherTypes';
import { FileUploadFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherUnsupportedBoundaries } from '../TeacherLiveContract';

@Entry @Component
struct TeacherCourseMaterialsPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherCourseMaterialsModel = new TeacherCourseMaterialsModel(this.apiClient);
  @State courseId: string = '';
  @State actionMessage: string = '';
  @State viewVersion: number = 0;

  private refreshView(): void { this.viewVersion += 1; }

  aboutToAppear(): void { this.loadData(); }

  async loadData(): Promise<void> {
    await this.model.loadMaterials(this.courseId);
    this.refreshView();
  }

  build() {
    Column() {
      if (this.viewVersion < 0) { Text('') }
      Row() { Text('Course Materials').fontSize(20).fontWeight(FontWeight.Bold); Button('Upload').onClick(() => { this.actionMessage = '资源上传使用 POST /api/v1/resources；KG ingestion: ' + TeacherUnsupportedBoundaries.COURSE_MATERIALS_KG_INGEST; }) }
        .width('100%').justifyContent(FlexAlign.SpaceBetween).padding(16)
      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 }) }
      FileUploadFallback();
      if (this.model.getState().state === DataState.EMPTY) { Text('No materials').fontSize(14).fontColor('#999').padding(16) }
      else if (this.model.getState().state === DataState.ERROR) { Text('Error loading materials.').fontSize(14).fontColor('#e74c3c').padding(16) }
      else if (this.model.getState().data) {
        List() {
          ForEach(this.model.getState().data || [], (m: MaterialDTO) => {
            ListItem() {
              Row() {
                Text(m.name).fontSize(14).layoutWeight(1)
                Text(`KG: ${m.kg_status || 'pending'}`).fontSize(11).fontColor('#888')
              }.width('100%').padding(12)
            }
          })
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%')
  }
}
