// TeacherGradesPage.ets — native gradebook interaction surface with selectable rows.

import { NativeChartFallback } from '../../widgets/WidgetFallbackViews';

@Entry
@Component
struct TeacherGradesPage {
  @State gradeRows: string[] = ['数据结构与算法 · 中位数 84 · 缺交 3', '数据库系统 · 中位数 79 · 缺交 7'];
  @State actionMessage: string = '';

  private openGradebook(row: string): void {
    this.actionMessage = `已打开成绩册：${row}，可查看学生分布、缺交名单和补交提醒。`;
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Gradebook').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        NativeChartFallback();
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8, bottom: 8 });
        }
        ForEach(this.gradeRows, (row: string) => {
          Row() {
            Text(row).layoutWeight(1);
            Button('Open')
              .width(88)
              .onClick(() => { this.openGradebook(row); });
          }.width('100%').padding(10).backgroundColor('#f6f8fb').margin({ bottom: 8 });
        });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
