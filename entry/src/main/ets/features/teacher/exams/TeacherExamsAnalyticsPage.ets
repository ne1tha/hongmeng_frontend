// TeacherExamsAnalyticsPage.ets — native exam analytics surface with export feedback.

import { NativeChartFallback } from '../../widgets/WidgetFallbackViews';

@Entry
@Component
struct TeacherExamsAnalyticsPage {
  @State exportMessage: string = '';

  build(): void {
    Scroll() {
      Column() {
        Text('Exam Analytics').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        NativeChartFallback();
        ForEach(['Average score 82%', 'Hardest question: Q5', 'Misconception cluster: recursion'], (metric: string) => {
          Text(metric).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
        });
        Button('Export analytics')
          .width('100%')
          .onClick(() => { this.exportMessage = '已生成分析报表：exam-analytics.csv。'; });
        if (this.exportMessage.length > 0) {
          Text(this.exportMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
        }
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
