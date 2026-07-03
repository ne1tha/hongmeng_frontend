// TeacherExamsGeneratePage.ets — contract-backed exam generation surface.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherLiveEndpoints, teacherBackendActionMessage, teacherMissingIdMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherExamsGeneratePage {
  private apiClient: ApiClient = new ApiClient();
  @State courseId: string = '';
  @State totalQuestions: string = '5';
  @State mode: string = 'random';
  @State isSubmitting: boolean = false;
  @State generatedRows: string[] = [];
  @State statusMessage: string = '';

  private async generateDraft(): Promise<void> {
    const cid = this.courseId.trim();
    const count = Number(this.totalQuestions.trim());
    if (cid.length === 0) {
      this.statusMessage = teacherMissingIdMessage('智能组卷');
      return;
    }
    if (count < 1) {
      this.statusMessage = '请填写大于 0 的题量；未发送请求。';
      return;
    }
    this.isSubmitting = true;
    this.statusMessage = teacherBackendActionMessage('POST', TeacherLiveEndpoints.EXAM_GENERATE);
    const body: Record<string, Object> = {
      course_id: cid,
      mode: this.mode,
      total_questions: count,
      kc_ids: [],
      question_types: [],
    };
    try {
      const url = this.apiClient.buildUrl(TeacherLiveEndpoints.EXAM_GENERATE);
      const resp = await this.apiClient.sendHttpRequest('POST', url, this.apiClient.buildHeaders(), body);
      this.isSubmitting = false;
      if (resp !== null && resp.status === 200) {
        this.generatedRows = ['后端已返回试卷配置；请在真实运行态查看题目列表。'];
        this.statusMessage = '组卷请求已由后端接受。';
      } else {
        this.generatedRows = [];
        this.statusMessage = `组卷请求未成功（HTTP ${resp === null ? 'network' : resp.status}），未生成本地假试卷。`;
      }
    } catch {
      this.isSubmitting = false;
      this.generatedRows = [];
      this.statusMessage = '组卷请求失败，未生成本地假试卷。';
    }
  }

  build(): void {
    Column() {
      Text('Generate Exam').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      TextInput({ text: this.courseId, placeholder: 'Course UUID from live backend' })
        .onChange((v: string) => { this.courseId = v; })
        .width('100%')
        .margin({ bottom: 8 });
      TextInput({ text: this.totalQuestions, placeholder: 'Question count' })
        .onChange((v: string) => { this.totalQuestions = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Row() {
        ForEach(['manual', 'random', 'intelligent'], (m: string) => {
          Button(m).fontSize(12).type(this.mode === m ? ButtonType.Normal : ButtonType.Capsule).onClick(() => { this.mode = m; });
        });
      }.margin({ bottom: 8 });
      Button(this.isSubmitting ? 'Generating…' : 'Generate via backend')
        .enabled(!this.isSubmitting)
        .width('100%')
        .onClick(() => { this.generateDraft(); });
      if (this.statusMessage.length > 0) {
        Text(this.statusMessage).fontSize(13).fontColor(this.statusMessage.indexOf('成功') >= 0 || this.statusMessage.indexOf('接受') >= 0 ? '#2E7D32' : '#1976D2').margin({ top: 12, bottom: 8 });
      }
      ForEach(this.generatedRows, (item: string) => {
        Text(item).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
    }.padding(16).width('100%').height('100%');
  }
}
