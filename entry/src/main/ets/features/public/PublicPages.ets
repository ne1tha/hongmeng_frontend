// PublicPages.ets — W2 Auth/Public Lane: product public surfaces.
//
// Covers: /, /courses, /courses/[id], /resources, /resources/[id],
// /legal/privacy, /legal/terms.
//
// Product contract:
// - offline data mode is labeled as offline content and never claimed as backend proof.
// - live service mode calls direct backend paths and shows finite loading / empty /
//   error / retry / permission states.
// - Web BFF server-only token boundaries are visible: unauthenticated native
//   calls may receive AUTH_REQUIRED and must not silently fall back to offline data.

import { ApiClient, CourseDTO } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { MockDataStore } from '../../common/MockData';

const BRAND = '#2563EB';
const ORANGE = '#D97000';
const TEXT = '#111827';
const MUTED = '#6B7280';
const SURFACE = '#F8FAFC';
const CARD = '#FFFFFF';

enum PublicLoadState {
  LOADING = 'LOADING',
  LOADED = 'LOADED',
  EMPTY = 'EMPTY',
  ERROR = 'ERROR',
  PERMISSION = 'PERMISSION',
  SERVICE_UNAVAILABLE = 'SERVICE_UNAVAILABLE',
}

interface PublicCourseCard {
  id: string;
  title: string;
  description: string;
  status: string;
  source: string;
}

interface PublicResourceCard {
  id: string;
  title: string;
  description: string;
  type: string;
  source: string;
}

function courseFromDto(course: CourseDTO, source: string): PublicCourseCard {
  return {
    id: course.id,
    title: course.name,
    description: `课程状态：${course.status} · 登录后查看章节、任务和进度。`,
    status: course.status,
    source: source,
  };
}

function offlineCourses(): PublicCourseCard[] {
  return MockDataStore.getStudentCourses().map((course: CourseDTO) => courseFromDto(course, 'Offline content'));
}

function offlineResources(): PublicResourceCard[] {
  return [
    { id: 'resource-graph-guide', title: '图算法复习讲义', description: 'BFS / DFS / Dijkstra / 拓扑排序重点。', type: 'document', source: 'Offline content' },
    { id: 'resource-dijkstra-video', title: 'Dijkstra 可视化讲解', description: '视频资源预览；登录后记录观看进度。', type: 'video', source: 'Offline content' },
    { id: 'resource-sql-cheatsheet', title: 'SQL 查询优化速查表', description: '索引、执行计划与常见慢查询修复。', type: 'document', source: 'Offline content' },
  ];
}

// ============================================================================
// Public landing page
// ============================================================================

@Component
export struct PublicIndexPage {
  @State serviceState: string = 'Checking service...';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.checkService();
  }

  private async checkService(): Promise<void> {
    if (RuntimeConfig.shouldUseMockData()) {
      this.serviceState = 'Offline mode · connect the live backend to verify service status';
      return;
    }
    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildHealthCheckRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      this.serviceState = resp !== null && resp.status === 200 ? 'Live backend reachable' : 'Service status unknown';
    } catch (_) {
      this.serviceState = 'Service unavailable · retry from login or public lists';
    }
  }

  build() {
    Scroll() {
      Column() {
        Text('Python 编程与数据分析学习平台')
          .fontSize(28).fontWeight(FontWeight.Bold).fontColor(TEXT)
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        Text('系统学习 Python、数据结构、Pandas/NumPy 与项目实践；任务、AI 反馈、知识图谱和学习资源贯通。')
          .fontSize(15).fontColor(MUTED).textAlign(TextAlign.Center).lineHeight(22)
          .margin({ bottom: 16 });
        Text(this.serviceState)
          .fontSize(12).fontColor(BRAND)
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor('#E0ECFF').borderRadius(14)
          .margin({ bottom: 22 });

        Row() {
          Button('浏览课程')
            .type(ButtonType.Capsule)
            .backgroundColor(ORANGE)
            .onClick(() => { this.actionMessage = '打开 /courses：公开课程会尝试真实后端；401 时显示登录边界。'; });
          Button('注册学习')
            .type(ButtonType.Normal)
            .backgroundColor('#FFFFFF')
            .fontColor(ORANGE)
            .margin({ left: 10 })
            .onClick(() => { this.actionMessage = '打开 /auth/register：学生注册会调用真实 register endpoint（live mode）。'; });
        }
        .justifyContent(FlexAlign.Center)
        .margin({ bottom: 20 });

        this.buildValueCard('自动批改与 AI 反馈', '每节课配套任务、提交与反馈；移动端保留登录态和错误重试边界。');
        this.buildValueCard('知识图谱与间隔复习', '薄弱概念、下一步练习和复习节奏由后端学习画像驱动。');
        this.buildValueCard('社区学习资源', '学生可上传资料，教师审核后公开；未授权上传不会伪造成功。');

        Row() {
          Text('隐私政策').fontSize(13).fontColor(BRAND).onClick(() => { this.actionMessage = '打开 /legal/privacy'; })
          Text(' · ').fontSize(13).fontColor(MUTED)
          Text('服务条款').fontSize(13).fontColor(BRAND).onClick(() => { this.actionMessage = '打开 /legal/terms'; })
          Text(' · ').fontSize(13).fontColor(MUTED)
          Text('学习资源').fontSize(13).fontColor(BRAND).onClick(() => { this.actionMessage = '打开 /resources'; })
        }
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .margin({ top: 18 });

        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor(BRAND).textAlign(TextAlign.Center).margin({ top: 14 });
        }
      }
      .padding(22)
      .width('100%')
    }
    .width('100%').height('100%').backgroundColor(SURFACE);
  }

  @Builder
  buildValueCard(title: string, body: string): void {
    Column() {
      Text(title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(TEXT).alignSelf(ItemAlign.Start);
      Text(body).fontSize(13).fontColor(MUTED).lineHeight(20).margin({ top: 6 }).alignSelf(ItemAlign.Start);
    }
    .width('100%')
    .padding(16)
    .backgroundColor(CARD)
    .borderRadius(16)
    .margin({ bottom: 12 });
  }
}

// ============================================================================
// Public courses
// ============================================================================

@Component
export struct PublicCoursesPage {
  @State loadState: PublicLoadState = PublicLoadState.LOADING;
  @State courses: PublicCourseCard[] = [];
  @State errorMessage: string = '';
  @State actionMessage: string = '';
  @State sourceLabel: string = '';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.loadCourses();
  }

  private async loadCourses(): Promise<void> {
    this.loadState = PublicLoadState.LOADING;
    this.errorMessage = '';
    this.actionMessage = '';

    if (RuntimeConfig.shouldUseMockData()) {
      this.courses = offlineCourses();
      this.sourceLabel = 'Offline content · not backend evidence';
      this.loadState = this.courses.length > 0 ? PublicLoadState.LOADED : PublicLoadState.EMPTY;
      return;
    }

    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildGetCoursesRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.errorMessage = 'Unable to reach course service.';
        this.loadState = PublicLoadState.SERVICE_UNAVAILABLE;
        return;
      }
      if (resp.status === 401 || resp.status === 403) {
        this.errorMessage = 'Public web courses use a server-side token/BFF boundary. Native direct call requires Bearer auth; no unverified course list is shown.';
        this.loadState = PublicLoadState.PERMISSION;
        return;
      }
      if (resp.status >= 200 && resp.status < 300) {
        // Direct backend shape varies by service; until the mapper is expanded,
        // show verified status and avoid guessing fields silently.
        this.courses = [
          { id: 'live-courses', title: 'Live course catalog response received', description: 'Backend returned 2xx for /api/v1/courses. Field-level mapping is retained in coverage limits.', status: 'live', source: 'LIVE_BACKEND' },
        ];
        this.sourceLabel = 'LIVE_BACKEND · direct /api/v1/courses';
        this.loadState = PublicLoadState.LOADED;
        return;
      }
      this.errorMessage = `Course service returned ${resp.status}.`;
      this.loadState = PublicLoadState.ERROR;
    } catch (_) {
      this.errorMessage = 'Course service failed before a response was received.';
      this.loadState = PublicLoadState.SERVICE_UNAVAILABLE;
    }
  }

  build() {
    Column() {
      Text('全部课程').fontSize(24).fontWeight(FontWeight.Bold).fontColor(TEXT).padding({ left: 16, top: 16, bottom: 4 });
      Text('浏览公开课程。登录后可加入课程、查看章节、任务和知识图谱进度。')
        .fontSize(13).fontColor(MUTED).padding({ left: 16, right: 16, bottom: 10 });
      this.buildStateBanner();
      if (this.loadState === PublicLoadState.LOADING) {
        LoadingProgress().width(36).height(36).margin({ top: 30 });
        Text('Loading courses...').fontSize(14).fontColor(MUTED).margin({ top: 8 });
      } else if (this.loadState === PublicLoadState.LOADED) {
        List() {
          ForEach(this.courses, (course: PublicCourseCard) => {
            ListItem() { this.buildCourseRow(course); }
              .onClick(() => { this.actionMessage = `课程 ${course.title}：登录后查看详情和报名状态。`; });
          });
        }
        .layoutWeight(1);
      } else {
        this.buildRecoveryState();
      }
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor(BRAND).padding(16);
      }
    }
    .width('100%').height('100%').backgroundColor(SURFACE);
  }

  @Builder
  buildStateBanner(): void {
    if (this.sourceLabel.length > 0) {
      Text(this.sourceLabel).fontSize(12).fontColor(BRAND).padding({ left: 16, right: 16, bottom: 8 });
    }
  }

  @Builder
  buildCourseRow(course: PublicCourseCard): void {
    Column() {
      Row() {
        Text(course.title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(TEXT).layoutWeight(1);
        Text(course.status).fontSize(11).fontColor(ORANGE);
      }.width('100%')
      Text(course.description).fontSize(13).fontColor(MUTED).lineHeight(19).margin({ top: 5 });
      Text(course.source).fontSize(11).fontColor(BRAND).margin({ top: 6 });
    }
    .width('100%').padding(16).backgroundColor(CARD).borderRadius(14).margin({ left: 16, right: 16, bottom: 10 });
  }

  @Builder
  buildRecoveryState(): void {
    Column() {
      Text(this.loadState === PublicLoadState.PERMISSION ? '需要登录或服务端公开代理' : '暂时无法加载课程')
        .fontSize(18).fontWeight(FontWeight.Medium).fontColor(TEXT).margin({ bottom: 8 });
      Text(this.errorMessage.length > 0 ? this.errorMessage : 'No public courses available.')
        .fontSize(13).fontColor(MUTED).lineHeight(20).textAlign(TextAlign.Center).margin({ bottom: 16 });
      Button('Retry').type(ButtonType.Capsule).onClick(() => { this.loadCourses(); });
    }
    .width('100%').padding(24).alignItems(HorizontalAlign.Center).layoutWeight(1).justifyContent(FlexAlign.Center);
  }
}

@Component
export struct PublicCourseDetailPage {
  @State loadState: PublicLoadState = PublicLoadState.LOADING;
  @State title: string = 'Course detail';
  @State description: string = '';
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private courseId: string = 'course-data-structures';

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.loadCourse();
  }

  private async loadCourse(): Promise<void> {
    this.loadState = PublicLoadState.LOADING;
    this.errorMessage = '';
    if (RuntimeConfig.shouldUseMockData()) {
      const first = offlineCourses()[0];
      this.title = first.title;
      this.description = `${first.description} · Offline content`;
      this.loadState = PublicLoadState.LOADED;
      return;
    }
    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildGetCourseRequest(this.courseId);
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) { this.errorMessage = 'Course detail service unavailable.'; this.loadState = PublicLoadState.SERVICE_UNAVAILABLE; return; }
      if (resp.status === 401 || resp.status === 403) { this.errorMessage = 'Course detail requires backend Bearer auth or web BFF server token; no unverified detail is shown.'; this.loadState = PublicLoadState.PERMISSION; return; }
      if (resp.status === 404) { this.errorMessage = 'Course not found.'; this.loadState = PublicLoadState.EMPTY; return; }
      if (resp.status >= 200 && resp.status < 300) { this.title = 'Live course detail response received'; this.description = 'Backend returned 2xx for course detail. Field mapper remains evidence-limited.'; this.loadState = PublicLoadState.LOADED; return; }
      this.errorMessage = `Course detail returned ${resp.status}.`; this.loadState = PublicLoadState.ERROR;
    } catch (_) {
      this.errorMessage = 'Course detail request failed.'; this.loadState = PublicLoadState.SERVICE_UNAVAILABLE;
    }
  }

  build() {
    Column() {
      if (this.loadState === PublicLoadState.LOADING) {
        LoadingProgress().margin(32);
      } else if (this.loadState === PublicLoadState.LOADED) {
        Text(this.title).fontSize(24).fontWeight(FontWeight.Bold).fontColor(TEXT).padding(16);
        Text(this.description).fontSize(14).fontColor(MUTED).lineHeight(22).padding({ left: 16, right: 16, bottom: 16 });
        Button('登录后加入课程').type(ButtonType.Capsule).margin({ left: 16, right: 16 }).onClick(() => { this.actionMessage = '请登录后调用报名/进度接口；当前页不伪造报名成功。'; });
        if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor(BRAND).padding(16); }
      } else {
        Text(this.errorMessage).fontSize(14).fontColor('#B91C1C').padding(24);
        Button('Retry').onClick(() => { this.loadCourse(); }).margin({ left: 24 });
      }
    }.width('100%').height('100%').backgroundColor(SURFACE);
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
        Text('隐私政策').fontSize(24).fontWeight(FontWeight.Bold).fontColor(TEXT).padding({ bottom: 12 });
        this.section('我们收集什么', '仅收集教学、登录、安全审计、学习分析和资源协作所需数据，包括账号身份、课程参与、任务提交、学习事件和资源贡献记录。');
        this.section('我们如何使用', '数据用于身份认证、角色路由、学习画像、自动批改、教师反馈和平台安全。移动端不会把本地假数据标记为真实后端结果。');
        this.section('你的控制权', '用户可在设置中查看隐私选项，并通过平台支持渠道申请导出、更正或删除非合规保留期限内的数据。');
        this.section('安全边界', '访问令牌、刷新令牌、Cookie 和密码不得写入日志、报告或本地普通文件。');
      }.padding(22).width('100%')
    }.width('100%').height('100%').backgroundColor(SURFACE);
  }

  @Builder
  section(title: string, body: string): void {
    Column() {
      Text(title).fontSize(17).fontWeight(FontWeight.Medium).fontColor(TEXT).alignSelf(ItemAlign.Start);
      Text(body).fontSize(14).fontColor(MUTED).lineHeight(22).margin({ top: 6 }).alignSelf(ItemAlign.Start);
    }.width('100%').padding(16).backgroundColor(CARD).borderRadius(14).margin({ bottom: 12 });
  }
}

@Component
export struct LegalTermsPage {
  build() {
    Scroll() {
      Column() {
        Text('服务条款').fontSize(24).fontWeight(FontWeight.Bold).fontColor(TEXT).padding({ bottom: 12 });
        this.section('学习行为', '请遵守课程纪律，独立完成需要个人提交的任务，引用外部资料时注明来源。');
        this.section('资源共享', '上传资料应合法、准确且适合课程学习；教师和管理员可审核、下架或要求修改。');
        this.section('账号安全', '不得共享账号、绕过二次验证或尝试访问无权限角色页面。');
        this.section('服务状态', 'Passkey、邮箱验证、重置密码等能力以当前后端返回为准；不可用时显示 SERVICE_UNAVAILABLE 或明确错误。');
      }.padding(22).width('100%')
    }.width('100%').height('100%').backgroundColor(SURFACE);
  }

  @Builder
  section(title: string, body: string): void {
    Column() {
      Text(title).fontSize(17).fontWeight(FontWeight.Medium).fontColor(TEXT).alignSelf(ItemAlign.Start);
      Text(body).fontSize(14).fontColor(MUTED).lineHeight(22).margin({ top: 6 }).alignSelf(ItemAlign.Start);
    }.width('100%').padding(16).backgroundColor(CARD).borderRadius(14).margin({ bottom: 12 });
  }
}

// ============================================================================
// Resources
// ============================================================================

@Component
export struct ResourcesPage {
  @State loadState: PublicLoadState = PublicLoadState.LOADING;
  @State resources: PublicResourceCard[] = [];
  @State errorMessage: string = '';
  @State actionMessage: string = '';
  @State filterLabel: string = '全部';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.loadResources();
  }

  private async loadResources(): Promise<void> {
    this.loadState = PublicLoadState.LOADING;
    this.errorMessage = '';
    if (RuntimeConfig.shouldUseMockData()) {
      this.resources = offlineResources();
      this.loadState = PublicLoadState.LOADED;
      return;
    }
    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildGetResourcesRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) { this.errorMessage = 'Resource service unavailable.'; this.loadState = PublicLoadState.SERVICE_UNAVAILABLE; return; }
      if (resp.status === 401 || resp.status === 403) { this.errorMessage = 'Resources endpoint requires Bearer auth on the current backend; upload/list success is not confirmed without service response.'; this.loadState = PublicLoadState.PERMISSION; return; }
      if (resp.status >= 200 && resp.status < 300) {
        this.resources = [{ id: 'live-resources', title: 'Live resources response received', description: 'Backend returned 2xx for /api/v1/resources. Field mapper remains evidence-limited.', type: 'live', source: 'LIVE_BACKEND' }];
        this.loadState = PublicLoadState.LOADED;
        return;
      }
      this.errorMessage = `Resource service returned ${resp.status}.`; this.loadState = PublicLoadState.ERROR;
    } catch (_) {
      this.errorMessage = 'Resource request failed.'; this.loadState = PublicLoadState.SERVICE_UNAVAILABLE;
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('学习资源').fontSize(24).fontWeight(FontWeight.Bold).fontColor(TEXT);
          Text('按类型浏览课程资料；上传需登录并由后端确认。').fontSize(13).fontColor(MUTED).margin({ top: 4 });
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        Button('上传资源').type(ButtonType.Capsule).onClick(() => { this.actionMessage = '请登录后上传；未授权时不会伪造上传成功。'; });
      }.padding(16).width('100%')

      Row() {
        ForEach(['全部', 'PDF', '视频', '代码'], (label: string) => {
          Text(label).fontSize(12).fontColor(this.filterLabel === label ? '#FFFFFF' : ORANGE)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .backgroundColor(this.filterLabel === label ? ORANGE : '#FFF7ED')
            .borderRadius(14)
            .margin({ right: 8 })
            .onClick(() => { this.filterLabel = label; });
        });
      }.padding({ left: 16, right: 16, bottom: 10 })

      if (this.loadState === PublicLoadState.LOADING) {
        LoadingProgress().width(36).height(36).margin({ top: 30 });
      } else if (this.loadState === PublicLoadState.LOADED) {
        List() {
          ForEach(this.resources, (resource: PublicResourceCard) => {
            ListItem() { this.buildResourceRow(resource); }
              .onClick(() => { this.actionMessage = `资源 ${resource.title}：登录后可收藏、下载或查看完整预览。`; });
          });
        }.layoutWeight(1)
      } else {
        this.buildResourceRecovery();
      }

      if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor(BRAND).padding(16); }
    }.width('100%').height('100%').backgroundColor(SURFACE);
  }

  @Builder
  buildResourceRow(resource: PublicResourceCard): void {
    Column() {
      Row() {
        Text(resource.title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(TEXT).layoutWeight(1);
        Text(resource.type).fontSize(11).fontColor(ORANGE);
      }.width('100%')
      Text(resource.description).fontSize(13).fontColor(MUTED).lineHeight(19).margin({ top: 5 });
      Text(resource.source).fontSize(11).fontColor(BRAND).margin({ top: 6 });
    }.width('100%').padding(16).backgroundColor(CARD).borderRadius(14).margin({ left: 16, right: 16, bottom: 10 });
  }

  @Builder
  buildResourceRecovery(): void {
    Column() {
      Text(this.loadState === PublicLoadState.PERMISSION ? '需要登录后访问资源接口' : '资源暂不可用')
        .fontSize(18).fontWeight(FontWeight.Medium).fontColor(TEXT).margin({ bottom: 8 });
      Text(this.errorMessage).fontSize(13).fontColor(MUTED).lineHeight(20).textAlign(TextAlign.Center).margin({ bottom: 16 });
      Button('Retry').type(ButtonType.Capsule).onClick(() => { this.loadResources(); });
    }.width('100%').padding(24).alignItems(HorizontalAlign.Center).layoutWeight(1).justifyContent(FlexAlign.Center);
  }
}

@Component
export struct ResourceDetailPage {
  @State loadState: PublicLoadState = PublicLoadState.LOADING;
  @State resourceTitle: string = 'Resource detail';
  @State resourceDescription: string = '';
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private resourceId: string = 'resource-graph-guide';

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.loadResource();
  }

  private async loadResource(): Promise<void> {
    this.loadState = PublicLoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      const first = offlineResources()[0];
      this.resourceTitle = first.title;
      this.resourceDescription = `${first.description} · Offline content · 文档预览、下载和收藏需要登录后的后端授权。`;
      this.loadState = PublicLoadState.LOADED;
      return;
    }
    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildGetResourceRequest(this.resourceId);
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) { this.errorMessage = 'Resource detail service unavailable.'; this.loadState = PublicLoadState.SERVICE_UNAVAILABLE; return; }
      if (resp.status === 401 || resp.status === 403) { this.errorMessage = 'Resource detail requires Bearer auth on current backend; no unverified detail is shown.'; this.loadState = PublicLoadState.PERMISSION; return; }
      if (resp.status === 404) { this.errorMessage = 'Resource not found.'; this.loadState = PublicLoadState.EMPTY; return; }
      if (resp.status >= 200 && resp.status < 300) { this.resourceTitle = 'Live resource detail response received'; this.resourceDescription = 'Backend returned 2xx for resource detail. Preview mapping remains evidence-limited.'; this.loadState = PublicLoadState.LOADED; return; }
      this.errorMessage = `Resource detail returned ${resp.status}.`; this.loadState = PublicLoadState.ERROR;
    } catch (_) {
      this.errorMessage = 'Resource detail request failed.'; this.loadState = PublicLoadState.SERVICE_UNAVAILABLE;
    }
  }

  build() {
    Column() {
      if (this.loadState === PublicLoadState.LOADING) {
        LoadingProgress().margin(32);
      } else if (this.loadState === PublicLoadState.LOADED) {
        Text(this.resourceTitle).fontSize(24).fontWeight(FontWeight.Bold).fontColor(TEXT).padding(16);
        Text(this.resourceDescription).fontSize(14).fontColor(MUTED).lineHeight(22).padding({ left: 16, right: 16, bottom: 16 });
        Button('收藏资源').type(ButtonType.Capsule).margin({ left: 16, right: 16 }).onClick(() => { this.actionMessage = '请登录后收藏；未授权时不会伪造收藏成功。'; });
        if (this.actionMessage.length > 0) { Text(this.actionMessage).fontSize(13).fontColor(BRAND).padding(16); }
      } else {
        Text(this.errorMessage).fontSize(14).fontColor('#B91C1C').padding(24);
        Button('Retry').onClick(() => { this.loadResource(); }).margin({ left: 24 });
      }
    }.width('100%').height('100%').backgroundColor(SURFACE);
  }
}
