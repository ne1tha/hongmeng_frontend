// TeacherStudentDetailPage.ets — live analytics + explicit feedback boundary.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherLiveEndpoints, TeacherUnsupportedBoundaries, teacherBackendActionMessage, teacherMissingIdMessage, teacherUnsupportedMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherStudentDetailPage {
  private apiClient: ApiClient = new ApiClient();
  @State studentId: string = '';
  @State courseId: string = '';
  @State note: string = '';
  @State feedbackLog: string[] = [];
  @State actionMessage: string = '';
  @State isLoading: boolean = false;

  private async loadStudentAnalytics(): Promise<void> {
    const sid = this.studentId.trim();
    if (sid.length === 0) {
      this.actionMessage = teacherMissingIdMessage('学生详情');
      return;
    }
    const path = TeacherLiveEndpoints.STUDENT_ANALYTICS(sid, this.courseId.trim());
    this.isLoading = true;
    this.actionMessage = teacherBackendActionMessage('GET', path);
    try {
      const resp = await this.apiClient.sendHttpRequest('GET', this.apiClient.buildUrl(path), this.apiClient.buildHeaders());
      this.isLoading = false;
      if (resp !== null && resp.status === 200) {
        this.feedbackLog = ['后端学生分析已读取；运行态将渲染真实趋势/掌握度。'];
        this.actionMessage = '学生分析已从后端读取。';
      } else {
        this.feedbackLog = [];
        this.actionMessage = `学生分析读取失败（HTTP ${resp === null ? 'network' : resp.status}），未展示本地假趋势。`;
      }
    } catch {
      this.isLoading = false;
      this.feedbackLog = [];
      this.actionMessage = '学生分析请求失败，未展示本地假趋势。';
    }
  }

  private async loadMotivationTrigger(): Promise<void> {
    const sid = this.studentId.trim();
    if (sid.length === 0) {
      this.actionMessage = teacherMissingIdMessage('动机触发建议');
      return;
    }
    const path = TeacherLiveEndpoints.MOTIVATION_TRIGGER(sid, this.courseId.trim());
    this.actionMessage = teacherBackendActionMessage('GET', path);
    const resp = await this.apiClient.sendHttpRequest('GET', this.apiClient.buildUrl(path), this.apiClient.buildHeaders());
    this.actionMessage = resp !== null && resp.status === 200
      ? '动机触发建议已从后端读取。'
      : `动机触发建议读取失败（HTTP ${resp === null ? 'network' : resp.status}）。`;
  }

  private sendFeedback(): void {
    const text = this.note.trim();
    if (text.length === 0) {
      this.actionMessage = '请先填写给学生的反馈；未发送请求。';
      return;
    }
    this.actionMessage = teacherUnsupportedMessage('发送学生反馈', TeacherUnsupportedBoundaries.STUDENT_FEEDBACK_MESSAGE);
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Student Detail').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        TextInput({ text: this.studentId, placeholder: 'Student ID' }).onChange((v: string) => { this.studentId = v; }).width('100%').margin({ bottom: 8 });
        TextInput({ text: this.courseId, placeholder: 'Optional course ID' }).onChange((v: string) => { this.courseId = v; }).width('100%').margin({ bottom: 8 });
        Row() {
          Button(this.isLoading ? 'Loading…' : 'Load analytics')
            .enabled(!this.isLoading)
            .layoutWeight(1)
            .margin({ right: 4 })
            .onClick(() => { this.loadStudentAnalytics(); });
          Button('Motivation trigger')
            .layoutWeight(1)
            .margin({ left: 4 })
            .onClick(() => { this.loadMotivationTrigger(); });
        }.width('100%').margin({ bottom: 8 });
        TextInput({ text: this.note, placeholder: 'Teacher note' })
          .onChange((v: string) => { this.note = v; })
          .width('100%')
          .margin({ bottom: 8 });
        Button('Send feedback')
          .width('100%')
          .onClick(() => { this.sendFeedback(); });
        Text(TeacherUnsupportedBoundaries.STUDENT_FEEDBACK_MESSAGE).fontSize(12).fontColor('#92400E').margin({ top: 8, bottom: 8 });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10, bottom: 8 });
        }
        ForEach(this.feedbackLog, (item: string) => {
          Text(item).fontSize(13).padding(8).width('100%').backgroundColor('#EEF2FF').margin({ bottom: 6 });
        });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
