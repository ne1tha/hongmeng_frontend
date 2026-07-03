// TasksPage.ets — W2 Student Lane: Tasks list page
//
// ArkUI native tasks listing. Mirrors web app/(app)/tasks/page.tsx (592 LOC).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, TaskDTO } from '../../common/ApiClient';
import { MockDataStore } from '../../common/MockData';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState } from './StudentLaneApi';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', EMPTY = 'EMPTY', ERROR = 'ERROR', OFFLINE = 'OFFLINE', UNAUTHORIZED = 'UNAUTHORIZED' }

@Component
export struct TasksPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State tasks: TaskDTO[] = [];
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadTasks();
  }

  private async loadTasks(): Promise<void> {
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

    if (this.studentLaneApi === null) {
      this.errorMessage = 'Student API adapter is not ready.';
      this.loadState = LoadState.ERROR;
      return;
    }

    // Web parity: tasks page first loads enrolled courses, then fetches
    // /api/v1/tasks?course_id=... for each course. Direct /api/v1/tasks without
    // course_id is a 422 by backend contract, so do not call it as a fake global list.
    const coursesState = await this.studentLaneApi.fetchCourses();
    if (coursesState.state === StudentDataState.UNAUTHORIZED) {
      this.tasks = [];
      this.errorMessage = coursesState.errorMessage ?? '登录后才能加载任务。';
      this.loadState = LoadState.UNAUTHORIZED;
      return;
    }
    if (coursesState.state === StudentDataState.OFFLINE) {
      this.tasks = [];
      this.errorMessage = coursesState.errorMessage ?? '任务服务不可达。';
      this.loadState = LoadState.OFFLINE;
      return;
    }
    if (coursesState.state === StudentDataState.ERROR) {
      this.tasks = [];
      this.errorMessage = coursesState.errorMessage ?? '无法加载课程，任务列表未请求。';
      this.loadState = LoadState.ERROR;
      return;
    }
    const courses = coursesState.data === null ? [] : coursesState.data;
    const tasksState = await this.studentLaneApi.fetchTasksAcrossCourses(courses);
    this.tasks = tasksState.data === null ? [] : tasksState.data;
    if (tasksState.state === StudentDataState.SUCCESS) {
      this.errorMessage = '';
      this.loadState = this.tasks.length > 0 ? LoadState.LOADED : LoadState.EMPTY;
      return;
    }
    if (tasksState.state === StudentDataState.EMPTY) {
      this.errorMessage = '';
      this.loadState = LoadState.EMPTY;
      return;
    }
    this.errorMessage = tasksState.errorMessage ?? '任务列表加载失败。';
    this.loadState = tasksState.state === StudentDataState.OFFLINE ? LoadState.OFFLINE : LoadState.ERROR;
  }

  build() {
    Column() {
      Text('Tasks')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .padding({ left: 16, top: 16, bottom: 8 });

      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.UNAUTHORIZED) {
        Text(this.errorMessage).fontColor('#F57C00').margin(16);
        Button('Go to Login').onClick(() => { this.actionMessage = '请先登录，再返回任务中心刷新。'; });
      } else if (this.loadState === LoadState.OFFLINE) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadTasks(); });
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
