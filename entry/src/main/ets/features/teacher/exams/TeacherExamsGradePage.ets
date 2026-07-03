// TeacherExamsGradePage.ets — native exam grading surface with publish flow.

@Entry
@Component
struct TeacherExamsGradePage {
  @State feedback: string = '';
  @State gradingRows: string[] = ['Alice · Q1 待复核', 'Bob · Q3 需要人工确认'];
  @State statusMessage: string = '';

  private publishGrades(): void {
    const text = this.feedback.trim();
    if (text.length === 0) {
      this.statusMessage = '请先填写本次发布的整体反馈。';
      return;
    }
    this.gradingRows = ['Alice · 已发布 88 分', 'Bob · 已发布 76 分'];
    this.statusMessage = `成绩已发布，反馈摘要：${text}`;
    this.feedback = '';
  }

  build(): void {
    Column() {
      Text('Exam Grading').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      ForEach(this.gradingRows, (row: string) => {
        Text(row).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
      TextInput({ text: this.feedback, placeholder: 'Feedback' })
        .onChange((v: string) => { this.feedback = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Button('Publish grades')
        .width('100%')
        .onClick(() => { this.publishGrades(); });
      if (this.statusMessage.length > 0) {
        Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
