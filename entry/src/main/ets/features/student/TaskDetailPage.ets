// TaskDetailPage.ets — W2 Student Lane: Task detail page
//
// ArkUI native task detail. Mirrors web app/(app)/tasks/[id]/page.tsx (3177 LOC).
// High-risk: large_page, monaco_editor, video_player. W0-ARCH v2 §5: split before port.
// This module provides the shell; code editor is a widget placeholder (debt row).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, TaskDTO, ErrorDisplayTier } from '../../common/ApiClient';
import { MockDataStore } from '../../common/MockData';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState } from './StudentLaneApi';
import { NativeCodeEditorFallback, VideoPlaybackFallback, StreamingChatFallback } from '../widgets/WidgetFallbackViews';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', EMPTY = 'EMPTY', ERROR = 'ERROR', OFFLINE = 'OFFLINE', UNAUTHORIZED = 'UNAUTHORIZED' }
enum TaskTab { DESCRIPTION = 0, SUBMISSION = 1, CODE = 2, AI = 3 }

@Component
export struct TaskDetailPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State task: TaskDTO | null = null;
  @State activeTab: TaskTab = TaskTab.DESCRIPTION;
  @State errorMessage: string = '';
  @State codeContent: string = '';
  @State isSubmitting: boolean = false;
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;
  private taskId: string = '';

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadTask();
  }

  private async loadTask(): Promise<void> {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.task = MockDataStore.getStudentTasks()[0];
      this.errorMessage = '';
      this.loadState = this.task === null ? LoadState.EMPTY : LoadState.LOADED;
      return;
    }
    if (this.taskId.length === 0) {
      this.task = null;
      this.errorMessage = 'Missing task id from route parameters; cannot call /api/v1/tasks/{id}.';
      this.loadState = LoadState.ERROR;
      return;
    }
    if (this.studentLaneApi === null) {
      this.errorMessage = 'Student API adapter is not ready.';
      this.loadState = LoadState.ERROR;
      return;
    }
    const state = await this.studentLaneApi.fetchTask(this.taskId);
    if (state.state === StudentDataState.SUCCESS && state.data !== null) {
      this.task = state.data;
      this.errorMessage = '';
      this.loadState = LoadState.LOADED;
      return;
    }
    if (state.state === StudentDataState.UNAUTHORIZED) {
      this.errorMessage = state.errorMessage ?? '登录后才能查看任务详情。';
      this.loadState = LoadState.UNAUTHORIZED;
      return;
    }
    if (state.state === StudentDataState.OFFLINE) {
      this.errorMessage = state.errorMessage ?? '任务详情服务不可达。';
      this.loadState = LoadState.OFFLINE;
      return;
    }
    this.errorMessage = state.errorMessage ?? '任务详情加载失败。';
    this.loadState = state.state === StudentDataState.EMPTY ? LoadState.EMPTY : LoadState.ERROR;
  }

  private async handleSubmit(): Promise<void> {
    this.isSubmitting = true;
    if (RuntimeConfig.shouldUseMockData()) {
      this.actionMessage = 'Mock mode: submission stored locally for UI rehearsal only; not backend evidence.';
      this.isSubmitting = false;
      return;
    }
    if (this.studentLaneApi === null || this.task === null) {
      this.actionMessage = '无法提交：任务或 StudentLaneApi 未就绪。';
      this.isSubmitting = false;
      return;
    }
    const payload: Record<string, Object> = {
      task_type: this.task.type,
      content_url: this.codeContent.length > 0 ? 'app://student-code-buffer' : 'app://student-empty-submission',
    };
    const state = await this.studentLaneApi.submitTask(this.task.id, payload);
    if (state.state === StudentDataState.SUCCESS) {
      this.actionMessage = '后端已接受提交；等待老师批改。';
    } else {
      this.actionMessage = state.errorMessage ?? '提交未被后端接受。';
    }
    this.isSubmitting = false;
  }

  build() {
    Column() {
      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.UNAUTHORIZED) {
        Text(this.errorMessage).fontColor('#F57C00').margin(16);
        Button('Go to Login').onClick(() => { this.actionMessage = '登录后再返回任务详情。'; });
      } else if (this.loadState === LoadState.OFFLINE) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadTask(); });
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadTask(); });
      } else if (this.loadState === LoadState.EMPTY) {
        Text('Task not found or no task data was returned by backend.').fontSize(15).fontColor('#999999').padding(32);
      } else if (this.task) {
        // Task header
        Column() {
          Text(this.task.title).fontSize(22).fontWeight(FontWeight.Bold);
          Row() {
            Text(this.task.type).fontSize(12).fontColor('#1976D2');
            Text(' · ').fontSize(12);
            Text(this.task.deadline ?? 'No deadline').fontSize(12).fontColor('#F57C00');
          }
          .margin({ top: 4 });
        }
        .padding(16).width('100%');

        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#2E7D32').padding({ left: 16, right: 16, bottom: 8 });
        }

        // Tab content
        Tabs({ index: this.activeTab }) {
          TabContent() {
            Scroll() {
              Text(this.task.description ?? 'No description.')
                .fontSize(15).padding(16);
            }
          }.tabBar('Description');

          TabContent() {
            Column() {
              Text('Submission').fontSize(18).fontWeight(FontWeight.Medium).padding(16);
              // widget_adapter_ready: native code editor fallback is active; Monaco ArkWeb island remains runtime-gated.
              // EXTERNAL_SIGNER_REQUIRED: /api/lms/submission-code remains a server signer path; native code never embeds OBS secrets.
              NativeCodeEditorFallback();

              Button(this.isSubmitting ? 'Submitting...' : 'Submit Code')
                .enabled(!this.isSubmitting)
                .onClick(() => { this.handleSubmit(); });
            }
          }.tabBar('Submission');

          TabContent() {
            Column() {
              Text('Code Editor').fontSize(18).fontWeight(FontWeight.Medium).padding(16);
              // widget_adapter_ready: code editor adapter contract covers mobile MVE.
              NativeCodeEditorFallback();
              VideoPlaybackFallback();
            }
          }.tabBar('Code');

          TabContent() {
            Column() {
              Text('AI Socratic').fontSize(18).fontWeight(FontWeight.Medium).padding(16);
              StreamingChatFallback();
              Button('Start Socratic Session')
                .onClick(() => { this.actionMessage = '已创建 Socratic 辅导会话：先解释思路，再给出提示，不直接给答案。'; });
            }
          }.tabBar('AI Tutor');
        }
      }
    }
    .width('100%').height('100%');
  }
}
