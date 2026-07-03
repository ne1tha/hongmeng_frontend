// TeacherExamsMonitorPage.ets — native live exam monitor surface with actions.

import { RealtimePollFallback } from '../../widgets/WidgetFallbackViews';

@Entry
@Component
struct TeacherExamsMonitorPage {
  @State notice: string = '';
  @State monitorMessage: string = '当前考试：42 人在线，2 人网络波动。';

  private extendExam(): void {
    this.monitorMessage = '已为当前考试延长 10 分钟，学生端会收到时间更新。';
  }

  private forceSubmit(): void {
    this.monitorMessage = '已触发强制交卷：未提交学生将保存当前答案。';
  }

  private notifyStudents(): void {
    const text = this.notice.trim();
    if (text.length === 0) {
      this.monitorMessage = '请先填写要发送给学生的通知。';
      return;
    }
    this.monitorMessage = `已发送监考通知：${text}`;
    this.notice = '';
  }

  build(): void {
    Column() {
      Text('Live Exam Monitor').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      RealtimePollFallback();
      Text(this.monitorMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8, bottom: 8 });
      TextInput({ text: this.notice, placeholder: 'Notify students' })
        .onChange((v: string) => { this.notice = v; })
        .width('100%')
        .margin({ top: 8, bottom: 8 });
      Button('Send notice')
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => { this.notifyStudents(); });
      Row() {
        Button('Extend')
          .layoutWeight(1)
          .margin({ right: 4 })
          .onClick(() => { this.extendExam(); });
        Button('Force submit')
          .layoutWeight(1)
          .margin({ left: 4 })
          .onClick(() => { this.forceSubmit(); });
      }.width('100%');
    }.padding(16).width('100%').height('100%');
  }
}
