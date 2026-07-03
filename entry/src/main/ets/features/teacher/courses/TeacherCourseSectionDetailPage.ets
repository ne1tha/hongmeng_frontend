// TeacherCourseSectionDetailPage.ets — W2: Section detail with student enrollment.
// Maps to: route-teacher-courses-id-sections-sectionId (web: 845 LOC). Native ArkUI.
// Evidence: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherCourseSectionDetailModel } from './TeacherCoursesModel';
import { DataState, SectionStudentDTO } from '../TeacherTypes';
import { TeacherLiveEndpoints, teacherBackendActionMessage } from '../TeacherLiveContract';

@Entry @Component
struct TeacherCourseSectionDetailPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherCourseSectionDetailModel = new TeacherCourseSectionDetailModel(this.apiClient);
  @State courseId: string = ''; @State sectionId: string = '';
  @State actionMessage: string = '';
  @State viewVersion: number = 0;

  private refreshView(): void { this.viewVersion += 1; }

  aboutToAppear(): void { this.loadData(); }

  async loadData(): Promise<void> {
    await this.model.loadSection(this.courseId, this.sectionId);
    this.refreshView();
  }

  build() {
    Column() {
      if (this.viewVersion < 0) { Text('') }
      Text(`Section: ${this.model.getSectionState().data?.name || 'Loading...'}`).fontSize(20).fontWeight(FontWeight.Bold).padding(16)
      Button('Attendance').onClick(() => { this.actionMessage = teacherBackendActionMessage('POST', TeacherLiveEndpoints.SECTION_ATTENDANCE_SESSIONS(this.sectionId)); }).margin(8)
      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding(8) }
      if (this.model.getStudentsState().state === DataState.EMPTY) { Text('No students').fontSize(14).fontColor('#999') }
      else if (this.model.getStudentsState().data) {
        List() {
          ForEach(this.model.getStudentsState().data || [], (s: SectionStudentDTO) => {
            ListItem() {
              Row() {
                Text(s.student_name).fontSize(14).layoutWeight(1)
                Text(s.student_email).fontSize(12).fontColor('#666')
              }.width('100%').padding(12)
            }
          })
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%')
  }
}
