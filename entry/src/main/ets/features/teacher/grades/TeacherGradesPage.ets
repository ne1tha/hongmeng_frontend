// TeacherGradesPage.ets — live class analytics / gradebook boundary.

import { ApiClient } from '../../../common/ApiClient';
import { NativeChartFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherLiveEndpoints, teacherBackendActionMessage, teacherMissingIdMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherGradesPage {
  private apiClient: ApiClient = new ApiClient();
  @State courseId: string = '';
  @State gradeRows: string[] = [];
  @State actionMessage: string = '';
  @State isLoading: boolean = false;

  private async openGradebook(): Promise<void> {
    const cid = this.courseId.trim();
    if (cid.length === 0) {
      this.actionMessage = teacherMissingIdMessage('成绩册');
      return;
    }
    const path = TeacherLiveEndpoints.CLASS_ANALYTICS(cid);
    this.isLoading = true;
    this.actionMessage = teacherBackendActionMessage('GET', path);
    try {
      const resp = await this.apiClient.sendHttpRequest('GET', this.apiClient.buildUrl(path), this.apiClient.buildHeaders());
      this.isLoading = false;
      if (resp !== null && resp.status === 200) {
        this.gradeRows = ['后端班级分析已加载；成绩分布由运行态图表渲染。'];
        this.actionMessage = '成绩册分析已从后端读取。';
      } else {
        this.gradeRows = [];
        this.actionMessage = `成绩册读取失败（HTTP ${resp === null ? 'network' : resp.status}），未展示本地假分布。`;
      }
    } catch {
      this.isLoading = false;
      this.gradeRows = [];
      this.actionMessage = '成绩册请求失败，未展示本地假分布。';
    }
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Gradebook').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        NativeChartFallback();
        TextInput({ text: this.courseId, placeholder: 'Course ID for /analytics/class/{course_id}' })
          .onChange((v: string) => { this.courseId = v; })
          .width('100%')
          .margin({ top: 8, bottom: 8 });
        Button(this.isLoading ? 'Loading…' : 'Load backend gradebook')
          .enabled(!this.isLoading)
          .width('100%')
          .onClick(() => { this.openGradebook(); });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8, bottom: 8 });
        }
        ForEach(this.gradeRows, (row: string) => {
          Text(row).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
        });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
