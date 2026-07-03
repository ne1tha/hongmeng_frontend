// TeacherPollPage.ets — explicit unsupported classroom poll boundary.

import { RealtimePollFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherUnsupportedBoundaries, teacherUnsupportedMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherPollPage {
  @State question: string = '';
  @State activeQuestion: string = '没有后端投票会话；W2 不写入本地假投票。';
  @State pollMessage: string = TeacherUnsupportedBoundaries.POLL_REALTIME;

  private startPoll(): void {
    const text = this.question.trim();
    if (text.length === 0) {
      this.pollMessage = '请先填写投票问题；未发送请求。';
      return;
    }
    this.activeQuestion = text;
    this.pollMessage = teacherUnsupportedMessage('课堂投票', TeacherUnsupportedBoundaries.POLL_REALTIME);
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
