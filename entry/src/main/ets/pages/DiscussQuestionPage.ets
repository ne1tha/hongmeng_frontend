// DiscussQuestionPage.ets — native question-detail interaction surface with Q&A actions.

@Entry
@Component
struct DiscussQuestionPage {
  @State answerText: string = '';
  @State answers: string[] = ['Use KG nodes from the course material.', 'Link the answer to a learning objective.'];
  @State voteCount: number = 12;
  @State followed: boolean = false;
  @State actionMessage: string = '';

  private submitAnswer(): void {
    const text = this.answerText.trim();
    if (text.length === 0) {
      this.actionMessage = '请先填写回答内容。';
      return;
    }
    this.answers = [...this.answers, text];
    this.answerText = '';
    this.actionMessage = '回答已提交到讨论区。';
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Question Detail').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 8 });
        Text('How do I connect a concept map to this task?').fontSize(16).margin({ bottom: 12 });
        Row() {
          Button(`Upvote ${this.voteCount}`)
            .layoutWeight(1)
            .margin({ right: 4 })
            .onClick(() => { this.voteCount += 1; this.actionMessage = '已为问题点赞。'; });
          Button(this.followed ? 'Following' : 'Follow')
            .layoutWeight(1)
            .margin({ left: 4 })
            .onClick(() => { this.followed = !this.followed; this.actionMessage = this.followed ? '已关注该问题。' : '已取消关注。'; });
        }.width('100%').margin({ bottom: 12 });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 10 });
        }
        ForEach(this.answers, (answer: string) => {
          Column() {
            Text(answer).fontSize(14);
            Row() {
              Button('Helpful')
                .layoutWeight(1)
                .margin({ right: 4 })
                .onClick(() => { this.actionMessage = `已标记有帮助：${answer}`; });
              Button('Accept')
                .layoutWeight(1)
                .margin({ left: 4 })
                .onClick(() => { this.actionMessage = `已采纳答案：${answer}`; });
            }.width('100%').margin({ top: 6 });
          }.width('100%').padding(12).margin({ bottom: 8 }).backgroundColor('#f6f8fb').borderRadius(10);
        });
        TextInput({ text: this.answerText, placeholder: 'Write an answer...' })
          .onChange((v: string) => { this.answerText = v; })
          .width('100%').margin({ top: 8, bottom: 8 });
        Button('Submit answer')
          .width('100%')
          .onClick(() => { this.submitAnswer(); });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
