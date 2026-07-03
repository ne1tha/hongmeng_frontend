// TeacherTaskGradePage.ets — W2 Teacher Lane: Grading page with code diff viewer widget risk.
// Maps to: route-teacher-tasks-id-grade (web: 1033 LOC; split before port).
// High risk: code diff viewer needs ArkWeb bridge (W4-WIDGETS).
// Evidence ceiling: shape_validated_host_static. Widget debt recorded.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherTaskGradeModel } from './TeacherTasksModel';
import { DataState, TaskSubmissionDTO } from '../TeacherTypes';
import { NativeDiffFallback } from '../../widgets/WidgetFallbackViews';

@Entry
@Component
struct TeacherTaskGradePage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherTaskGradeModel = new TeacherTaskGradeModel(this.apiClient);
  @State isLoading: boolean = false;
  @State taskId: string = '';
  @State actionMessage: string = '';
  @State scoreText: string = '0';
  @State feedbackText: string = '';

  aboutToAppear(): void { this.loadData(); }
  async loadData(): Promise<void> {
    this.isLoading = true;
    if (this.taskId) { await this.model.loadTask(this.taskId); }
    this.isLoading = false;
  }

  private async submitSelectedGrade(): Promise<void> {
    if (this.model.selectedSubmission === null) {
      this.actionMessage = '请先选择一条提交记录。';
      return;
    }
    const score = Number(this.scoreText.trim());
    this.actionMessage = '正在提交评分到后端 /api/v1/submissions/{submission_id}/grade ...';
    const ok = await this.model.submitGrade(this.model.selectedSubmission.id, score, 100, this.feedbackText);
    this.actionMessage = ok
      ? `评分已由后端接受：${this.model.selectedSubmission.student_name}`
      : '评分提交失败；未写入本地假成绩。';
  }

  build() {
    Column() {
      Text('Grade Submissions').fontSize(24).fontWeight(FontWeight.Bold).padding(16)
      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor('#2E7D32').padding({ left: 16, right: 16, bottom: 8 }) }
      // widget_adapter_ready: native diff fallback active; full Monaco diff remains runtime-gated.
      NativeDiffFallback();

      if (this.isLoading) { LoadingProgress().width(40).height(40) }
      else if (this.model.getTaskState().state === DataState.ERROR) {
        Column() { Text('Error loading task.').fontSize(16).fontColor('#e74c3c') }.justifyContent(FlexAlign.Center).height('40%')
      } else {
        // Task info header
        Row() {
          Text(this.model.getTaskState().data?.title || 'Task').fontSize(18).fontWeight(FontWeight.Medium)
          Text(`${this.model.getTaskState().data?.graded_count || 0}/${this.model.getTaskState().data?.submission_count || 0} graded`).fontSize(12).fontColor('#666')
        }.width('100%').padding({ left: 16, right: 16 })

        // Submission list
        List() {
          ForEach(this.model.getSubmissionsState().data || [], (sub: TaskSubmissionDTO) => {
            ListItem() {
              Row() {
                Text(sub.student_name).fontSize(14).layoutWeight(1)
                Text(sub.status).fontSize(12)
                  .fontColor(sub.status === 'graded' ? '#27ae60' : '#f39c12')
              }.width('100%').padding(12)
              .onClick(() => { this.model.selectSubmission(sub); })
            }
          })
        }.width('100%').layoutWeight(1)

        // Grade input area (shown when submission selected)
        if (this.model.selectedSubmission !== null) {
          Column() {
            Text(`Grading: ${this.model.selectedSubmission.student_name}`).fontSize(14).padding(8)
            // Native text area for code review (not Monaco — widget debt)
            TextInput({ text: this.scoreText, placeholder: 'Score 0-100' }).onChange(v => this.scoreText = v).width('100%').margin({ bottom: 6 })
            TextInput({ text: this.feedbackText, placeholder: 'Feedback' }).onChange(v => this.feedbackText = v).width('100%').margin({ bottom: 6 })
            Button('Submit backend grade').onClick(() => { this.submitSelectedGrade(); })
          }.padding(12).backgroundColor('#f8f9fa').width('100%')
        }
      }
    }.width('100%').height('100%')
  }
}
