// TeacherStudentDetailPage.ets — native teacher student detail surface with feedback flow.

@Entry
@Component
struct TeacherStudentDetailPage {
  @State note: string = '';
  @State feedbackLog: string[] = ['已提醒：实验三本周五截止', '已建议：复习 Dijkstra 松弛操作'];
  @State actionMessage: string = '';

  private sendFeedback(): void {
    const text = this.note.trim();
    if (text.length === 0) {
      this.actionMessage = '请先填写给学生的反馈。';
      return;
    }
    this.feedbackLog = [`已发送：${text}`, ...this.feedbackLog];
    this.note = '';
    this.actionMessage = '反馈已发送到学生消息中心。';
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Student Detail').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        ForEach(['Progress 76%', 'Last active today', 'Risk: assignment overdue'], (metric: string) => {
          Text(metric).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
        });
        TextInput({ text: this.note, placeholder: 'Teacher note' })
          .onChange((v: string) => { this.note = v; })
          .width('100%')
          .margin({ bottom: 8 });
        Button('Send feedback')
          .width('100%')
          .onClick(() => { this.sendFeedback(); });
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
