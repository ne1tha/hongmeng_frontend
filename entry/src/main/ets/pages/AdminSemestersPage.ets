// AdminSemestersPage.ets — native semester hierarchy interaction surface with data.

@Entry
@Component
struct AdminSemestersPage {
  @State semesterName: string = '';
  @State semesters: string[] = ['2025-2026 / Fall / current', '2025-2026 / Spring / enrollment open'];
  @State actionMessage: string = '';

  private createSemester(): void {
    const name = this.semesterName.trim();
    if (name.length === 0) {
      this.actionMessage = '请先填写学期名称。';
      return;
    }
    this.semesters = [`2026-2027 / ${name} / draft`, ...this.semesters];
    this.semesterName = '';
    this.actionMessage = `已创建学期：${name}`;
  }

  private handleSemester(sem: string, action: string): void {
    if (action === 'Set current') {
      this.semesters = this.semesters.map((item: string) => item === sem ? item.replace('enrollment open', 'current').replace('draft', 'current') : item.replace('current', 'archived'));
    }
    this.actionMessage = `${sem} 已执行：${action}`;
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Semesters').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        TextInput({ text: this.semesterName, placeholder: 'Spring term name' })
          .onChange((v: string) => { this.semesterName = v; })
          .width('100%').margin({ bottom: 8 });
        Button('Create semester under selected academic year')
          .width('100%')
          .margin({ bottom: 12 })
          .onClick(() => { this.createSemester(); });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 12 });
        }
        ForEach(this.semesters, (sem: string) => {
          Column() {
            Text(sem).fontSize(16).fontWeight(FontWeight.Medium);
            Row() {
              Button('Expand')
                .layoutWeight(1)
                .margin({ right: 4 })
                .onClick(() => { this.handleSemester(sem, 'Expand'); });
              Button('Edit dates')
                .layoutWeight(1)
                .margin({ left: 4, right: 4 })
                .onClick(() => { this.handleSemester(sem, 'Edit dates'); });
              Button('Set current')
                .layoutWeight(1)
                .margin({ left: 4 })
                .onClick(() => { this.handleSemester(sem, 'Set current'); });
            }.width('100%').margin({ top: 6 });
          }.width('100%').padding(12).margin({ bottom: 8 }).backgroundColor('#f6f8fb').borderRadius(10);
        });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
