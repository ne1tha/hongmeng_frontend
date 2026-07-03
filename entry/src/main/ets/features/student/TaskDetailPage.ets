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
import { NativeCodeEditorFallback, VideoPlaybackFallback, StreamingChatFallback } from '../widgets/WidgetFallbackViews';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', ERROR = 'ERROR' }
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

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.loadTask();
  }

  private loadTask(): void {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.task = MockDataStore.getStudentTasks()[0];
      this.errorMessage = '';
      this.loadState = LoadState.LOADED;
      return;
    }
    this.errorMessage = '任务详情需要真实后端连接；当前未配置有效服务。';
    this.loadState = LoadState.ERROR;
  }

  private handleSubmit(): void {
    this.isSubmitting = true;
    // In real runtime: POST /api/v1/tasks/{taskId}/submit
    // or POST /api/lms/submit-code
    this.actionMessage = '提交成功。老师端将看到一条待批改记录。';
    this.isSubmitting = false;
  }

  build() {
    Column() {
      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadTask(); });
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
