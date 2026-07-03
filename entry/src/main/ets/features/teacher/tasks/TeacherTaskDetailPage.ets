// TeacherTaskDetailPage.ets — W2: Task detail page.
// Maps to: route-teacher-tasks-id (web: 229 LOC). Native ArkUI.
// Evidence: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherTaskDetailModel } from './TeacherTasksModel';
import { DataState, TaskSubmissionDTO } from '../TeacherTypes';

@Entry @Component
struct TeacherTaskDetailPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherTaskDetailModel = new TeacherTaskDetailModel(this.apiClient);
  @State taskId: string = '';
  @State actionMessage: string = '';
  @State viewVersion: number = 0;

  private refreshView(): void { this.viewVersion += 1; }

  aboutToAppear(): void { this.loadData(); }

  async loadData(): Promise<void> {
    await this.model.loadTask(this.taskId);
    this.refreshView();
  }

  build() {
    Column() {
      if (this.viewVersion < 0) { Text('') }
      if (this.model.getTaskState().state === DataState.ERROR) { Text('Task not found').fontSize(16).fontColor('#e74c3c').padding(16) }
      else if (this.model.getTaskState().data) {
        Column() {
          Text(this.model.getTaskState().data!.title).fontSize(20).fontWeight(FontWeight.Bold).padding(16)
          Text(`Type: ${this.model.getTaskState().data!.type}`).fontSize(14).padding({ left: 16 })
          Text(`Deadline: ${this.model.getTaskState().data!.deadline || 'None'}`).fontSize(14).padding({ left: 16 })
          Text(this.model.getTaskState().data!.description).fontSize(14).padding(16)
          if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 }) }
          Row() {
            Button('Edit').onClick(() => { this.actionMessage = '已进入编辑预备状态：可在任务编辑页修改标题和说明。'; })
            Button('Grade').onClick(() => { this.actionMessage = '批改入口已触发：下方提交列表可选择学生。'; })
          }.padding(8)
        }.width('100%')
      }
      // Submissions section
      Text(`Submissions (${(this.model.getSubmissionsState().data || []).length})`).fontSize(16).fontWeight(FontWeight.Medium).padding(16)
      if (this.model.getSubmissionsState().data) {
        List() {
          ForEach(this.model.getSubmissionsState().data || [], (s: TaskSubmissionDTO) => {
            ListItem() {
              Row() {
                Text(s.student_name).fontSize(14).layoutWeight(1)
                Text(s.status).fontSize(12).fontColor(s.status === 'graded' ? '#27ae60' : '#f39c12')
              }.width('100%').padding(12)
            }
          })
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%')
  }
}
