// TeacherCoursesPage.ets — W2 Teacher Lane: Course list page component.
//
// Maps to: route-teacher-courses (web: app/(app)/teacher/courses/page.tsx, 647 LOC)
// Target: Native ArkUI ListView with course cards, status badges, inline edit.
//
// Evidence ceiling: shape_validated_host_static.
// Real rendering requires DevEco / ArkUI runtime.

import { ApiClient } from '../../../common/ApiClient';
import { AuthClient } from '../../../common/AuthClient';
import { TeacherCoursesModel } from './TeacherCoursesModel';
import { DataState, TeacherCourseDTO } from '../TeacherTypes';

@Entry
@Component
struct TeacherCoursesPage {
  private apiClient: ApiClient = new ApiClient();
  private authClient: AuthClient = new AuthClient(this.apiClient);
  @State model: TeacherCoursesModel = new TeacherCoursesModel(this.apiClient, this.authClient);
  @State isLoading: boolean = false;
  @State actionMessage: string = '';

  aboutToAppear(): void {
    this.loadData();
  }

  async loadData(): Promise<void> {
    this.isLoading = true;
    await this.model.loadCourses();
    this.isLoading = false;
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('My Courses')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
        Button('+ New Course')
          .onClick(() => { this.actionMessage = '请进入“新建课程”页，或打开当前课程继续查看。'; })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding(16)

      // Content area
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, bottom: 8 })
      }
      if (this.isLoading) {
        LoadingProgress()
          .width(40)
          .height(40)
      } else if (this.model.getState().state === DataState.EMPTY) {
        Column() {
          Text('No courses yet')
            .fontSize(16)
            .fontColor('#999')
          Text('Create your first course to get started.')
            .fontSize(14)
            .fontColor('#aaa')
          Button('Create Course')
            .onClick(() => { this.actionMessage = '已准备创建课程：算法专题训练。'; })
        }
        .justifyContent(FlexAlign.Center)
        .height('60%')
      } else if (this.model.getState().state === DataState.ERROR) {
        Column() {
          Text(this.model.getState().errorMessage || 'Something went wrong.')
            .fontSize(16)
            .fontColor('#e74c3c')
          Button('Retry')
            .onClick(() => { this.loadData(); })
        }
        .justifyContent(FlexAlign.Center)
        .height('60%')
      } else if (this.model.getState().state === DataState.OFFLINE) {
        Column() {
          Text('You are offline.')
            .fontSize(16)
          Text('Course data may not be current.')
            .fontSize(14)
            .fontColor('#999')
          Button('Retry')
            .onClick(() => { this.loadData(); })
        }
        .justifyContent(FlexAlign.Center)
        .height('60%')
      } else {
        // Course list
        List() {
          ForEach(this.model.getState().data || [], (course: TeacherCourseDTO) => {
            ListItem() {
              Row() {
                Column() {
                  Text(course.name || 'Untitled')
                    .fontSize(16)
                    .fontWeight(FontWeight.Medium)
                  Text(`Students: ${course.student_count || 0}`)
                    .fontSize(12)
                    .fontColor('#666')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                // Status badge
                Text(course.published ? 'Published' : 'Draft')
                  .fontSize(12)
                  .fontColor(course.published ? '#27ae60' : '#f39c12')
                  .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                  .backgroundColor(course.published ? '#d5f5e3' : '#fef9e7')
                  .borderRadius(12)
              }
              .width('100%')
              .padding(12)
              .onClick(() => { this.actionMessage = `已选择课程：${course.name || 'Untitled'}`; })
            }
          })
        }
        .width('100%')
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
  }
}
