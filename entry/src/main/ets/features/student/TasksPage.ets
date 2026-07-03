// TasksPage.ets — W2 Student Lane: Tasks list page
//
// ArkUI native tasks listing. Mirrors web app/(app)/tasks/page.tsx (592 LOC).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, TaskDTO } from '../../common/ApiClient';
import { MockDataStore } from '../../common/MockData';
import { RuntimeConfig } from '../../common/RuntimeConfig';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', EMPTY = 'EMPTY', ERROR = 'ERROR' }

@Component
export struct TasksPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State tasks: TaskDTO[] = [];
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.loadTasks();
  }

  private loadTasks(): void {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.tasks = MockDataStore.getStudentTasks();
      this.errorMessage = '';
      if (this.tasks.length > 0) {
        this.loadState = LoadState.LOADED;
      } else {
        this.loadState = LoadState.EMPTY;
      }
      return;
    }

    // In real runtime: GET /api/v1/tasks. Until live backend credentials are
    // injected, render an actionable error instead of spinning forever.
    this.errorMessage = '任务中心需要真实后端连接；当前未配置有效服务。';
    this.loadState = LoadState.ERROR;
  }

  build() {
    Column() {
      Text('Tasks')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .padding({ left: 16, top: 16, bottom: 8 });

      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadTasks(); });
      } else if (this.loadState === LoadState.EMPTY) {
        Text('No tasks assigned.').fontSize(16).fontColor('#999999').padding(32);
      } else {
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 });
        }
        List() {
          ForEach(this.tasks, (task: TaskDTO) => {
            ListItem() {
              Column() {
                Row() {
                  Text(task.title).fontSize(16).fontWeight(FontWeight.Medium);
                  Blank();
                  Text(task.type).fontSize(12).fontColor('#1976D2');
                }
                .width('100%');

                Row() {
                  Text(task.course_id).fontSize(12).fontColor('#999999');
                  Blank();
                  Text(task.deadline ?? 'No deadline').fontSize(12).fontColor('#F57C00');
                }
                .width('100%')
                .margin({ top: 4 });
              }
              .width('100%')
              .padding(16)
              .border({ width: { bottom: 0.5 }, color: '#E0E0E0' });
            }
            .onClick(() => { this.actionMessage = `已选择任务：${task.title}。可返回后进入任务详情继续提交。`; });
          });
        }
      }
    }
    .width('100%').height('100%');
  }
}
