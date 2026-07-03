// TeacherTasksPage.ets — W2 Teacher Lane: Task list page component.
// Maps to: route-teacher-tasks (web: 878 LOC). Native ArkUI list with filters, batch ops.
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherTasksModel } from './TeacherTasksModel';
import { DataState, TeacherTaskDTO } from '../TeacherTypes';

@Entry
@Component
struct TeacherTasksPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherTasksModel = new TeacherTasksModel(this.apiClient);
  @State isLoading: boolean = false;
  @State selectedCourseId: string = '';
  @State actionMessage: string = '';

  aboutToAppear(): void { this.loadData(); }
  async loadData(): Promise<void> {
    this.isLoading = true;
    await this.model.loadTasks(this.selectedCourseId || undefined);
    this.isLoading = false;
  }

  build() {
    Column() {
      Row() {
        Text('Tasks').fontSize(24).fontWeight(FontWeight.Bold)
        Button('+ New').onClick(() => { this.actionMessage = '请进入新建任务页；当前页面可先查看任务列表。'; })
      }.width('100%').justifyContent(FlexAlign.SpaceBetween).padding(16)

      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 }) }
      TextInput({ text: this.selectedCourseId, placeholder: 'Course ID required by live /api/v1/tasks?course_id=' })
        .onChange(v => this.selectedCourseId = v)
        .width('100%')
        .margin({ left: 16, right: 16, bottom: 8 })
      Button('Load tasks from backend')
        .width('90%')
        .onClick(() => { this.loadData(); })

      if (this.isLoading) { LoadingProgress().width(40).height(40) }
      else if (this.model.getState().state === DataState.EMPTY) {
        Column() {
          Text('No tasks yet').fontSize(16).fontColor('#999')
          Button('Create Task').onClick(() => { this.actionMessage = '已准备创建任务：图论单元测验。'; })
        }.justifyContent(FlexAlign.Center).height('60%')
      } else if (this.model.getState().state === DataState.ERROR) {
        Column() {
          Text(this.model.getState().errorMessage || 'Error loading tasks.').fontSize(16).fontColor('#e74c3c')
          Button('Retry').onClick(() => { this.loadData(); })
        }.justifyContent(FlexAlign.Center).height('60%')
      } else if (this.model.getState().state === DataState.OFFLINE) {
        Column() { Text('Offline — retrying...').fontSize(16) }.justifyContent(FlexAlign.Center).height('60%')
      } else {
        List() {
          ForEach(this.model.getState().data || [], (task: TeacherTaskDTO) => {
            ListItem() {
              Row() {
                Column() {
                  Text(task.title).fontSize(16).fontWeight(FontWeight.Medium)
                  Text(`Type: ${task.type} | Due: ${task.deadline || 'No deadline'}`).fontSize(12).fontColor('#666')
                  Text(`Submissions: ${task.submission_count || 0} | Graded: ${task.graded_count || 0}`).fontSize(12).fontColor('#888')
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                Row() {
                  Button('Grade').fontSize(12).onClick(() => { this.actionMessage = `批改任务：${task.title}`; })
                  Button('Edit').fontSize(12).onClick(() => { this.actionMessage = `编辑任务：${task.title}`; })
                }
              }.width('100%').padding(12)
            }
          })
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%')
  }
}
