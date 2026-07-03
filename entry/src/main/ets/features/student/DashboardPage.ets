// DashboardPage.ets — W2 Student Lane: Dashboard page
//
// ArkUI native dashboard. Mirrors web app/(app)/dashboard/page.tsx (2290 LOC).
// W0-ARCH v2 §5: split into ~6-8 smaller screens before port.
// This module provides the shell + sub-components for the split dashboard.
//
// Risk factors: large_page, localStorage, fetch, framer_motion.
// localStorage → TokenStore; framer_motion → native animation APIs (W0-ARCH v2 §5).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, StudentDTO, CourseDTO, TaskDTO } from '../../common/ApiClient';
import { AuthClient, MeHydrationStatus } from '../../common/AuthClient';
import { MockDataStore } from '../../common/MockData';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { StudentLaneApi, StudentDataState, StudentDashboardSnapshot } from './StudentLaneApi';

// ============================================================================
// Dashboard sub-sections (split from massive 2290 LOC web page)
// ============================================================================

// Section: Welcome / profile card
@Component
export struct DashboardWelcomeCard {
  @Prop student: StudentDTO | null;

  build() {
    Column() {
      Text(`Welcome, ${this.student?.email?.split('@')[0] ?? 'Student'}`)
        .fontSize(22)
        .fontWeight(FontWeight.Bold);
      if (this.student) {
        Text(`Trust: ${this.student.trust_level} · Rep: ${this.student.reputation_score}`)
          .fontSize(12)
          .fontColor('#999999');
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#F5F7FA')
    .borderRadius(12);
  }
}

// Section: Quick stats grid
@Component
export struct DashboardStatsGrid {
  @Prop courseCount: number = 0;
  @Prop taskCount: number = 0;
  @Prop notificationCount: number = 0;

  build() {
    Grid() {
      GridItem() {
        Column() {
          Text(`${this.courseCount}`).fontSize(24).fontWeight(FontWeight.Bold);
          Text('Courses').fontSize(12).fontColor('#999999');
        }
        .padding(12)
      }
      GridItem() {
        Column() {
          Text(`${this.taskCount}`).fontSize(24).fontWeight(FontWeight.Bold);
          Text('Tasks').fontSize(12).fontColor('#999999');
        }
        .padding(12)
      }
      GridItem() {
        Column() {
          Text(`${this.notificationCount}`).fontSize(24).fontWeight(FontWeight.Bold);
          Text('Alerts').fontSize(12).fontColor('#999999');
        }
        .padding(12)
      }
    }
    .columnsTemplate('1fr 1fr 1fr')
    .rowsGap(8)
    .columnsGap(8)
    .margin({ top: 16 });
  }
}

// Section: Recent courses list
@Component
export struct DashboardRecentCourses {
  @Prop courses: CourseDTO[] = [];

  build() {
    Column() {
      Text('My Courses')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 8 });

      if (this.courses.length === 0) {
        Text('No courses yet.')
          .fontSize(14)
          .fontColor('#999999')
          .padding(24);
      } else {
        ForEach(this.courses, (course: CourseDTO) => {
          Row() {
            Text(course.name).fontSize(16);
            Blank();
            Text(course.status).fontSize(12).fontColor('#999999');
          }
          .width('100%')
          .padding(12)
          .border({ width: { bottom: 0.5 }, color: '#E0E0E0' });
        });
      }
    }
    .margin({ top: 16 });
  }
}

// Section: Upcoming deadlines
@Component
export struct DashboardUpcomingTasks {
  @Prop tasks: TaskDTO[] = [];

  build() {
    Column() {
      Text('Upcoming Deadlines')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 8 });

      if (this.tasks.length === 0) {
        Text('No upcoming deadlines.')
          .fontSize(14)
          .fontColor('#999999')
          .padding(24);
      } else {
        ForEach(this.tasks, (task: TaskDTO) => {
          Row() {
            Column() {
              Text(task.title).fontSize(15);
              Text(task.deadline ?? 'No deadline').fontSize(12).fontColor('#999999');
            }
            .alignItems(HorizontalAlign.Start);
          }
          .width('100%')
          .padding(12)
          .border({ width: { bottom: 0.5 }, color: '#E0E0E0' });
        });
      }
    }
    .margin({ top: 16 });
  }
}

// ============================================================================
// Dashboard page — composite shell
// ============================================================================

enum DashboardLoadState {
  LOADING = 'LOADING',
  LOADED = 'LOADED',
  EMPTY = 'EMPTY',
  ERROR = 'ERROR',
  STALE = 'STALE',
  OFFLINE = 'OFFLINE',
  UNAUTHORIZED = 'UNAUTHORIZED',
}

@Component
export struct DashboardPage {
  @State loadState: DashboardLoadState = DashboardLoadState.LOADING;
  @State student: StudentDTO | null = null;
  @State courses: CourseDTO[] = [];
  @State tasks: TaskDTO[] = [];
  @State errorMessage: string = '';

  private apiClient: ApiClient | null = null;
  private authClient: AuthClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.authClient = new AuthClient(this.apiClient);
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadDashboard();
  }

  private async loadDashboard(): Promise<void> {
    this.loadState = DashboardLoadState.LOADING;

    if (RuntimeConfig.shouldUseMockData()) {
      this.student = MockDataStore.getStudentProfile();
      this.courses = MockDataStore.getStudentCourses();
      this.tasks = MockDataStore.getStudentTasks();
      this.errorMessage = '';
      this.loadState = this.courses.length === 0 && this.tasks.length === 0 ? DashboardLoadState.EMPTY : DashboardLoadState.LOADED;
      return;
    }

    const meState = this.authClient?.getMeHydration();
    if (meState?.status === MeHydrationStatus.STALE_SHOWN) {
      this.loadState = DashboardLoadState.STALE;
      return;
    }

    if (this.studentLaneApi === null) {
      this.errorMessage = 'Student API adapter is not ready.';
      this.loadState = DashboardLoadState.ERROR;
      return;
    }

    const state = await this.studentLaneApi.fetchDashboard();
    if (state.state === StudentDataState.SUCCESS || state.state === StudentDataState.EMPTY) {
      const snapshot: StudentDashboardSnapshot | null = state.data;
      this.student = snapshot === null ? null : snapshot.profile;
      this.courses = snapshot === null ? [] : snapshot.courses;
      this.tasks = snapshot === null ? [] : snapshot.tasks;
      this.errorMessage = '';
      this.loadState = state.state === StudentDataState.EMPTY ? DashboardLoadState.EMPTY : DashboardLoadState.LOADED;
      return;
    }
    if (state.state === StudentDataState.UNAUTHORIZED) {
      this.errorMessage = state.errorMessage ?? 'Please sign in to load the dashboard.';
      this.loadState = DashboardLoadState.UNAUTHORIZED;
      return;
    }
    if (state.state === StudentDataState.OFFLINE) {
      this.errorMessage = state.errorMessage ?? 'Backend is unreachable. Retry when online.';
      this.loadState = DashboardLoadState.OFFLINE;
      return;
    }
    this.errorMessage = state.errorMessage ?? 'Dashboard failed to load from the live backend.';
    this.loadState = DashboardLoadState.ERROR;
  }

  build() {
    Column() {
      if (this.loadState === DashboardLoadState.LOADING) {
        LoadingProgress()
          .width(36)
          .height(36);
        Text('Loading dashboard...')
          .fontSize(14)
          .fontColor('#999999')
          .margin({ top: 8 });
      } else if (this.loadState === DashboardLoadState.UNAUTHORIZED) {
        Text(this.errorMessage)
          .fontColor('#F57C00')
          .margin({ bottom: 16 });
        Button('Go to Login')
          .onClick(() => { this.errorMessage = '请先登录，登录成功后再次进入 Dashboard。'; });
      } else if (this.loadState === DashboardLoadState.OFFLINE) {
        Text(this.errorMessage)
          .fontColor('#D32F2F')
          .margin({ bottom: 16 });
        Button('Retry')
          .onClick(() => { this.loadDashboard(); });
      } else if (this.loadState === DashboardLoadState.ERROR) {
        Text(this.errorMessage)
          .fontColor('#D32F2F')
          .margin({ bottom: 16 });
        Button('Retry')
          .onClick(() => { this.loadDashboard(); });
      } else if (this.loadState === DashboardLoadState.EMPTY) {
        Text('No enrolled courses or active tasks were returned by the live backend.')
          .fontSize(15)
          .fontColor('#666666')
          .padding(24);
        Button('Retry')
          .onClick(() => { this.loadDashboard(); });
      } else {
        Scroll() {
          Column() {
            DashboardWelcomeCard({ student: this.student });
            DashboardStatsGrid({
              courseCount: this.courses.length,
              taskCount: this.tasks.length,
            });
            DashboardRecentCourses({ courses: this.courses });
            DashboardUpcomingTasks({ tasks: this.tasks });
          }
          .padding(16);
        }
        .scrollBar(BarState.Off);
      }

      if (this.loadState === DashboardLoadState.STALE) {
        Text('Showing cached data. Pull to refresh.')
          .fontSize(11)
          .fontColor('#F57C00');
      }
    }
    .width('100%')
    .height('100%');
  }
}
