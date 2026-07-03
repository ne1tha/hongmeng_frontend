// TeacherCourseDetailPage.ets — W2 Teacher Lane: Course detail page.
// Maps to: route-teacher-courses-id (web: 318 LOC). Native ArkUI.
// Evidence ceiling: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherCourseDetailModel } from './TeacherCoursesModel';
import { DataState } from '../TeacherTypes';
import { TeacherLiveEndpoints, teacherBackendActionMessage } from '../TeacherLiveContract';

@Entry @Component
struct TeacherCourseDetailPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherCourseDetailModel = new TeacherCourseDetailModel(this.apiClient);
  @State isLoading: boolean = false;
  @State courseId: string = '';
  @State actionMessage: string = '';
  aboutToAppear(): void { this.loadData(); }
  async loadData(): Promise<void> { this.isLoading = true; await this.model.loadCourse(this.courseId); this.isLoading = false; }
  build() {
    Column() {
      if (this.isLoading) { LoadingProgress().width(40).height(40) }
      else if (this.model.getState().state === DataState.ERROR) { Text('Error').fontSize(16) }
      else if (this.model.getState().data) {
        Column() {
          Text(this.model.getState().data!.name).fontSize(20).fontWeight(FontWeight.Bold).padding(16)
          if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 }) }
          Row() {
            Button('Materials').onClick(() => { this.actionMessage = teacherBackendActionMessage('GET', TeacherLiveEndpoints.RESOURCES(this.courseId)); })
            Button('Sections').onClick(() => { this.actionMessage = teacherBackendActionMessage('GET', TeacherLiveEndpoints.COURSE_SECTIONS(this.courseId)); })
            Button('Students').onClick(() => { this.actionMessage = teacherBackendActionMessage('GET', TeacherLiveEndpoints.COURSE_STUDENTS(this.courseId)); })
          }.padding(8)
          Text(`Students: ${this.model.getState().data!.student_count || 0}`).fontSize(14).fontColor('#666')
          Text(`Tasks: ${this.model.getState().data!.task_count || 0}`).fontSize(14).fontColor('#666')
        }.width('100%')
      }
    }.width('100%').height('100%')
  }
}
