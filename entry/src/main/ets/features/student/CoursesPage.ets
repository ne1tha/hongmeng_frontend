// CoursesPage.ets — W2 Student Lane: Courses list page
//
// ArkUI native courses listing. Mirrors web app/(app)/courses (auth-gated)
// and app/(public)/courses/page.tsx.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, CourseDTO, ErrorDisplayTier } from '../../common/ApiClient';
import { AuthClient } from '../../common/AuthClient';
import { MockDataStore } from '../../common/MockData';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState } from './StudentLaneApi';

enum LoadState {
  LOADING = 'LOADING',
  LOADED = 'LOADED',
  EMPTY = 'EMPTY',
  ERROR = 'ERROR',
  OFFLINE = 'OFFLINE',
  UNAUTHORIZED = 'UNAUTHORIZED',
}

@Component
export struct CoursesPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State courses: CourseDTO[] = [];
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private authClient: AuthClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.authClient = new AuthClient(this.apiClient);
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadCourses();
  }

  private async loadCourses(): Promise<void> {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.courses = MockDataStore.getStudentCourses();
      this.errorMessage = '';
      if (this.courses.length > 0) {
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

    const state = await this.studentLaneApi.fetchCourses();
    if (state.state === StudentDataState.SUCCESS || state.state === StudentDataState.EMPTY) {
      this.courses = state.data === null ? [] : state.data;
      this.errorMessage = '';
      this.loadState = this.courses.length > 0 ? LoadState.LOADED : LoadState.EMPTY;
      return;
    }
    if (state.state === StudentDataState.UNAUTHORIZED) {
      this.courses = [];
      this.errorMessage = state.errorMessage ?? '登录后才能加载课程。';
      this.loadState = LoadState.UNAUTHORIZED;
      return;
    }
    if (state.state === StudentDataState.OFFLINE) {
      this.courses = [];
      this.errorMessage = state.errorMessage ?? '课程服务不可达，请稍后重试。';
      this.loadState = LoadState.OFFLINE;
      return;
    }
    this.courses = [];
    this.errorMessage = state.errorMessage ?? '课程列表加载失败。';
    this.loadState = LoadState.ERROR;
  }

  build() {
    Column() {
      Text('Courses')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .padding({ left: 16, top: 16, bottom: 8 });

      if (this.loadState === LoadState.LOADING) {
        LoadingProgress().width(36).height(36);
        Text('Loading courses...').fontSize(14).fontColor('#999999').margin({ top: 8 });
      } else if (this.loadState === LoadState.UNAUTHORIZED) {
        Text(this.errorMessage).fontColor('#F57C00').margin(16);
        Button('Go to Login').onClick(() => { this.actionMessage = '请先登录，再返回课程页刷新。'; });
      } else if (this.loadState === LoadState.OFFLINE) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadCourses(); });
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadCourses(); });
      } else if (this.loadState === LoadState.EMPTY) {
        Text('No courses available.')
          .fontSize(16).fontColor('#999999').padding(32);
      } else {
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 });
        }
        List() {
          ForEach(this.courses, (course: CourseDTO) => {
            ListItem() {
              Row() {
                Column() {
                  Text(course.name).fontSize(16).fontWeight(FontWeight.Medium);
                  Text(course.status).fontSize(12).fontColor('#999999');
                }
                .alignItems(HorizontalAlign.Start);
                Blank();
                Image($r('app.media.ic_arrow_right')).width(24).height(24);
              }
              .width('100%')
              .padding(16)
              .border({ width: { bottom: 0.5 }, color: '#E0E0E0' });
            }
            .onClick(() => { this.actionMessage = `已选择课程：${course.name}。请返回后进入课程详情或继续浏览列表。`; });
          });
        }
        .scrollBar(BarState.Off);
      }
    }
    .width('100%')
    .height('100%');
  }
}

// Public courses listing — unauthenticated view
@Component
export struct PublicCoursesPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State courses: CourseDTO[] = [];
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    // Public listing may use different endpoint or show limited data
    this.loadCourses();
  }

  private async loadCourses(): Promise<void> {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.courses = MockDataStore.getStudentCourses();
      if (this.courses.length > 0) {
        this.loadState = LoadState.LOADED;
      } else {
        this.loadState = LoadState.EMPTY;
      }
      return;
    }

    if (this.studentLaneApi === null) {
      this.courses = [];
      this.loadState = LoadState.ERROR;
      return;
    }
    // Real runtime: GET /api/v1/courses via ApiClient. W2 probes show this
    // endpoint is auth-gated, so live unauthenticated users see a finite
    // permission state instead of local fake courses.
    const state = await this.studentLaneApi.fetchCourses();
    this.courses = state.data === null ? [] : state.data;
    if (state.state === StudentDataState.SUCCESS && this.courses.length > 0) {
      this.loadState = LoadState.LOADED;
    } else if (state.state === StudentDataState.UNAUTHORIZED) {
      this.loadState = LoadState.UNAUTHORIZED;
    } else if (state.state === StudentDataState.OFFLINE) {
      this.loadState = LoadState.OFFLINE;
    } else {
      this.loadState = LoadState.EMPTY;
    }
  }

  build() {
    Column() {
      Text('Explore Courses')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .padding({ left: 16, top: 16, bottom: 8 });

      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else {
        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 });
        }
        List() {
          ForEach(this.courses, (course: CourseDTO) => {
            ListItem() {
              Row() {
                Text(course.name).fontSize(16);
                Blank();
                Image($r('app.media.ic_arrow_right')).width(24).height(24);
              }
              .width('100%').padding(16);
            }
            .onClick(() => { this.actionMessage = `公开课程试看：${course.name}。登录后可加入课程。`; });
          });
        }
      }
    }
    .width('100%').height('100%');
  }
}
