// TeacherExamsGeneratePage.ets — native exam generation surface with local draft data.

@Entry
@Component
struct TeacherExamsGeneratePage {
  @State prompt: string = '';
  @State generatedQuestions: string[] = [];
  @State statusMessage: string = '';

  private generateDraft(): void {
    const topic = this.prompt.trim();
    if (topic.length === 0) {
      this.statusMessage = '请填写主题、难度或题量，例如：图论 中等 5 题。';
      return;
    }
    this.generatedQuestions = [
      `选择题 · ${topic} · 基础概念辨析`,
      `编程题 · ${topic} · 输入输出与边界条件`,
      `简答题 · ${topic} · 解释关键步骤`,
    ];
    this.statusMessage = '已生成试卷草稿，可进入审核。';
  }

  private reviewGeneratedPaper(): void {
    if (this.generatedQuestions.length === 0) {
      this.statusMessage = '还没有试卷草稿，请先生成。';
      return;
    }
    this.statusMessage = `审核清单已打开：共 ${this.generatedQuestions.length} 道题，难度分布可调整。`;
  }

  build(): void {
    Column() {
      Text('Generate Exam').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      TextInput({ text: this.prompt, placeholder: 'Topic, difficulty, question count' })
        .onChange((v: string) => { this.prompt = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Button('Generate draft')
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => { this.generateDraft(); });
      Button('Review generated paper')
        .width('100%')
        .onClick(() => { this.reviewGeneratedPaper(); });
      if (this.statusMessage.length > 0) {
        Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 12, bottom: 8 });
      }
      ForEach(this.generatedQuestions, (item: string) => {
        Text(item).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
    }.padding(16).width('100%').height('100%');
  }
}
