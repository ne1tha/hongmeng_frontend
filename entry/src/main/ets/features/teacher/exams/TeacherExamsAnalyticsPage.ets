// TeacherExamsAnalyticsPage.ets — backend-backed exam analytics boundary.

import { ApiClient } from '../../../common/ApiClient';
import { NativeChartFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherLiveEndpoints, teacherBackendActionMessage, teacherMissingIdMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherExamsAnalyticsPage {
  private apiClient: ApiClient = new ApiClient();
  @State examId: string = '';
  @State isLoading: boolean = false;
  @State exportMessage: string = '';
  @State metrics: string[] = [];

  private async loadOverview(): Promise<void> {
    const id = this.examId.trim();
    if (id.length === 0) {
      this.exportMessage = teacherMissingIdMessage('考试分析');
      return;
    }
    this.isLoading = true;
    const path = TeacherLiveEndpoints.EXAM_GRADING_OVERVIEW(id);
    this.exportMessage = teacherBackendActionMessage('GET', path);
    try {
      const resp = await this.apiClient.sendHttpRequest('GET', this.apiClient.buildUrl(path), this.apiClient.buildHeaders());
      this.isLoading = false;
      if (resp !== null && resp.status === 200) {
        this.metrics = ['后端 grading overview 已加载；图表使用原生占位组件承载。'];
        this.exportMessage = '考试分析数据已从后端读取。';
      } else {
        this.metrics = [];
        this.exportMessage = `考试分析读取失败（HTTP ${resp === null ? 'network' : resp.status}），未展示本地假指标。`;
      }
    } catch {
      this.isLoading = false;
      this.metrics = [];
      this.exportMessage = '考试分析请求失败，未展示本地假指标。';
    }
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Exam Analytics').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        NativeChartFallback();
        TextInput({ text: this.examId, placeholder: 'Exam ID' })
          .onChange((v: string) => { this.examId = v; })
          .width('100%')
          .margin({ top: 8, bottom: 8 });
        Button(this.isLoading ? 'Loading…' : 'Load backend overview')
          .enabled(!this.isLoading)
          .width('100%')
          .onClick(() => { this.loadOverview(); });
        if (this.exportMessage.length > 0) {
          Text(this.exportMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
        }
        ForEach(this.metrics, (metric: string) => {
          Text(metric).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
        });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
