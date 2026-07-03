// Index.ets — Product App Shell for Python Data Nexus on HarmonyOS NEXT.
// This is the user-facing entry page. Developer diagnostics are hidden behind
// an intentional unlock gesture and are not shown on first launch.

import { ApiClient } from '../common/ApiClient';
import { RuntimeConfig } from '../common/RuntimeConfig';
import { MockAccount, MockDataStore, MockFeedItem, MockMetric } from '../common/MockData';
import { DebugDiagnosticsPanel } from '../features/debug/DebugDiagnosticsPanel';

const BRAND_PRIMARY = '#2563EB';
const BRAND_DARK = '#111827';
const TEXT_MUTED = '#6B7280';
const SURFACE = '#F8FAFC';
const CARD = '#FFFFFF';

enum ProductRole {
  STUDENT = 'student',
  TEACHER = 'teacher',
  ADMIN = 'admin',
}

enum ShellMode {
  AUTH = 'auth',
  APP = 'app',
}

interface RoleAction {
  label: string;
  description: string;
  route: string;
}

@Entry
@Component
struct Index {
  @State shellMode: ShellMode = ShellMode.AUTH;
  @State selectedRole: ProductRole = ProductRole.STUDENT;
  @State email: string = '';
  @State password: string = '';
  @State authMessage: string = '';
  @State connectionState: string = '服务就绪';
  @State currentUserName: string = '';
  @State currentUserSubtitle: string = '';
  @State debugTapCount: number = 0;
  @State debugUnlocked: boolean = false;
  @State activeSection: string = 'overview';
  @State identitySource: string = 'anonymous';

  private apiClient: ApiClient = new ApiClient(RuntimeConfig.getDefaultBackendBaseUrl());

  aboutToAppear(): void {
    this.apiClient = new ApiClient(RuntimeConfig.getDefaultBackendBaseUrl());
    if (RuntimeConfig.shouldAutoHealthCheck()) {
      this.runSilentRuntimeProbe();
      return;
    }
    this.connectionState = RuntimeConfig.shouldUseMockData() ? '服务就绪' : '服务准备中';
  }

  async runSilentRuntimeProbe(): Promise<void> {
    try {
      const req = this.apiClient.buildHealthCheckRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      this.connectionState = resp !== null && resp.status === 200 ? '服务已连接' : '服务待确认';
    } catch (_) {
      this.connectionState = '离线可浏览';
    }
  }

  async signIn(): Promise<void> {
    if (!this.email || !this.password) {
      this.authMessage = '请输入邮箱和密码。';
      return;
    }

    this.authMessage = '正在登录...';
    if (RuntimeConfig.shouldUseMockData()) {
      const mockAccount: MockAccount | null = MockDataStore.authenticate(this.email, this.password);
      if (mockAccount !== null) {
        this.selectedRole = this.normalizeRole(mockAccount.role);
        this.currentUserName = mockAccount.name;
        this.currentUserSubtitle = `${mockAccount.subtitle} · LOCAL_PREVIEW`;
        this.identitySource = 'LOCAL_PREVIEW';
        this.shellMode = ShellMode.APP;
        this.authMessage = '';
        return;
      }
      this.authMessage = '测试账号或密码不正确。';
      return;
    }

    try {
      const req = this.apiClient.buildLoginRequest(this.email, this.password);
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp !== null && resp.status >= 200 && resp.status < 300) {
        const roleValue = resp.body !== null && resp.body.role.length > 0 ? resp.body.role : `${this.selectedRole}`;
        this.selectedRole = this.normalizeRole(roleValue);
        const backendUserId = resp.body !== null && resp.body.user_id.length > 0 ? resp.body.user_id : (resp.body !== null ? resp.body.student_id : '');
        const backendName = resp.body !== null && resp.body.full_name.length > 0 ? resp.body.full_name : backendUserId;
        this.currentUserName = backendName.length > 0 ? backendName : '当前用户';
        this.currentUserSubtitle = `${this.selectedRole} · LIVE_BACKEND_IDENTITY`;
        this.identitySource = 'LIVE_BACKEND_IDENTITY';
        this.shellMode = ShellMode.APP;
        this.authMessage = '';
        return;
      }
      this.authMessage = '登录失败，请检查账号或稍后再试。';
    } catch (_) {
      this.authMessage = '当前无法连接服务，可稍后重试。';
    }
  }

  normalizeRole(role: string): ProductRole {
    if (role === ProductRole.ADMIN) { return ProductRole.ADMIN; }
    if (role === ProductRole.TEACHER) { return ProductRole.TEACHER; }
    return ProductRole.STUDENT;
  }

  unlockDiagnostics(): void {
    this.debugTapCount += 1;
    if (this.debugTapCount >= 5) {
      this.debugUnlocked = true;
    }
  }

  navigateTo(route: string): void {
    this.getUIContext().getRouter().pushUrl({ url: route }).catch(() => {
      this.activeSection = route;
    });
  }

  getRoleTitle(): string {
    if (this.selectedRole === ProductRole.ADMIN) { return '管理控制台'; }
    if (this.selectedRole === ProductRole.TEACHER) { return '教师工作台'; }
    return '学习首页';
  }

  getRoleSubtitle(): string {
    if (this.selectedRole === ProductRole.ADMIN) { return '用户、学期、内容审核与审计治理'; }
    if (this.selectedRole === ProductRole.TEACHER) { return '课堂、任务、资源与考试监控'; }
    return '课程、任务、知识图谱与智能问答';
  }

  getRoleActions(): RoleAction[] {
    if (this.selectedRole === ProductRole.ADMIN) {
      return [
        { label: '用户治理', description: '账号、角色、状态与重置密码', route: 'pages/AdminDashboardPage' },
        { label: '学年学期', description: 'Academic year / semester 管理', route: 'pages/AdminAcademicYearsPage' },
        { label: '内容审核', description: '资源、讨论与审计线索处理', route: 'pages/AdminModerationPage' },
      ];
    }
    if (this.selectedRole === ProductRole.TEACHER) {
      return [
        { label: '课堂看板', description: '课程、学生风险与待批改概览', route: 'features/teacher/dashboard/TeacherDashboardPage' },
        { label: '课程管理', description: '课程、章节、考勤与材料', route: 'features/teacher/courses/TeacherCoursesPage' },
        { label: '任务批改', description: '任务发布、编辑、评分', route: 'features/teacher/tasks/TeacherTasksPage' },
        { label: '考试监控', description: '生成、监考、阅卷与分析', route: 'features/teacher/exams/TeacherExamsMonitorPage' },
      ];
    }
    return [
      { label: '今日学习', description: '课程进度、待办任务与提醒', route: 'pages/DashboardPage' },
      { label: '我的课程', description: '课程、章节、考勤与小组', route: 'pages/CoursesPage' },
      { label: '任务中心', description: '提交、复盘、Socratic 辅导', route: 'pages/TasksPage' },
      { label: '问答与图谱', description: '知识图谱、QA 与资源', route: 'pages/QaPage' },
    ];
  }

  @Builder
  buildBrandHeader(): void {
    Column() {
      Row() {
        Text('Nexus')
          .fontSize(13)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Bold)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor(BRAND_PRIMARY)
          .borderRadius(14)
          .onClick(() => { this.unlockDiagnostics(); })
        Blank()
        Text(this.connectionState)
          .fontSize(12)
          .fontColor(TEXT_MUTED)
      }
      .width('100%')

      Text('Python Data Nexus')
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .fontColor(BRAND_DARK)
        .margin({ top: 22, bottom: 6 })
        .alignSelf(ItemAlign.Start)
      Text('面向学生、教师与管理者的一体化学习平台')
        .fontSize(14)
        .fontColor(TEXT_MUTED)
        .alignSelf(ItemAlign.Start)
    }
    .width('100%')
  }

  @Builder
  buildAuthEntry(): void {
    Scroll() {
      Column() {
        this.buildBrandHeader()

        Column() {
          Text('欢迎回来')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(BRAND_DARK)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })
          TextInput({ text: this.email, placeholder: '邮箱' })
            .type(InputType.Email)
            .height(46)
            .margin({ bottom: 10 })
            .onChange((value: string) => { this.email = value; })
          TextInput({ text: this.password, placeholder: '密码' })
            .type(InputType.Password)
            .height(46)
            .margin({ bottom: 12 })
            .onChange((value: string) => { this.password = value; })

          if (RuntimeConfig.shouldUseMockData()) {
            Text('请输入课堂账号登录。')
              .fontSize(12)
              .fontColor(TEXT_MUTED)
              .margin({ bottom: 12 })
              .alignSelf(ItemAlign.Start)
          }

          Button('登录并进入工作台')
            .width('100%')
            .height(46)
            .fontSize(16)
            .onClick(() => { this.signIn(); })

          Row() {
            Text('注册账号').fontSize(13).fontColor(BRAND_PRIMARY).onClick(() => { this.navigateTo('pages/AuthRegisterPage'); })
            Blank()
            Text('忘记密码').fontSize(13).fontColor(BRAND_PRIMARY).onClick(() => { this.navigateTo('pages/AuthForgotPasswordPage'); })
          }
          .width('100%')
          .margin({ top: 12 })

          if (this.authMessage.length > 0) {
            Text(this.authMessage)
              .fontSize(13)
              .fontColor('#B91C1C')
              .margin({ top: 12 })
          }
        }
        .width('100%')
        .padding(18)
        .backgroundColor(CARD)
        .borderRadius(20)
        .margin({ top: 24 })

        Row() {
          Text('公开课程').fontSize(14).fontColor(BRAND_PRIMARY).onClick(() => { this.navigateTo('pages/PublicCoursesPage'); })
          Text(' · ').fontSize(14).fontColor(TEXT_MUTED)
          Text('学习资源').fontSize(14).fontColor(BRAND_PRIMARY).onClick(() => { this.navigateTo('pages/ResourcesPage'); })
          Text(' · ').fontSize(14).fontColor(TEXT_MUTED)
          Text('隐私条款').fontSize(14).fontColor(BRAND_PRIMARY).onClick(() => { this.navigateTo('pages/LegalPrivacyPage'); })
        }
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .margin({ top: 20 })

        if (this.debugUnlocked) {
          DebugDiagnosticsPanel()
        }
      }
      .width('100%')
      .padding(20)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(SURFACE)
  }

  @Builder
  buildAppHome(): void {
    Scroll() {
      Column() {
        Row() {
          Column() {
            Text(this.getRoleTitle())
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(BRAND_DARK)
            Text(this.getRoleSubtitle())
              .fontSize(13)
              .fontColor(TEXT_MUTED)
              .margin({ top: 4 })
            if (this.currentUserName.length > 0) {
              Text(`${this.currentUserName} · ${this.currentUserSubtitle}`)
                .fontSize(12)
                .fontColor(BRAND_PRIMARY)
                .margin({ top: 6 })
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          Button('退出')
            .fontSize(12)
            .onClick(() => {
              this.shellMode = ShellMode.AUTH;
              this.currentUserName = '';
              this.currentUserSubtitle = '';
              this.identitySource = 'anonymous';
              this.password = '';
            })
        }
        .width('100%')
        .padding({ bottom: 16 })

        this.buildHeroCard()

        this.buildMockDashboard()

        ForEach(this.getRoleActions(), (action: RoleAction) => {
          this.buildActionCard(action)
        })

        if (this.debugUnlocked) {
          DebugDiagnosticsPanel()
        }
      }
      .padding(20)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(SURFACE)
  }

  @Builder
  buildHeroCard(): void {
    Column() {
      Text('今日重点')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .alignSelf(ItemAlign.Start)
      if (this.selectedRole === ProductRole.ADMIN) {
        Text('检查异常登录、内容举报与学期配置。').fontSize(14).fontColor('#DBEAFE').margin({ top: 8 })
      } else if (this.selectedRole === ProductRole.TEACHER) {
        Text('查看课堂风险、待批改任务与考试监控。').fontSize(14).fontColor('#DBEAFE').margin({ top: 8 })
      } else {
        Text('继续课程学习，处理待办任务，查看知识图谱建议。').fontSize(14).fontColor('#DBEAFE').margin({ top: 8 })
      }
    }
    .width('100%')
    .padding(18)
    .backgroundColor(BRAND_PRIMARY)
    .borderRadius(20)
    .margin({ bottom: 16 })
  }


  @Builder
  buildMockDashboard(): void {
    Column() {
      if (!RuntimeConfig.shouldUseMockData()) {
        Text('Live identity session')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(BRAND_DARK)
          .alignSelf(ItemAlign.Start)
        Text('Role entry is based on backend login identity. This shell does not synthesize live metrics; open a role lane page to fetch backend data.')
          .fontSize(13)
          .fontColor(TEXT_MUTED)
          .lineHeight(20)
          .margin({ top: 8 })
        Text(this.identitySource)
          .fontSize(11)
          .fontColor(BRAND_PRIMARY)
          .margin({ top: 8 })
      } else {
        Row() {
        Text('数据概览')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(BRAND_DARK)
        Blank()
        Text(RuntimeConfig.shouldUseMockData() ? 'Ready' : 'Live')
          .fontSize(12)
          .fontColor(TEXT_MUTED)
      }
      .width('100%')
      .margin({ bottom: 10 })

      ForEach(MockDataStore.getMetrics(`${this.selectedRole}`), (metric: MockMetric) => {
        this.buildMetricRow(metric)
      })

      Text('今日动态')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(BRAND_DARK)
        .alignSelf(ItemAlign.Start)
        .margin({ top: 14, bottom: 10 })

        ForEach(MockDataStore.getFeed(`${this.selectedRole}`), (item: MockFeedItem) => {
          this.buildFeedRow(item)
        })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(CARD)
    .borderRadius(18)
    .margin({ bottom: 16 })
  }

  @Builder
  buildMetricRow(metric: MockMetric): void {
    Row() {
      Column() {
        Text(metric.label)
          .fontSize(12)
          .fontColor(TEXT_MUTED)
        Text(metric.trend)
          .fontSize(12)
          .fontColor(TEXT_MUTED)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(metric.value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(BRAND_DARK)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  buildFeedRow(item: MockFeedItem): void {
    Row() {
      Text(item.tag)
        .fontSize(11)
        .fontColor('#FFFFFF')
        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        .backgroundColor(BRAND_PRIMARY)
        .borderRadius(10)
        .margin({ right: 10 })
      Column() {
        Text(item.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(BRAND_DARK)
        Text(item.detail)
          .fontSize(12)
          .fontColor(TEXT_MUTED)
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  buildActionCard(action: RoleAction): void {
    Row() {
      Column() {
        Text(action.label)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(BRAND_DARK)
        Text(action.description)
          .fontSize(13)
          .fontColor(TEXT_MUTED)
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text('进入')
        .fontSize(13)
        .fontColor(BRAND_PRIMARY)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(CARD)
    .borderRadius(16)
    .margin({ bottom: 10 })
    .onClick(() => { this.navigateTo(action.route); })
  }

  build(): void {
    if (this.shellMode === ShellMode.AUTH) {
      this.buildAuthEntry()
    } else {
      this.buildAppHome()
    }
  }
}
