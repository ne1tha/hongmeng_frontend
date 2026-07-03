// AdminDashboardPage.ets — native admin dashboard interaction surface with actions.

@Entry
@Component
struct AdminDashboardPage {
  @State searchText: string = '';
  @State actionMessage: string = '';

  private runAdminAction(action: string): void {
    if (action === 'Review audit log') {
      this.actionMessage = '审计日志已筛选：最近 24 小时有 3 次角色变更和 2 次登录失败。';
    } else if (action === 'Create user') {
      this.actionMessage = '已打开用户创建流程：默认角色为 student，可在用户管理页调整。';
    } else if (action === 'Lock suspicious account') {
      this.actionMessage = '已锁定账号 locked@example.com，并记录风控原因。';
    } else {
      this.actionMessage = '已为 student@example.com 生成重置密码链接。';
    }
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Admin Dashboard').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
        Row() {
          Text('Users: 128').fontSize(16).layoutWeight(1);
          Text('Courses: 24').fontSize(16).layoutWeight(1);
        }.width('100%').margin({ bottom: 8 });
        Row() {
          Text('Resources: 316').fontSize(16).layoutWeight(1);
          Text('Weekly active: 89').fontSize(16).layoutWeight(1);
        }.width('100%').margin({ bottom: 12 });
        TextInput({ text: this.searchText, placeholder: 'Search users, audit actions, or courses' })
          .onChange((v: string) => { this.searchText = v; })
          .width('100%').margin({ bottom: 12 });
        if (this.searchText.trim().length > 0) {
          Text(`搜索预览：${this.searchText.trim()} · 匹配 3 条记录`).fontSize(13).fontColor('#1976D2').margin({ bottom: 8 });
        }
        ForEach(['Review audit log', 'Create user', 'Lock suspicious account', 'Reset password'], (action: string) => {
          Button(action)
            .width('100%')
            .margin({ bottom: 8 })
            .onClick(() => { this.runAdminAction(action); });
        });
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8, bottom: 8 });
        }
        Text('Audit preview: role changes, login failures, moderation actions').fontSize(13).fontColor('#666666').margin({ top: 8 });
      }.padding(16).width('100%');
    }.width('100%').height('100%');
  }
}
