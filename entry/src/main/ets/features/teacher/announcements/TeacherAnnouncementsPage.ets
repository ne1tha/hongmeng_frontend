// TeacherAnnouncementsPage.ets — explicit unsupported announcement boundary.

import { TeacherUnsupportedBoundaries, teacherUnsupportedMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherAnnouncementsPage {
  @State title: string = '';
  @State announcements: string[] = [];
  @State statusMessage: string = TeacherUnsupportedBoundaries.ANNOUNCEMENTS;

  private publishAnnouncement(): void {
    const text = this.title.trim();
    if (text.length === 0) {
      this.statusMessage = '请先填写公告标题；未发送请求。';
      return;
    }
    this.statusMessage = teacherUnsupportedMessage('发布公告', TeacherUnsupportedBoundaries.ANNOUNCEMENTS);
  }

  build(): void {
    Column() {
      Text('Announcements').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      Text(TeacherUnsupportedBoundaries.ANNOUNCEMENTS).fontSize(12).fontColor('#92400E').margin({ bottom: 8 });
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
      if (this.announcements.length === 0) {
        Text('未展示本地假公告列表；等待课堂公告后端接入。').fontSize(14).fontColor('#666666').padding(10).width('100%').backgroundColor('#f6f8fb');
      }
    }.padding(16).width('100%').height('100%');
  }
}
