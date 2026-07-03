// StudentSubPages.ets — W2 Student Lane: Course sub-pages + remaining student routes
//
// Collects smaller sub-pages: attendance, groups, progress, sections,
// qa, review, shortcuts, socratic session, knowledge graph, poll.
// Live mode uses StudentLaneApi-backed real paths where confirmed and explicit
// finite fallback states where W2 backend support is absent.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { NativeChartFallback, NativeGraphFallback, StreamingChatFallback, RealtimePollFallback } from '../widgets/WidgetFallbackViews';
import { StudentLaneApi, StudentDataState, StudentBackendBoundary, StudentReviewItem, StudentKgNodeSummary, StudentPollSnapshot } from './StudentLaneApi';

enum SubPageState { LOADING = 'LOADING', LOADED = 'LOADED', EMPTY = 'EMPTY', ERROR = 'ERROR', UNSUPPORTED = 'UNSUPPORTED' }

const MOCK_ATTENDANCE: string[] = ['图论基础 · 出勤', '最短路径实验 · 出勤', '数据库索引专题 · 迟到'];
const MOCK_GROUPS: string[] = ['A 组 · Dijkstra 可视化 · 4 人', 'B 组 · SQL 查询优化 · 3 人', 'C 组 · 知识图谱整理 · 5 人'];
const MOCK_SECTIONS: string[] = ['第一章：图的表示与遍历', '第二章：单源最短路径', '第三章：拓扑排序与关键路径'];
const MOCK_REVIEWS: StudentReviewItem[] = [
  { id: 'review-peer-001', title: '实验三互评 · 等待你查看 2 条建议', courseId: 'course-data-structures', dueAt: 'today', prompt: '阅读同伴建议并标记是否采纳。' },
  { id: 'review-sql-001', title: 'SQL 复盘 · 老师已给出修改意见', courseId: 'course-db', dueAt: 'tomorrow', prompt: '总结索引选择错误原因。' },
  { id: 'review-graph-quiz', title: '图论测验 · 错题已加入复习队列', courseId: 'course-data-structures', dueAt: 'this week', prompt: '复习最短路径相关错题。' },
];
const MOCK_KG_NODES: StudentKgNodeSummary[] = [
  { id: 'kc-dijkstra', label: 'Dijkstra', mastery: 'weak', relationCount: 6 },
  { id: 'kc-relaxation', label: 'Relaxation', mastery: 'emerging', relationCount: 4 },
];

// ============================================================================
// Course Attendance
// ============================================================================

@Component
export struct CourseAttendancePage {
  @State state: SubPageState = SubPageState.LOADING;
  @State records: string[] = [];
  @State message: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadAttendance();
  }

  private loadAttendance(): void {
    this.state = SubPageState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.records = MOCK_ATTENDANCE;
      this.message = '';
      this.state = this.records.length > 0 ? SubPageState.LOADED : SubPageState.EMPTY;
      return;
    }
    this.records = [];
    this.message = 'Attendance requires course/active session parameters and a confirmed student-accessible endpoint. No local attendance rows are shown as live backend data.';
    this.state = SubPageState.UNSUPPORTED;
  }

  build() {
    Column() {
      Text('Attendance').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      if (this.state === SubPageState.LOADING) {
        LoadingProgress();
      } else if (this.state === SubPageState.UNSUPPORTED || this.state === SubPageState.ERROR) {
        Text(this.message).fontSize(14).fontColor('#F57C00').padding(16);
        Button('Retry').onClick(() => { this.loadAttendance(); });
      } else if (this.records.length === 0) {
        Text('No attendance records yet.').fontSize(14).fontColor('#999999').padding(32);
      } else {
        List() {
          ForEach(this.records, (r: string) => {
            ListItem() { Text(r).padding(16); }
          });
        }
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Course Groups
// ============================================================================

@Component
export struct CourseGroupsPage {
  @State state: SubPageState = SubPageState.LOADING;
  @State groups: string[] = [];
  @State message: string = '';

  aboutToAppear(): void { this.loadGroups(); }

  private loadGroups(): void {
    this.state = SubPageState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.groups = MOCK_GROUPS;
      this.message = '';
      this.state = SubPageState.LOADED;
      return;
    }
    this.groups = [];
    this.message = 'Group assignments have no confirmed W2 student backend endpoint; live mode exposes this unsupported state without showing device-only group data.';
    this.state = SubPageState.UNSUPPORTED;
  }

  build() {
    Column() {
      Text('Groups').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      if (this.state === SubPageState.UNSUPPORTED) {
        Text(this.message).fontSize(14).fontColor('#F57C00').padding(16);
      } else {
        List() {
          ForEach(this.groups, (group: string) => {
            ListItem() { Text(group).fontSize(15).padding(16); }
          });
        }
        .width('100%')
        .layoutWeight(1);
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Course Progress (with charts — ECharts widget risk)
// ============================================================================

@Component
export struct CourseProgressPage {
  @State state: SubPageState = SubPageState.LOADING;
  @State message: string = '';

  aboutToAppear(): void {
    if (RuntimeConfig.shouldUseMockData()) {
      this.state = SubPageState.LOADED;
      this.message = 'Offline progress view shown; service analytics require a backend connection.';
    } else {
      this.state = SubPageState.UNSUPPORTED;
      this.message = 'Progress analytics require /api/v1/analytics/student/{student_id}?course_id=... plus route/session ids; no unverified chart is shown as live data.';
    }
  }

  build() {
    Column() {
      Text('Progress').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      if (this.state === SubPageState.UNSUPPORTED) {
        Text(this.message).fontSize(14).fontColor('#F57C00').padding(16);
      } else {
        Text(this.message).fontSize(12).fontColor('#666666').padding({ left: 16, right: 16, bottom: 8 });
        NativeChartFallback();
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Course Sections
// ============================================================================

@Component
export struct CourseSectionsPage {
  @State state: SubPageState = SubPageState.LOADING;
  @State sections: string[] = [];
  @State message: string = '';

  aboutToAppear(): void { this.loadSections(); }

  private loadSections(): void {
    this.state = SubPageState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.sections = MOCK_SECTIONS;
      this.message = '';
      this.state = SubPageState.LOADED;
      return;
    }
    this.sections = [];
    this.message = 'Sections are not exposed as a confirmed student W2 live endpoint; use course detail/task APIs until sections contract is merged.';
    this.state = SubPageState.UNSUPPORTED;
  }

  build() {
    Column() {
      Text('Sections').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      if (this.state === SubPageState.UNSUPPORTED) {
        Text(this.message).fontSize(14).fontColor('#F57C00').padding(16);
      } else {
        List() {
          ForEach(this.sections, (section: string) => {
            ListItem() { Text(section).fontSize(15).padding(16); }
          });
        }
        .width('100%')
        .layoutWeight(1);
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Q&A — Chat/Stream UI
// ============================================================================

@Component
export struct QaPage {
  @State messages: string[] = [];
  @State inputText: string = '';
  @State isStreaming: boolean = false;
  @State boundaryMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.boundaryMessage = this.studentLaneApi.boundaryMessage('qa');
  }

  private sendQuestion(): void {
    const question = this.inputText.trim();
    if (question.length === 0) {
      return;
    }

    this.isStreaming = true;
    let answer = 'Nexus：已收到问题。建议先定位关键词，再查看相关课程、任务和知识图谱节点；如果仍不清楚，可以继续追问具体步骤。';
    if (!RuntimeConfig.shouldUseMockData()) {
      answer = 'Live backend boundary: QA/tutor service is not exposed on W2 lms-core 18001; no local answer is claimed as backend integration.';
    }
    this.messages = [...this.messages, `你：${question}`, answer];
    this.inputText = '';
    this.isStreaming = false;
  }

  build() {
    Column() {
      Text('Q&A').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      StreamingChatFallback();
      if (!RuntimeConfig.shouldUseMockData()) {
        Text(this.boundaryMessage).fontSize(12).fontColor('#F57C00').padding({ left: 16, right: 16, bottom: 8 });
      }
      if (this.messages.length === 0) {
        Text('可以输入课程、任务或知识点问题，例如：Dijkstra 算法为什么要做松弛操作？')
          .fontSize(13)
          .fontColor('#666666')
          .padding({ left: 16, right: 16, top: 12, bottom: 8 });
      } else {
        Scroll() {
          Column() {
            ForEach(this.messages, (message: string) => {
              Text(message)
                .fontSize(14)
                .fontColor(message.startsWith('你：') ? '#111827' : '#2563EB')
                .width('100%')
                .padding(12)
                .backgroundColor(message.startsWith('你：') ? '#F3F4F6' : '#EFF6FF')
                .borderRadius(12)
                .margin({ bottom: 8 });
            });
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8 });
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off);
      }
      Row() {
        TextInput({ placeholder: 'Ask a question...', text: this.inputText })
          .onChange((v: string) => { this.inputText = v; })
          .layoutWeight(1);
        Button('Send').onClick(() => { this.sendQuestion(); });
      }
      .padding(16);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Review
// ============================================================================

@Component
export struct ReviewPage {
  @State state: SubPageState = SubPageState.LOADING;
  @State reviewItems: StudentReviewItem[] = [];
  @State message: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadReviewItems();
  }

  private loadReviewItems(): void {
    this.state = SubPageState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.reviewItems = MOCK_REVIEWS;
      this.message = '';
      this.state = this.reviewItems.length > 0 ? SubPageState.LOADED : SubPageState.EMPTY;
      return;
    }
    // Real backend exists for spaced repetition due reviews, but requires
    // student_id and course_id. This route currently lacks those params in host
    // evidence, so expose a finite missing-context state instead of device-only rows.
    this.reviewItems = [];
    this.message = 'Review queue is backed by /api/v1/spaced-repetition/{student_id}/due?course_id=...; route context is required before live loading.';
    this.state = SubPageState.UNSUPPORTED;
  }

  build() {
    Column() {
      Text('Review').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      if (this.state === SubPageState.UNSUPPORTED) {
        Text(this.message).fontSize(14).fontColor('#F57C00').padding(16);
      } else if (this.reviewItems.length === 0) {
        Text('No due reviews.').fontSize(14).fontColor('#999999').padding(32);
      } else {
        List() {
          ForEach(this.reviewItems, (item: StudentReviewItem) => {
            ListItem() {
              Column() {
                Text(item.title).fontSize(15);
                Text(item.prompt).fontSize(12).fontColor('#666666').margin({ top: 4 });
                Text(item.dueAt).fontSize(11).fontColor('#999999').margin({ top: 4 });
              }.padding(16).width('100%');
            }
          });
        }
        .width('100%')
        .layoutWeight(1);
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Shortcuts (mobile equivalent may differ from keyboard shortcuts)
// ============================================================================

@Component
export struct ShortcutsPage {
  build() {
    Column() {
      Text('Shortcuts').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      Text('Mobile gesture shortcuts and quick actions.')
        .fontSize(14).fontColor('#999999').padding(16);
      Text('No backend endpoint is required for this route.')
        .fontSize(12).fontColor('#666666').padding({ left: 16, right: 16 });
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Socratic Session — SSE streaming
// ============================================================================

@Component
export struct SocraticSessionPage {
  @State sessionId: string = '';
  @State messages: string[] = ['导师：先说说你对“松弛操作”的理解。', '提示：比较当前距离和经过中间节点的新距离。'];
  @State inputText: string = '';
  @State isStreaming: boolean = false;
  @State boundaryMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.boundaryMessage = this.studentLaneApi.boundaryMessage('qa');
  }

  private sendTurn(): void {
    const text = this.inputText.trim();
    if (text.length === 0) {
      return;
    }
    const answer = RuntimeConfig.shouldUseMockData()
      ? '导师：很好，下一步请用一个三节点例子验证这个判断。'
      : 'Live backend boundary: /api/v1/socratic/{session}/respond is not mounted on W2 lms-core 18001; no unverified tutor response emitted.';
    this.messages = [...this.messages, `你：${text}`, answer];
    this.inputText = '';
  }

  build() {
    Column() {
      Text('Socratic Session').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      StreamingChatFallback();
      if (!RuntimeConfig.shouldUseMockData()) {
        Text(this.boundaryMessage).fontSize(12).fontColor('#F57C00').padding({ left: 16, right: 16, bottom: 8 });
      }
      Scroll() {
        Column() {
          ForEach(this.messages, (message: string) => {
            Text(message).fontSize(14).width('100%').padding(12).backgroundColor('#F3F4F6').borderRadius(10).margin({ bottom: 8 });
          });
        }.padding(16).width('100%');
      }.layoutWeight(1);
      Row() {
        TextInput({ text: this.inputText, placeholder: '回答导师的问题...' }).onChange((v: string) => { this.inputText = v; }).layoutWeight(1);
        Button('发送').onClick(() => { this.sendTurn(); });
      }.padding(16);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Knowledge Graph — high-risk widget (G6 canvas → ArkWeb bridge)
// ============================================================================

@Component
export struct KnowledgeGraphPage {
  @State state: SubPageState = SubPageState.LOADING;
  @State nodes: StudentKgNodeSummary[] = [];
  @State message: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadGraph();
  }

  private loadGraph(): void {
    if (RuntimeConfig.shouldUseMockData()) {
      this.nodes = MOCK_KG_NODES;
      this.message = 'Offline knowledge graph view; full canvas interaction requires native or ArkWeb support.';
      this.state = SubPageState.LOADED;
      return;
    }
    this.nodes = [];
    this.message = this.studentLaneApi === null ? 'KG service unavailable.' : this.studentLaneApi.boundaryMessage('knowledgeGraph');
    this.state = SubPageState.UNSUPPORTED;
  }

  build() {
    Column() {
      Text('Knowledge Graph').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      if (this.state === SubPageState.UNSUPPORTED) {
        Text(this.message).fontSize(14).fontColor('#F57C00').padding(16);
      } else {
        Text(this.message).fontSize(12).fontColor('#666666').padding({ left: 16, right: 16, bottom: 8 });
        NativeGraphFallback();
        ForEach(this.nodes, (node: StudentKgNodeSummary) => {
          Text(`${node.label} · ${node.mastery} · ${node.relationCount} links`).fontSize(13).padding({ left: 16, right: 16, top: 4 });
        });
      }
    }.width('100%').height('100%');
  }
}

@Component
export struct KnowledgeGraphDetailPage {
  @State message: string = '';

  aboutToAppear(): void {
    this.message = RuntimeConfig.shouldUseMockData()
      ? 'Offline knowledge graph node detail.'
      : 'Live KG node detail requires lightrag /api/v1/kg/graph or node endpoint; service unavailable on W2 18001.';
  }

  build() {
    Column() {
      Text('Graph Node Detail').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      Text(this.message).fontSize(14).fontColor(RuntimeConfig.shouldUseMockData() ? '#666666' : '#F57C00').padding(16);
      NativeGraphFallback();
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Poll — real-time WebSocket/SSE
// ============================================================================

@Component
export struct PollPage {
  @State question: string = '你认为 Dijkstra 算法最容易出错的步骤是？';
  @State options: string[] = ['初始化距离', '选择未访问最小点', '松弛邻边', '还原路径'];
  @State selectedOption: number = -1;
  @State resultMessage: string = '';
  @State boundaryLabel: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    const row = this.studentLaneApi.getBoundary('poll');
    this.boundaryLabel = row.boundary === StudentBackendBoundary.HARMONY_FALLBACK
      ? 'HARMONY_FALLBACK: /api/lms/poll-events is local/BFF fallback, not live backend parity.'
      : this.studentLaneApi.boundaryMessage('poll');
  }

  build() {
    Column() {
      Text('Poll').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      RealtimePollFallback();
      if (!RuntimeConfig.shouldUseMockData()) {
        Text(this.boundaryLabel).fontSize(12).fontColor('#F57C00').padding({ left: 16, right: 16, bottom: 8 });
      }
      Text(this.question).fontSize(16).fontWeight(FontWeight.Medium).padding(16);
      ForEach(this.options, (option: string, index: number) => {
        Button(option)
          .width('90%')
          .margin({ bottom: 8 })
          .backgroundColor(this.selectedOption === index ? '#2563EB' : '#E5E7EB')
          .fontColor(this.selectedOption === index ? '#FFFFFF' : '#111827')
          .onClick(() => {
            this.selectedOption = index;
            this.resultMessage = RuntimeConfig.shouldUseMockData()
              ? `已投票：${option}。当前结果：松弛邻边 42%，选择最小点 31%。`
              : `已选择：${option}；live backend poll event endpoint is fallback-only, vote not claimed as persisted.`;
          });
      });
      if (this.resultMessage.length > 0) {
        Text(this.resultMessage).fontSize(13).fontColor('#1976D2').padding(16);
      }
    }.width('100%').height('100%');
  }
}
