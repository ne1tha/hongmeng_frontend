// TeacherTaskNewPage.ets — native create-task form with course selection and feedback.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherTaskNewModel } from './TeacherTasksModel';
import { TeacherTaskCreateBody } from '../TeacherTypes';
import { TeacherUnsupportedBoundaries } from '../TeacherLiveContract';

@Entry @Component
struct TeacherTaskNewPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherTaskNewModel = new TeacherTaskNewModel(this.apiClient);
  @State title: string = '';
  @State courseId: string = 'course-data-structures';
  @State type: string = 'assignment';
  @State description: string = '';
  @State deadline: string = '';
  @State isSaving: boolean = false;
  @State statusMessage: string = '';

  private selectCourse(courseId: string): void {
    this.courseId = courseId;
    this.statusMessage = courseId === 'course-data-structures' ? '已选择课程：数据结构与算法。' : '已选择课程：Python 智能学习实践。';
  }

  private async createTask(): Promise<void> {
    const taskTitle = this.title.trim();
    if (taskTitle.length === 0) {
      this.statusMessage = '请先填写任务标题。';
      return;
    }
    const body: TeacherTaskCreateBody = {
      title: taskTitle,
      course_id: this.courseId,
      type: this.type,
      description: this.description,
      deadline: this.deadline,
    };
    this.isSaving = true;
    const createdId = await this.model.createTask(body);
    this.isSaving = false;
    if (createdId !== null) {
      this.statusMessage = `任务“${taskTitle}”已创建，ID：${createdId}`;
      this.title = '';
      this.description = '';
      this.deadline = '';
    } else {
      this.statusMessage = '任务创建失败，请稍后重试。';
    }
  }

  build() {
    Column() {
      Text('Create Task').fontSize(24).fontWeight(FontWeight.Bold).padding(16)
      Column() {
        Text('Course').fontSize(14).fontColor('#666')
        Row() {
          Button('数据结构与算法')
            .fontSize(12)
            .type(this.courseId === 'course-data-structures' ? ButtonType.Normal : ButtonType.Capsule)
            .onClick(() => { this.selectCourse('course-data-structures'); })
          Button('Python 实践')
            .fontSize(12)
            .type(this.courseId === 'course-python-ai' ? ButtonType.Normal : ButtonType.Capsule)
            .onClick(() => { this.selectCourse('course-python-ai'); })
        }.margin({ top: 4, bottom: 12 })
        Text('Title').fontSize(14).fontColor('#666')
        TextInput({ text: this.title, placeholder: 'Task title' }).onChange(v => this.title = v).width('100%').margin({ top: 4, bottom: 12 })
        Text('Type').fontSize(14).fontColor('#666')
        Row() {
          ForEach(['assignment', 'quiz', 'video', 'document', 'report'], (t: string) => {
            Button(t).fontSize(12).type(this.type === t ? ButtonType.Normal : ButtonType.Capsule).onClick(() => this.type = t)
          })
        }.margin({ top: 4, bottom: 12 })
        Text(TeacherUnsupportedBoundaries.TASK_EXAM_TYPE).fontSize(12).fontColor('#92400E').margin({ bottom: 8 })
        Text('Description').fontSize(14).fontColor('#666')
        TextArea({ text: this.description }).onChange(v => this.description = v).width('100%').height(100).margin({ top: 4, bottom: 12 })
        Text('Deadline').fontSize(14).fontColor('#666')
        TextInput({ text: this.deadline, placeholder: 'YYYY-MM-DD' }).onChange(v => this.deadline = v).width('100%').margin({ top: 4, bottom: 16 })
        Button(this.isSaving ? 'Creating...' : 'Create Task')
          .enabled(!this.isSaving && this.title.trim().length > 0 && this.courseId.length > 0)
          .onClick(() => { this.createTask(); })
          .width('100%')
        if (this.statusMessage.length > 0) {
          Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 })
        }
      }.padding(16)
    }.width('100%').height('100%')
  }
}
