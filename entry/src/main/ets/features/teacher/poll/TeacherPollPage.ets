// TeacherPollPage.ets — native teacher poll surface with local lifecycle.

import { RealtimePollFallback } from '../../widgets/WidgetFallbackViews';

@Entry
@Component
struct TeacherPollPage {
  @State question: string = '';
  @State activeQuestion: string = '当前没有进行中的课堂投票。';
  @State pollMessage: string = '';

  private startPoll(): void {
    const text = this.question.trim();
    if (text.length === 0) {
      this.pollMessage = '请先填写投票问题。';
      return;
    }
    this.activeQuestion = text;
    this.question = '';
    this.pollMessage = '投票已开始：当前结果 A 42%，B 31%，C 27%。';
  }

  build(): void {
    Column() {
      Text('Class Poll').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      RealtimePollFallback();
      Text(this.activeQuestion).fontSize(14).fontColor('#111827').margin({ top: 8, bottom: 8 });
      TextInput({ text: this.question, placeholder: 'Poll question' })
        .onChange((v: string) => { this.question = v; })
        .width('100%')
        .margin({ top: 8, bottom: 8 });
      Button('Start poll')
        .width('100%')
        .onClick(() => { this.startPoll(); });
      if (this.pollMessage.length > 0) {
        Text(this.pollMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
