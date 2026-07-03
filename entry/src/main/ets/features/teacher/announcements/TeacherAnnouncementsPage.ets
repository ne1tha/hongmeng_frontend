// TeacherAnnouncementsPage.ets — native announcement management with local runtime data.

@Entry
@Component
struct TeacherAnnouncementsPage {
  @State title: string = '';
  @State announcements: string[] = ['考试调整到周五 14:00', '图算法讲义已上传', '本周答疑改为线上会议'];
  @State statusMessage: string = '';

  private publishAnnouncement(): void {
    const text = this.title.trim();
    if (text.length === 0) {
      this.statusMessage = '请先填写公告标题。';
      return;
    }
    this.announcements = [`${text} · 已发布`, ...this.announcements];
    this.title = '';
    this.statusMessage = `公告“${text}”已发布到当前班级。`;
  }

  build(): void {
    Column() {
      Text('Announcements').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      TextInput({ text: this.title, placeholder: 'Announcement title' })
        .onChange((v: string) => { this.title = v; })
        .width('100%')
        .margin({ bottom: 8 });
      Button('Publish announcement')
        .width('100%')
        .margin({ bottom: 12 })
        .onClick(() => { this.publishAnnouncement(); });
      if (this.statusMessage.length > 0) {
        Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 12 });
      }
      ForEach(this.announcements, (item: string) => {
        Text(item).fontSize(15).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
    }.padding(16).width('100%').height('100%');
  }
}
