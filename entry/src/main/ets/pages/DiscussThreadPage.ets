// DiscussThreadPage.ets — native forum-thread interaction surface with replies.

@Entry
@Component
struct DiscussThreadPage {
  @State replyText: string = '';
  @State replies: string[] = ['Teacher: review the rubric first.', 'Student: I need help with question 3.'];
  @State actionMessage: string = '';

  private postReply(): void {
    const text = this.replyText.trim();
    if (text.length === 0) {
      this.actionMessage = '请先填写回复内容。';
      return;
    }
    this.replies = [...this.replies, `You: ${text}`];
    this.replyText = '';
    this.actionMessage = '回复已发布到讨论串。';
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Thread Detail').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 8 });
        Text('Exam review discussion').fontSize(16).margin({ bottom: 12 });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 10 });
        }
        ForEach(this.replies, (reply: string) => {
          Row() {
            Text(reply).fontSize(14).layoutWeight(1);
            Button('Reply')
              .width(92)
              .onClick(() => { this.replyText = `@${reply.split(':')[0]} `; this.actionMessage = '已定位到回复框。'; });
          }.width('100%').padding(12).margin({ bottom: 8 }).backgroundColor('#f6f8fb').borderRadius(10);
        });
        TextInput({ text: this.replyText, placeholder: 'Write a thread reply...' })
          .onChange((v: string) => { this.replyText = v; })
          .width('100%').margin({ top: 8, bottom: 8 });
        Button('Post reply')
          .width('100%')
          .onClick(() => { this.postReply(); });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
