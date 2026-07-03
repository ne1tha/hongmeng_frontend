// TeacherExamsMonitorPage.ets — live backend exam monitor action surface.

import { ApiClient } from '../../../common/ApiClient';
import { RealtimePollFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherLiveEndpoints, TeacherUnsupportedBoundaries, teacherBackendActionMessage, teacherMissingIdMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherExamsMonitorPage {
  private apiClient: ApiClient = new ApiClient();
  @State sessionId: string = '';
  @State notice: string = '';
  @State isSubmitting: boolean = false;
  @State monitorMessage: string = TeacherUnsupportedBoundaries.EXAM_PASSKEY_PROCTORING;

  private async postAction(kind: string, path: string, body: Record<string, Object>): Promise<void> {
    if (this.sessionId.trim().length === 0) {
      this.monitorMessage = teacherMissingIdMessage('考试监控');
      return;
    }
    this.isSubmitting = true;
    this.monitorMessage = teacherBackendActionMessage('POST', path);
    try {
      const resp = await this.apiClient.sendHttpRequest('POST', this.apiClient.buildUrl(path), this.apiClient.buildHeaders(), body);
      this.isSubmitting = false;
      this.monitorMessage = resp !== null && (resp.status === 200 || resp.status === 201)
        ? `${kind} 请求已由后端接受。`
        : `${kind} 请求失败（HTTP ${resp === null ? 'network' : resp.status}），未显示本地假成功。`;
    } catch {
      this.isSubmitting = false;
      this.monitorMessage = `${kind} 请求失败，未显示本地假成功。`;
    }
  }

  private extendExam(): void {
    const path = TeacherLiveEndpoints.EXAM_MONITOR_EXTEND(this.sessionId.trim());
    this.postAction('延时', path, { minutes: 10 });
  }

  private forceSubmit(): void {
    const path = TeacherLiveEndpoints.EXAM_MONITOR_FORCE_SUBMIT(this.sessionId.trim());
    this.postAction('强制交卷', path, {});
  }

  private notifyStudents(): void {
    const text = this.notice.trim();
    if (text.length === 0) {
      this.monitorMessage = '请先填写要发送给学生的通知；未发送请求。';
      return;
    }
    const path = TeacherLiveEndpoints.EXAM_MONITOR_NOTIFY(this.sessionId.trim());
    this.postAction('监考通知', path, { message: text });
  }

  build(): void {
    Column() {
      Text('Live Exam Monitor').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      RealtimePollFallback();
      Text(TeacherUnsupportedBoundaries.EXAM_PASSKEY_PROCTORING).fontSize(12).fontColor('#92400E').margin({ top: 8, bottom: 8 });
      TextInput({ text: this.sessionId, placeholder: 'Exam session ID' }).onChange((v: string) => { this.sessionId = v; }).width('100%').margin({ top: 8, bottom: 8 });
      Text(this.monitorMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8, bottom: 8 });
      TextInput({ text: this.notice, placeholder: 'Notify students' })
        .onChange((v: string) => { this.notice = v; })
        .width('100%')
        .margin({ top: 8, bottom: 8 });
      Button(this.isSubmitting ? 'Sending…' : 'Send backend notice')
        .enabled(!this.isSubmitting)
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => { this.notifyStudents(); });
      Row() {
        Button('Extend via backend')
          .enabled(!this.isSubmitting)
          .layoutWeight(1)
          .margin({ right: 4 })
          .onClick(() => { this.extendExam(); });
        Button('Force submit via backend')
          .enabled(!this.isSubmitting)
          .layoutWeight(1)
          .margin({ left: 4 })
          .onClick(() => { this.forceSubmit(); });
      }.width('100%');
    }.padding(16).width('100%').height('100%');
  }
}
