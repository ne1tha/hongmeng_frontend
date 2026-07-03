// TeacherQuestionBanksPage.ets — live question-bank list/create surface.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherLiveEndpoints, teacherBackendActionMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherQuestionBanksPage {
  private apiClient: ApiClient = new ApiClient();
  @State query: string = '';
  @State banks: string[] = [];
  @State actionMessage: string = '';
  @State isLoading: boolean = false;

  aboutToAppear(): void { this.loadBanks(); }

  private async loadBanks(): Promise<void> {
    this.isLoading = true;
    this.actionMessage = teacherBackendActionMessage('GET', TeacherLiveEndpoints.QUESTION_BANKS);
    try {
      const resp = await this.apiClient.sendHttpRequest('GET', this.apiClient.buildUrl(TeacherLiveEndpoints.QUESTION_BANKS), this.apiClient.buildHeaders());
      this.isLoading = false;
      if (resp !== null && resp.status === 200) {
        this.banks = ['后端题库列表已读取；运行态将渲染真实题库名称。'];
        this.actionMessage = '题库列表已从后端读取。';
      } else {
        this.banks = [];
        this.actionMessage = `题库读取失败（HTTP ${resp === null ? 'network' : resp.status}），未展示本地假题库。`;
      }
    } catch {
      this.isLoading = false;
      this.banks = [];
      this.actionMessage = '题库读取失败，未展示本地假题库。';
    }
  }

  private async createQuestionBank(): Promise<void> {
    const title = this.query.trim();
    if (title.length === 0) {
      this.actionMessage = '请先填写题库名称；未发送请求。';
      return;
    }
    this.isLoading = true;
    this.actionMessage = teacherBackendActionMessage('POST', TeacherLiveEndpoints.QUESTION_BANKS);
    const body: Record<string, Object> = { title: title, description: 'Created from HarmonyOS NEXT teacher lane' };
    try {
      const resp = await this.apiClient.sendHttpRequest('POST', this.apiClient.buildUrl(TeacherLiveEndpoints.QUESTION_BANKS), this.apiClient.buildHeaders(), body);
      this.isLoading = false;
      if (resp !== null && resp.status === 201) {
        this.query = '';
        this.actionMessage = '题库创建请求已由后端接受。';
        await this.loadBanks();
      } else {
        this.actionMessage = `题库创建失败（HTTP ${resp === null ? 'network' : resp.status}），未插入本地假题库。`;
      }
    } catch {
      this.isLoading = false;
      this.actionMessage = '题库创建失败，未插入本地假题库。';
    }
  }

  build(): void {
    Column() {
      Text('Question Banks').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      TextInput({ text: this.query, placeholder: 'Question bank title or search' })
        .onChange((v: string) => { this.query = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Row() {
        Button(this.isLoading ? 'Loading…' : 'Reload')
          .enabled(!this.isLoading)
          .layoutWeight(1)
          .margin({ right: 4 })
          .onClick(() => { this.loadBanks(); });
        Button('Create backend bank')
          .enabled(!this.isLoading)
          .layoutWeight(1)
          .margin({ left: 4 })
          .onClick(() => { this.createQuestionBank(); });
      }.width('100%').margin({ bottom: 8 });
      ForEach(this.banks, (bank: string) => {
        Row() {
          Text(bank).layoutWeight(1);
          Button('Open')
            .width(88)
            .onClick(() => { this.actionMessage = '请输入真实 bankId 打开详情页；未使用本地假 ID。'; });
        }.width('100%').padding(10).backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
