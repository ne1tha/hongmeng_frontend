// TeacherCourseAttendancePage.ets — W2: Attendance page (1135 LOC; split before port).
// Maps to: route-teacher-courses-id-sections-sectionId-attendance. Native ArkUI.
// Evidence: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherCourseAttendanceModel } from './TeacherCoursesModel';
import { DataState } from '../TeacherTypes';
import { TeacherUnsupportedBoundaries } from '../TeacherLiveContract';

@Entry @Component
struct TeacherCourseAttendancePage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherCourseAttendanceModel = new TeacherCourseAttendanceModel(this.apiClient);
  @State courseId: string = ''; @State sectionId: string = '';
  @State actionMessage: string = '';
  @State viewVersion: number = 0;

  private refreshView(): void { this.viewVersion += 1; }

  aboutToAppear(): void { this.loadData(); }

  async loadData(): Promise<void> {
    await this.model.loadAttendance(this.courseId, this.sectionId);
    this.refreshView();
  }

  build() {
    Column() {
      if (this.viewVersion < 0) { Text('') }
      Text('Attendance').fontSize(20).fontWeight(FontWeight.Bold).padding(16)
      Row() {
        Button('Mark All Present').onClick(() => { this.actionMessage = TeacherUnsupportedBoundaries.ATTENDANCE_RECORD_LIST; });
        Button('Mark All Absent').onClick(() => { this.actionMessage = TeacherUnsupportedBoundaries.ATTENDANCE_RECORD_LIST; })
      }.padding(8)
      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding(8) }
      if (this.model.getState().state === DataState.SUCCESS) {
        List() {
          ForEach(Object.entries(this.model.getState().data || {}), (entry: string[]) => {
            ListItem() { Text(`${entry[0]}: ${entry[1]}`).fontSize(14).padding(12) }
          })
        }.width('100%').layoutWeight(1)
      } else if (this.model.getState().state === DataState.ERROR) { Text(this.model.getState().errorMessage || TeacherUnsupportedBoundaries.ATTENDANCE_RECORD_LIST).fontSize(14).fontColor('#e74c3c').padding(16) }
      else { Text('Loading attendance...').fontSize(14).fontColor('#999').padding(16) }
    }.width('100%').height('100%')
  }
}
