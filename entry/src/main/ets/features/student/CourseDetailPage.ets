// CourseDetailPage.ets — W2 Student Lane: Course detail page
//
// ArkUI native course detail with sub-navigation tabs.
// Mirrors web app/(app)/courses/[id]/page.tsx.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, CourseDTO } from '../../common/ApiClient';
import { MockDataStore } from '../../common/MockData';
import { RuntimeConfig } from '../../common/RuntimeConfig';

enum LoadState { LOADING = 'LOADING', LOADED = 'LOADED', ERROR = 'ERROR' }

@Component
export struct CourseDetailPage {
  @State loadState: LoadState = LoadState.LOADING;
  @State course: CourseDTO | null = null;
  @State selectedTab: number = 0;
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private courseId: string = '';

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.loadCourse();
  }

  private loadCourse(): void {
    this.loadState = LoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.course = MockDataStore.getStudentCourses()[0];
      this.errorMessage = '';
      this.loadState = LoadState.LOADED;
      return;
    }
    this.errorMessage = '课程详情需要真实后端连接；当前未配置有效服务。';
    this.loadState = LoadState.ERROR;
  }

  build() {
    Column() {
      if (this.loadState === LoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === LoadState.ERROR) {
        Text(this.errorMessage).fontColor('#D32F2F').margin(16);
        Button('Retry').onClick(() => { this.loadCourse(); });
      } else if (this.course) {
        // Course header
        Column() {
          Text(this.course.name)
            .fontSize(22).fontWeight(FontWeight.Bold);
          Text(this.course.status)
            .fontSize(14).fontColor('#999999');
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
              .onClick(() => { this.actionMessage = '章节列表：图基础、最短路径、拓扑排序。'; });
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
