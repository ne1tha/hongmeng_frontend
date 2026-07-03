// TeacherDashboardPage.ets — W2 Teacher Lane: Dashboard page component.
//
// Maps to: route-teacher-dashboard (web: 2303 LOC; split before port)
// Target: Native ArkUI dashboard with stat cards, course list, at-risk alerts.
//
// Evidence ceiling: shape_validated_host_static.
// Charts/analytics real rendering requires W1-BACKEND-ORCH runtime + DevEco.

import { ApiClient } from '../../../common/ApiClient';
import { AuthClient } from '../../../common/AuthClient';
import { TeacherDashboardModel, DashboardStats, AtRiskStudent, Intervention } from './TeacherDashboardModel';
import { DataState, TeacherCourseDTO } from '../TeacherTypes';
import { TeacherUnsupportedBoundaries } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherDashboardPage {
  private apiClient: ApiClient = new ApiClient();
  private authClient: AuthClient = new AuthClient(this.apiClient);
  @State model: TeacherDashboardModel = new TeacherDashboardModel(this.apiClient, this.authClient);
  @State isLoading: boolean = false;
  @State actionMessage: string = '';

  aboutToAppear(): void {
    this.loadData();
  }

  async loadData(): Promise<void> {
    this.isLoading = true;
    await this.model.loadAll();
    this.isLoading = false;
  }

  private stats(): DashboardStats | null {
    return this.model.getStatsState().data;
  }

  private totalCoursesText(): string {
    const stats = this.stats();
    return `${stats === null ? 0 : stats.totalCourses}`;
  }

  private totalStudentsText(): string {
    const stats = this.stats();
    return `${stats === null ? 0 : stats.totalStudents}`;
  }

  private pendingGradingText(): string {
    const stats = this.stats();
    return `${stats === null ? 0 : stats.pendingGrading}`;
  }

  private atRiskCountText(): string {
    const stats = this.stats();
    return `${stats === null ? 0 : stats.atRiskStudentCount}`;
  }

  private atRiskList(): AtRiskStudent[] {
    const state = this.model.getAtRiskState();
    return state.data === null ? [] : state.data;
  }

  private hasAtRiskStudents(): boolean {
    return this.atRiskList().length > 0;
  }

  private coursePreviewList(): TeacherCourseDTO[] {
    const state = this.model.getCoursesState();
    if (state.data === null) {
      return [];
    }
    return state.data.slice(0, 5);
  }

  private coursesState(): DataState {
    return this.model.getCoursesState().state;
  }

  private interventionPreviewList(): Intervention[] {
    const state = this.model.getInterventionsState();
    if (state.data === null) {
      return [];
    }
    return state.data.slice(0, 3);
  }

  private hasInterventions(): boolean {
    return this.interventionPreviewList().length > 0;
  }

  build() {
    Scroll() {
      Column() {
        Text('Teacher Dashboard')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .padding(16)
          .alignSelf(ItemAlign.Start)

        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 })
        }
        Text(TeacherUnsupportedBoundaries.DASHBOARD_TEACHER_SUMMARY).fontSize(12).fontColor('#92400E').padding({ left: 16, right: 16, bottom: 8 })

        if (this.isLoading) {
          LoadingProgress().width(40).height(40)
        } else {
          this.buildStatCards()
          this.buildAtRiskSection()
          this.buildCoursesSection()
          this.buildInterventionsSection()
        }
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildStatCards(): void {
    Grid() {
      GridItem() {
        Column() {
          Text(this.totalCoursesText()).fontSize(32).fontWeight(FontWeight.Bold)
          Text('Courses').fontSize(12).fontColor('#666')
        }
        .padding(12)
        .borderRadius(8)
        .backgroundColor('#ebf5fb')
        .width('45%')
      }
      GridItem() {
        Column() {
          Text(this.totalStudentsText()).fontSize(32).fontWeight(FontWeight.Bold)
          Text('Students').fontSize(12).fontColor('#666')
        }
        .padding(12)
        .borderRadius(8)
        .backgroundColor('#e8f8f5')
        .width('45%')
      }
      GridItem() {
        Column() {
          Text(this.pendingGradingText()).fontSize(32).fontWeight(FontWeight.Bold)
          Text('To Grade').fontSize(12).fontColor('#666')
        }
        .padding(12)
        .borderRadius(8)
        .backgroundColor('#fef9e7')
        .width('45%')
      }
      GridItem() {
        Column() {
          Text(this.atRiskCountText()).fontSize(32).fontWeight(FontWeight.Bold)
          Text('At Risk').fontSize(12).fontColor('#666')
        }
        .padding(12)
        .borderRadius(8)
        .backgroundColor('#fdedec')
        .width('45%')
      }
    }
    .columnsTemplate('1fr 1fr')
    .rowsGap(8)
    .columnsGap(8)
    .padding(16)
    .width('100%')
  }

  @Builder
  buildAtRiskSection(): void {
    if (this.hasAtRiskStudents()) {
      Column() {
        Text('At-Risk Students')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .padding({ left: 16, top: 12, right: 16 })
          .alignSelf(ItemAlign.Start)

        List() {
          ForEach(this.atRiskList(), (student: AtRiskStudent) => {
            ListItem() {
              Row() {
                Text(student.studentName)
                  .fontSize(14)
                  .layoutWeight(1)
                Text(student.riskLevel)
                  .fontSize(12)
                  .fontColor('#e74c3c')
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .backgroundColor('#fdedec')
                  .borderRadius(8)
              }
              .width('100%')
              .padding(12)
            }
          })
        }
        .height(200)
      }
      .padding({ bottom: 12 })
    }
  }

  @Builder
  buildCoursesSection(): void {
    Column() {
      Row() {
        Text('My Courses')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
        Text('View All')
          .fontSize(14)
          .fontColor('#3498db')
          .onClick(() => { this.actionMessage = '课程列表入口已触发，请返回后点击“课程管理”。'; })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 16, right: 16 })

      if (this.coursesState() === DataState.SUCCESS) {
        List() {
          ForEach(this.coursePreviewList(), (course: TeacherCourseDTO) => {
            ListItem() {
              Row() {
                Text(course.name)
                  .fontSize(14)
                  .layoutWeight(1)
                Text(`${course.student_count || 0} students`)
                  .fontSize(12)
                  .fontColor('#999')
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            }
          })
        }
        .height(240)
      } else if (this.coursesState() === DataState.ERROR) {
        Text('Failed to load courses.')
          .fontSize(14)
          .fontColor('#e74c3c')
          .padding(16)
      }
    }
    .padding({ bottom: 16 })
  }

  @Builder
  buildInterventionsSection(): void {
    if (this.hasInterventions()) {
      Column() {
        Text('Recent Interventions')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .padding({ left: 16, top: 8, right: 16 })
          .alignSelf(ItemAlign.Start)

        List() {
          ForEach(this.interventionPreviewList(), (item: Intervention) => {
            ListItem() {
              Column() {
                Text(item.note)
                  .fontSize(13)
                  .maxLines(2)
                Text(`Student: ${item.studentName} — ${item.type}`)
                  .fontSize(11)
                  .fontColor('#999')
              }
              .padding(12)
              .width('100%')
            }
          })
        }
        .height(150)
      }
      .padding({ bottom: 16 })
    }
  }
}
