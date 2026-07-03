// TeacherCourseNewPage.ets — native create-course form with backend feedback.
import { ApiClient } from '../../../common/ApiClient';
import { AuthClient } from '../../../common/AuthClient';
import { TeacherCoursesModel } from './TeacherCoursesModel';

@Entry @Component
struct TeacherCourseNewPage {
  private apiClient: ApiClient = new ApiClient();
  private authClient: AuthClient = new AuthClient(this.apiClient);
  @State model: TeacherCoursesModel = new TeacherCoursesModel(this.apiClient, this.authClient);
  @State name: string = '';
  @State status: string = 'draft';
  @State isSaving: boolean = false;
  @State statusMessage: string = '';

  async createCourse(): Promise<void> {
    const courseName = this.name.trim();
    if (courseName.length === 0) {
      this.statusMessage = '请先填写课程名称。';
      return;
    }
    this.isSaving = true;
    const ok = await this.model.createCourse(courseName, this.status);
    this.isSaving = false;
    if (ok) {
      this.statusMessage = `课程“${courseName}”已创建为 ${this.status} 状态。`;
      this.name = '';
    } else {
      this.statusMessage = '课程创建失败，请检查后重试。';
    }
  }

  build() {
    Column() {
      Text('Create Course').fontSize(24).fontWeight(FontWeight.Bold).padding(16)
      Column() {
        Text('Course Name').fontSize(14).fontColor('#666')
        TextInput({ text: this.name, placeholder: 'Enter course name' }).onChange(v => this.name = v).width('100%').margin({ top: 4, bottom: 12 })
        Text('Status').fontSize(14).fontColor('#666')
        Row() {
          Button('Draft').onClick(() => this.status = 'draft').type(this.status === 'draft' ? ButtonType.Normal : ButtonType.Capsule)
          Button('Published').onClick(() => this.status = 'published').type(this.status === 'published' ? ButtonType.Normal : ButtonType.Capsule)
        }.margin({ top: 4, bottom: 16 })
        Button(this.isSaving ? 'Creating...' : 'Create Course')
          .enabled(!this.isSaving && this.name.trim().length > 0)
          .onClick(() => { this.createCourse(); })
          .width('100%')
        if (this.statusMessage.length > 0) {
          Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 })
        }
      }.padding(16)
    }.width('100%').height('100%')
  }
}
