// TeacherCourseSectionsPage.ets — W2: Course sections list page.
// Maps to: route-teacher-courses-id-sections (web: 606 LOC). Native ArkUI.
// Evidence: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherCourseSectionsModel } from './TeacherCoursesModel';
import { DataState, SectionDTO } from '../TeacherTypes';
import { TeacherLiveEndpoints, teacherBackendActionMessage, teacherMissingIdMessage } from '../TeacherLiveContract';

@Entry @Component
struct TeacherCourseSectionsPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherCourseSectionsModel = new TeacherCourseSectionsModel(this.apiClient);
  @State courseId: string = '';
  @State actionMessage: string = '';
  @State viewVersion: number = 0;

  private refreshView(): void { this.viewVersion += 1; }

  aboutToAppear(): void { this.loadData(); }

  async loadData(): Promise<void> {
    await this.model.loadSections(this.courseId);
    this.refreshView();
  }

  build() {
    Column() {
      if (this.viewVersion < 0) { Text('') }
      Row() { Text('Sections').fontSize(20).fontWeight(FontWeight.Bold); Button('+ Add').onClick(() => { this.actionMessage = this.courseId.length > 0 ? teacherBackendActionMessage('POST', TeacherLiveEndpoints.COURSE_SECTIONS(this.courseId)) : teacherMissingIdMessage('创建章节'); }) }
        .width('100%').justifyContent(FlexAlign.SpaceBetween).padding(16)
      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 }) }
      if (this.model.getState().state === DataState.EMPTY) { Text('No sections').fontSize(14).fontColor('#999').padding(16) }
      else if (this.model.getState().data) {
        List() {
          ForEach(this.model.getState().data || [], (s: SectionDTO) => {
            ListItem() {
              Row() {
                Text(s.name).fontSize(14).layoutWeight(1)
                Text(`${s.student_count || 0} students`).fontSize(12).fontColor('#666')
              }.width('100%').padding(12).onClick(() => { this.actionMessage = `已选择章节：${s.name}`; })
            }
          })
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%')
  }
}
