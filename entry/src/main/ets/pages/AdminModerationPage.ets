// AdminModerationPage.ets — native moderation queue interaction surface with queue updates.

@Entry
@Component
struct AdminModerationPage {
  @State note: string = '';
  @State queue: string[] = ['Reported answer: spam', 'Resource proposal: needs review', 'Node proposal: duplicate'];
  @State actionMessage: string = '';

  private handleModeration(item: string, action: string): void {
    const noteText = this.note.trim();
    if (action === 'Approve' || action === 'Reject') {
      this.queue = this.queue.filter((row: string) => row !== item);
    }
    const notePart = noteText.length > 0 ? `，备注：${noteText}` : '';
    this.actionMessage = `${item} 已执行 ${action}${notePart}`;
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Moderation Queue').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        TextInput({ text: this.note, placeholder: 'Moderator note' })
          .onChange((v: string) => { this.note = v; })
          .width('100%').margin({ bottom: 12 });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 12 });
        }
        if (this.queue.length === 0) {
          Text('当前没有待处理的审核项。').fontSize(14).fontColor('#666666').padding(12);
        } else {
          ForEach(this.queue, (item: string) => {
            Column() {
              Text(item).fontSize(15).fontWeight(FontWeight.Medium);
              Row() {
                Button('Approve')
                  .layoutWeight(1)
                  .margin({ right: 4 })
                  .onClick(() => { this.handleModeration(item, 'Approve'); });
                Button('Reject')
                  .layoutWeight(1)
                  .margin({ left: 4, right: 4 })
                  .onClick(() => { this.handleModeration(item, 'Reject'); });
                Button('Escalate')
                  .layoutWeight(1)
                  .margin({ left: 4 })
                  .onClick(() => { this.handleModeration(item, 'Escalate'); });
              }.width('100%').margin({ top: 6 });
            }.width('100%').padding(12).margin({ bottom: 8 }).backgroundColor('#f6f8fb').borderRadius(10);
          });
        }
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
