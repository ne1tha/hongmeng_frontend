// TeacherQuestionBanksPage.ets — native question bank list surface with actions.

@Entry
@Component
struct TeacherQuestionBanksPage {
  @State query: string = '';
  @State banks: string[] = ['Algorithms · 128 questions', 'Databases · 64 questions'];
  @State actionMessage: string = '';

  private openBank(bank: string): void {
    this.actionMessage = `已打开题库：${bank}。可继续进入详情编辑题目。`;
  }

  private createQuestion(): void {
    const tag = this.query.trim().length > 0 ? this.query.trim() : 'Graph traversal';
    this.banks = [`${tag} · 1 question`, ...this.banks];
    this.actionMessage = `已创建题库/题目：${tag}`;
    this.query = '';
  }

  build(): void {
    Column() {
      Text('Question Banks').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      TextInput({ text: this.query, placeholder: 'Search questions' })
        .onChange((v: string) => { this.query = v; })
        .width('100%')
        .margin({ bottom: 8 });
      ForEach(this.banks, (bank: string) => {
        Row() {
          Text(bank).layoutWeight(1);
          Button('Open')
            .width(88)
            .onClick(() => { this.openBank(bank); });
        }.width('100%').padding(10).backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
      Button('Create question')
        .width('100%')
        .onClick(() => { this.createQuestion(); });
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
