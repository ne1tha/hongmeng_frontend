// TeacherQuestionBankDetailPage.ets — native question bank detail surface with editable questions.

@Entry
@Component
struct TeacherQuestionBankDetailPage {
  @State stem: string = '';
  @State questions: string[] = ['Q1 · recursion', 'Q2 · graph traversal'];
  @State statusMessage: string = '';

  private editQuestion(q: string): void {
    this.stem = q;
    this.statusMessage = `已载入题目到编辑框：${q}`;
  }

  private saveQuestion(): void {
    const text = this.stem.trim();
    if (text.length === 0) {
      this.statusMessage = '请先填写题干。';
      return;
    }
    this.questions = [...this.questions, `Q${this.questions.length + 1} · ${text}`];
    this.stem = '';
    this.statusMessage = `题目已保存：${text}`;
  }

  build(): void {
    Column() {
      Text('Question Bank Detail').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      ForEach(this.questions, (q: string) => {
        Row() {
          Text(q).layoutWeight(1);
          Button('Edit')
            .width(88)
            .onClick(() => { this.editQuestion(q); });
        }.width('100%').padding(10).backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
      TextInput({ text: this.stem, placeholder: 'New question stem' })
        .onChange((v: string) => { this.stem = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Button('Save question')
        .width('100%')
        .onClick(() => { this.saveQuestion(); });
      if (this.statusMessage.length > 0) {
        Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
