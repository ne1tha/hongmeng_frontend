// AdminStudentsPage.ets — native admin student/user management surface with actions.

@Entry
@Component
struct AdminStudentsPage {
  @State query: string = '';
  @State users: string[] = ['student@example.com · active', 'teacher@example.com · teacher', 'locked@example.com · locked'];
  @State actionMessage: string = '';

  private handleUser(user: string, action: string): void {
    if (action === 'Lock/Unlock') {
      this.users = this.users.map((item: string) => {
        if (item !== user) {
          return item;
        }
        return item.includes('locked') ? item.replace('locked', 'active') : `${item} · locked`;
      });
    }
    this.actionMessage = `${user} 已执行：${action}`;
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Student & User Management').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        TextInput({ text: this.query, placeholder: 'Search by name, email, role, or status' })
          .onChange((v: string) => { this.query = v; })
          .width('100%').margin({ bottom: 12 });
        if (this.query.trim().length > 0) {
          Text(`搜索预览：${this.query.trim()} · 匹配 ${this.users.length} 个账号`).fontSize(13).fontColor('#1976D2').margin({ bottom: 8 });
        }
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 12 });
        }
        ForEach(this.users, (user: string) => {
          Column() {
            Text(user).fontSize(15).fontWeight(FontWeight.Medium);
            Row() {
              Button('Role')
                .layoutWeight(1)
                .margin({ right: 4 })
                .onClick(() => { this.handleUser(user, 'Role'); });
              Button('Lock/Unlock')
                .layoutWeight(1)
                .margin({ left: 4, right: 4 })
                .onClick(() => { this.handleUser(user, 'Lock/Unlock'); });
              Button('Reset')
                .layoutWeight(1)
                .margin({ left: 4 })
                .onClick(() => { this.handleUser(user, 'Reset'); });
            }.width('100%').margin({ top: 6 });
          }.width('100%').padding(12).margin({ bottom: 8 }).backgroundColor('#f6f8fb').borderRadius(10);
        });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
