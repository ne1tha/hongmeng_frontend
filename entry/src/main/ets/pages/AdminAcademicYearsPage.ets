// AdminAcademicYearsPage.ets — native academic-year CRUD interaction surface with state.

@Entry
@Component
struct AdminAcademicYearsPage {
  @State yearName: string = '';
  @State years: string[] = ['2025-2026 · current', '2024-2025 · archived'];
  @State actionMessage: string = '';

  private createYear(): void {
    const name = this.yearName.trim();
    if (name.length === 0) {
      this.actionMessage = '请先填写学年名称。';
      return;
    }
    this.years = [`${name} · draft`, ...this.years];
    this.yearName = '';
    this.actionMessage = `已创建学年：${name}`;
  }

  private setCurrentYear(year: string): void {
    const target = year.replace(' · current', '').replace(' · archived', '').replace(' · draft', '');
    this.years = this.years.map((item: string) => {
      const base = item.replace(' · current', '').replace(' · archived', '').replace(' · draft', '');
      return base === target ? `${base} · current` : `${base} · archived`;
    });
    this.actionMessage = `当前学年已切换为：${target}`;
  }

  private editYear(year: string): void {
    this.yearName = year.replace(' · current', '').replace(' · archived', '').replace(' · draft', '');
    this.actionMessage = '已载入学年名称，可修改后点击 Create 保存记录。';
  }

  private deleteYear(year: string): void {
    this.years = this.years.filter((item: string) => item !== year);
    this.actionMessage = `已删除学年：${year}`;
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Academic Years').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        TextInput({ text: this.yearName, placeholder: '2026-2027 academic year' })
          .onChange((v: string) => { this.yearName = v; })
          .width('100%').margin({ bottom: 8 });
        Row() {
          Button('Create')
            .layoutWeight(1)
            .margin({ right: 6 })
            .onClick(() => { this.createYear(); });
          Button('Set current')
            .layoutWeight(1)
            .margin({ left: 6 })
            .onClick(() => {
              const target = this.yearName.trim().length > 0 ? `${this.yearName.trim()} · draft` : this.years[0];
              this.setCurrentYear(target);
            });
        }.width('100%').margin({ bottom: 12 });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 12 });
        }
        ForEach(this.years, (year: string) => {
          Column() {
            Text(year).fontSize(16).fontWeight(FontWeight.Medium);
            Row() {
              Button('Edit')
                .layoutWeight(1)
                .margin({ right: 4 })
                .onClick(() => { this.editYear(year); });
              Button('Delete')
                .layoutWeight(1)
                .margin({ left: 4 })
                .onClick(() => { this.deleteYear(year); });
            }.width('100%').margin({ top: 6 });
          }.width('100%').padding(12).margin({ bottom: 8 }).backgroundColor('#f6f8fb').borderRadius(10);
        });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
