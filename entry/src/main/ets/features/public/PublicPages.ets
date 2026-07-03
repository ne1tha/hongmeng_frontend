// PublicPages.ets — W2 Student Lane: Public-facing pages
//
// Covers: / (landing), /courses, /courses/[id], /legal/privacy,
// /legal/terms, /resources, /resources/[id], /settings/privacy.
//
// Evidence ceiling: shape_validated_host_static.

// ============================================================================
// Public landing page
// ============================================================================

@Component
export struct PublicIndexPage {
  @State actionMessage: string = '';

  build() {
    Column() {
      Text('Welcome to Pyxcel')
        .fontSize(28).fontWeight(FontWeight.Bold).margin({ bottom: 8 });

      Text('Learn, practice, and grow with AI-powered education.')
        .fontSize(16).fontColor('#666666').textAlign(TextAlign.Center)
        .margin({ bottom: 24 });

      Button('Get Started')
        .type(ButtonType.Capsule).margin({ bottom: 12 })
        .onClick(() => { this.actionMessage = '请返回入口页点击“注册账号”，或使用课堂账号登录。'; });

      Button('Sign In')
        .type(ButtonType.Normal).backgroundColor('#F5F5F5')
        .onClick(() => { this.actionMessage = '课堂账号：student@nexus.edu / Nexus@2026。'; });

      Row() {
        Text('Explore ').fontSize(14);
        Text('Courses').fontColor('#1976D2').fontSize(14)
          .onClick(() => { this.actionMessage = '公开课程：数据结构与算法、Python 智能学习实践。'; });
      }
      .margin({ top: 24 });

      if (this.actionMessage.length > 0) {
        Text(this.actionMessage)
          .fontSize(13)
          .fontColor('#1976D2')
          .textAlign(TextAlign.Center)
          .margin({ top: 16 });
      }
    }
    .width('100%').height('100%')
    .padding(32)
    .justifyContent(FlexAlign.Center);
  }
}

// ============================================================================
// Public course detail
// ============================================================================

@Component
export struct PublicCourseDetailPage {
  @State actionMessage: string = '';

  build() {
    Column() {
      Text('Course Detail')
        .fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      Text('数据结构与算法 · 公开试看课程。登录后可查看章节、任务和知识图谱。')
        .fontSize(14).fontColor('#999999').padding(24);
      Button('Sign In to Enroll')
        .onClick(() => { this.actionMessage = '请使用 student@nexus.edu / Nexus@2026 登录后进入完整课程。'; });
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding(16);
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Legal pages
// ============================================================================

@Component
export struct LegalPrivacyPage {
  build() {
    Scroll() {
      Column() {
        Text('Privacy Policy')
          .fontSize(24).fontWeight(FontWeight.Bold).padding(16);
        Text('我们仅在教学、登录、安全审计和学习分析场景中使用必要数据。平台不会在未授权情况下向外部服务上传个人信息，并提供数据导出与删除入口。')
          .fontSize(14).fontColor('#666666').padding(16).lineHeight(22);
      }
    }.width('100%').height('100%');
  }
}

@Component
export struct LegalTermsPage {
  build() {
    Scroll() {
      Column() {
        Text('Terms of Service')
          .fontSize(24).fontWeight(FontWeight.Bold).padding(16);
        Text('使用本平台时请遵守课程纪律、尊重他人内容，不上传违法或侵权材料。教师和管理员可对违规内容进行审核、下架或账号限制。')
          .fontSize(14).fontColor('#666666').padding(16).lineHeight(22);
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Resources
// ============================================================================

@Component
export struct ResourcesPage {
  build() {
    Column() {
      Text('Resources').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      List() {
        ForEach(['图算法复习讲义 · document', 'Dijkstra 可视化讲解 · video', 'SQL 查询优化速查表 · document'], (item: string) => {
          ListItem() {
            Text(item).fontSize(15).padding(16);
          }
        });
      }
      .width('100%')
      .layoutWeight(1);
    }.width('100%').height('100%');
  }
}

@Component
export struct ResourceDetailPage {
  build() {
    Column() {
      Text('图算法复习讲义').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      Text('本资源包含图的表示、BFS/DFS、Dijkstra 松弛操作和拓扑排序的复习重点。登录后可将资源加入个人复习计划。')
        .fontSize(14).fontColor('#666666').padding(16).lineHeight(22);
      Text('推荐学习顺序：先看图的邻接表，再练习最短路径，最后完成实验三。')
        .fontSize(14).fontColor('#1976D2').padding(16);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Privacy Settings (P2)
// ============================================================================

@Component
export struct SettingsPrivacyPage {
  @State shareProfile: boolean = true;
  @State showActivity: boolean = true;
  @State allowDataCollection: boolean = true;

  build() {
    Column() {
      Text('Privacy Settings').fontSize(24).fontWeight(FontWeight.Bold).padding(16);

      List() {
        ListItem() {
          Row() {
            Text('Share profile with classmates').fontSize(16);
            Blank();
            Toggle({ type: ToggleType.Switch, isOn: this.shareProfile })
              .onChange((isOn: boolean) => { this.shareProfile = isOn; });
          }.width('100%').padding(16);
        }
        ListItem() {
          Row() {
            Text('Show activity status').fontSize(16);
            Blank();
            Toggle({ type: ToggleType.Switch, isOn: this.showActivity })
              .onChange((isOn: boolean) => { this.showActivity = isOn; });
          }.width('100%').padding(16);
        }
        ListItem() {
          Row() {
            Text('Analytics & improvement').fontSize(16);
            Blank();
            Toggle({ type: ToggleType.Switch, isOn: this.allowDataCollection })
              .onChange((isOn: boolean) => { this.allowDataCollection = isOn; });
          }.width('100%').padding(16);
        }
      }
    }.width('100%').height('100%');
  }
}
