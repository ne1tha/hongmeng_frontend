// DiscussPage.ets — W2 Student Lane: Discuss/forum page
//
// ArkUI native discuss. Mirrors web app/(app)/discuss/page.tsx (968 LOC).
// Also covers discuss questions/[id] and threads/[id] sub-pages.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState, StudentBackendBoundary } from './StudentLaneApi';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', EMPTY = 'EMPTY', ERROR = 'ERROR', UNSUPPORTED = 'UNSUPPORTED' }

interface ForumThread {
  id: string;
  title: string;
  author: string;
  repliesCount: number;
  createdAt: string;
  lastActivity: string;
  tags: string[];
}

const MOCK_THREADS: ForumThread[] = [
  {
    id: 'thread-graph-relax',
    title: 'Dijkstra 松弛操作总是看不懂，怎么判断更新距离？',
    author: '林同学',
    repliesCount: 6,
    createdAt: '2026-07-03',
    lastActivity: '10 分钟前',
    tags: ['图论', '最短路径'],
  },
  {
    id: 'thread-sql-index',
    title: 'SQL 索引为什么有时没有被查询计划使用？',
    author: '陈同学',
    repliesCount: 3,
    createdAt: '2026-07-02',
    lastActivity: '1 小时前',
    tags: ['数据库', '查询优化'],
  },
];

@Component
export struct DiscussPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State threads: ForumThread[] = [];
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadDiscussions();
  }

  private loadDiscussions(): void {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.threads = MOCK_THREADS;
      this.errorMessage = '';
      if (this.threads.length > 0) {
        this.loadState = LoadState.LOADED;
      } else {
        this.loadState = LoadState.EMPTY;
      }
      return;
    }

    // Contract-backed boundary: web discuss uses communityApi against the
    // community/discussion service. W2 live backend 18001 is lms-core only;
    // direct probes return 404, so show a finite SERVICE_UNAVAILABLE state.
    if (this.studentLaneApi !== null) {
      const boundary = this.studentLaneApi.getBoundary('discuss');
      if (boundary.boundary === StudentBackendBoundary.SERVICE_UNAVAILABLE) {
        this.errorMessage = this.studentLaneApi.boundaryMessage('discuss');
        this.threads = [];
        this.loadState = LoadState.UNSUPPORTED;
        return;
      }
    }
    this.errorMessage = 'Discussion service unavailable in live backend mode.';
    this.threads = [];
    this.loadState = LoadState.UNSUPPORTED;
  }

  build() {
    Column() {
      Text('Discuss')
        .fontSize(24).fontWeight(FontWeight.Bold)
        .padding({ left: 16, top: 16, bottom: 8 });

      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.UNSUPPORTED) {
        Text(this.errorMessage).fontColor('#F57C00').margin(16);
        Text('No app-local discussion data is shown as backend integration in live mode.')
          .fontSize(12).fontColor('#666666').padding({ left: 16, right: 16 });
        Button('Retry service').onClick(() => { this.loadDiscussions(); });
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadDiscussions(); });
      } else if (this.loadState === LoadState.EMPTY) {
        Text('No discussions yet. Start one!')
          .fontSize(16).fontColor('#999999').padding(32);
      } else {
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 });
        }
        List() {
          ForEach(this.threads, (thread: ForumThread) => {
            ListItem() {
              Column() {
                Text(thread.title).fontSize(16).fontWeight(FontWeight.Medium);
                Row() {
                  Text(thread.author).fontSize(12).fontColor('#999999');
                  Text(` · ${thread.repliesCount} replies`).fontSize(12).fontColor('#999999');
                  Text(` · ${thread.lastActivity}`).fontSize(12).fontColor('#999999');
                }
                .margin({ top: 4 });

                if (thread.tags.length > 0) {
                  Row() {
                    ForEach(thread.tags, (tag: string) => {
                      Text(tag)
                        .fontSize(11).fontColor('#1976D2')
                        .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                        .backgroundColor('#E3F2FD').borderRadius(4)
                        .margin({ right: 4 });
                    });
                  }
                  .margin({ top: 4 });
                }
              }
              .width('100%').padding(16)
              .border({ width: { bottom: 0.5 }, color: '#E0E0E0' });
            }
            .onClick(() => { this.actionMessage = `已打开讨论预览：${thread.title}`; });
          });
        }
      }
    }
    .width('100%').height('100%');
  }
}
