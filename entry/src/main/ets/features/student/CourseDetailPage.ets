// CourseDetailPage.ets — W2 Student Lane: Course detail page
//
// ArkUI native course detail with sub-navigation tabs.
// Mirrors web app/(app)/courses/[id]/page.tsx.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, CourseDTO } from '../../common/ApiClient';
import { MockDataStore } from '../../common/MockData';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState } from './StudentLaneApi';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', EMPTY = 'EMPTY', ERROR = 'ERROR', OFFLINE = 'OFFLINE', UNAUTHORIZED = 'UNAUTHORIZED' }

@Component
export struct CourseDetailPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State course: CourseDTO | null = null;
  @State selectedTab: number = 0;
  @State errorMessage: string = '';
  @State actionMessage: string = '';
  @State tasksCount: number = 0;

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;
  private courseId: string = '';

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadCourse();
  }

  private async loadCourse(): Promise<void> {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.course = MockDataStore.getStudentCourses()[0];
      this.tasksCount = MockDataStore.getStudentTasks().length;
      this.errorMessage = '';
      this.loadState = this.course === null ? LoadState.EMPTY : LoadState.LOADED;
      return;
    }
    if (this.courseId.length === 0) {
      this.course = null;
      this.errorMessage = 'Missing course id from route parameters; cannot call /api/v1/courses/{id}.';
      this.loadState = LoadState.ERROR;
      return;
    }
    if (this.studentLaneApi === null) {
      this.errorMessage = 'Student API adapter is not ready.';
      this.loadState = LoadState.ERROR;
      return;
    }
    const state = await this.studentLaneApi.fetchCourse(this.courseId);
    if (state.state === StudentDataState.SUCCESS && state.data !== null) {
      this.course = state.data;
      const taskState = await this.studentLaneApi.fetchTasksForCourse(this.courseId);
      this.tasksCount = taskState.data === null ? 0 : taskState.data.length;
      this.errorMessage = '';
      this.loadState = LoadState.LOADED;
      return;
    }
    if (state.state === StudentDataState.UNAUTHORIZED) {
      this.errorMessage = state.errorMessage ?? '登录后才能查看课程详情。';
      this.loadState = LoadState.UNAUTHORIZED;
      return;
    }
    if (state.state === StudentDataState.OFFLINE) {
      this.errorMessage = state.errorMessage ?? '课程详情服务不可达。';
      this.loadState = LoadState.OFFLINE;
      return;
    }
    this.errorMessage = state.errorMessage ?? '课程详情加载失败。';
    this.loadState = state.state === StudentDataState.EMPTY ? LoadState.EMPTY : LoadState.ERROR;
  }

  build() {
    Column() {
      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.UNAUTHORIZED) {
        Text(this.errorMessage).fontColor('#F57C00').margin(16);
        Button('Go to Login').onClick(() => { this.actionMessage = '登录后再返回课程详情。'; });
      } else if (this.loadState === LoadState.OFFLINE) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadCourse(); });
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadCourse(); });
      } else if (this.loadState === LoadState.EMPTY) {
        Text('Course not found or no course data was returned by backend.').fontSize(15).fontColor('#999999').padding(32);
      } else if (this.course) {
        // Course header
        Column() {
          Text(this.course.name)
            .fontSize(22).fontWeight(FontWeight.Bold);
          Text(this.course.status)
            .fontSize(14).fontColor('#999999');
          Text(`Backend task rows for this course: ${this.tasksCount}`)
            .fontSize(12).fontColor('#666666').margin({ top: 4 });
        }
        .padding(16).width('100%');

        // Sub-navigation tabs
        Tabs({ index: this.selectedTab }) {
          TabContent() {
            // Sections tab
            List() {
              ListItem() {
                Row() {
                  Text('Sections').fontSize(16); Blank();
                  Image($r('app.media.ic_arrow_right')).width(24).height(24);
                }
                .width('100%').padding(16);
              }
              .onClick(() => { this.actionMessage = '章节数据当前无独立学生端后端；请使用课程内容区或等待 sections endpoint 接入。'; });
            }
          }.tabBar('Content');

          TabContent() {
            // Attendance tab
            Text('Attendance records').padding(16);
          }.tabBar('Attendance');

          TabContent() {
            // Groups tab
            Text('Group assignments').padding(16);
          }.tabBar('Groups');

          TabContent() {
            // Progress tab
            Text('Your progress').padding(16);
          }.tabBar('Progress');
        }
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding(16);
        }
      }
    }
    .width('100%').height('100%');
  }
}
