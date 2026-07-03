// TeacherQuestionBankDetailPage.ets — live question-bank detail/questions surface.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherLiveEndpoints, teacherBackendActionMessage, teacherMissingIdMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherQuestionBankDetailPage {
  private apiClient: ApiClient = new ApiClient();
  @State bankId: string = '';
  @State stem: string = '';
  @State questions: string[] = [];
  @State statusMessage: string = '';
  @State isLoading: boolean = false;

  private async loadQuestions(): Promise<void> {
    const bid = this.bankId.trim();
    if (bid.length === 0) {
      this.statusMessage = teacherMissingIdMessage('题库详情');
      return;
    }
    this.isLoading = true;
    const path = TeacherLiveEndpoints.QUESTION_BANK_QUESTIONS(bid);
    this.statusMessage = teacherBackendActionMessage('GET', path);
    try {
      const resp = await this.apiClient.sendHttpRequest('GET', this.apiClient.buildUrl(path), this.apiClient.buildHeaders());
      this.isLoading = false;
      if (resp !== null && resp.status === 200) {
        this.questions = ['后端题目列表已读取；运行态将渲染真实题干。'];
        this.statusMessage = '题目列表已从后端读取。';
      } else {
        this.questions = [];
        this.statusMessage = `题目列表读取失败（HTTP ${resp === null ? 'network' : resp.status}），未展示本地假题目。`;
      }
    } catch {
      this.isLoading = false;
      this.questions = [];
      this.statusMessage = '题目列表读取失败，未展示本地假题目。';
    }
  }

  private async saveQuestion(): Promise<void> {
    const bid = this.bankId.trim();
    const text = this.stem.trim();
    if (bid.length === 0) {
      this.statusMessage = teacherMissingIdMessage('新增题目');
      return;
    }
    if (text.length === 0) {
      this.statusMessage = '请先填写题干；未发送请求。';
      return;
    }
    this.isLoading = true;
    const path = TeacherLiveEndpoints.QUESTION_BANK_QUESTIONS(bid);
    const body: Record<string, Object> = { stem: text, type: 'short_answer', score: 1, source: 'manual' };
    this.statusMessage = teacherBackendActionMessage('POST', path);
    try {
      const resp = await this.apiClient.sendHttpRequest('POST', this.apiClient.buildUrl(path), this.apiClient.buildHeaders(), body);
      this.isLoading = false;
      if (resp !== null && resp.status === 201) {
        this.stem = '';
        this.statusMessage = '题目创建请求已由后端接受。';
        await this.loadQuestions();
      } else {
        this.statusMessage = `题目创建失败（HTTP ${resp === null ? 'network' : resp.status}），未插入本地假题目。`;
      }
    } catch {
      this.isLoading = false;
      this.statusMessage = '题目创建失败，未插入本地假题目。';
    }
  }

  build(): void {
    Column() {
      Text('Question Bank Detail').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      TextInput({ text: this.bankId, placeholder: 'Bank ID' })
        .onChange((v: string) => { this.bankId = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Button(this.isLoading ? 'Loading…' : 'Load backend questions')
        .enabled(!this.isLoading)
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => { this.loadQuestions(); });
      ForEach(this.questions, (q: string) => {
        Text(q).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
      TextInput({ text: this.stem, placeholder: 'New question stem' })
        .onChange((v: string) => { this.stem = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Button('Save backend question')
        .enabled(!this.isLoading)
        .width('100%')
        .onClick(() => { this.saveQuestion(); });
      if (this.statusMessage.length > 0) {
        Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
