// TeacherTaskEditPage.ets — W2: Edit task with code editor widget risk.
// Maps to: route-teacher-tasks-id-edit (web: 855 LOC). High risk: Monaco editor.
// Widget debt: code editor needs ArkWeb bridge (W4-WIDGETS). Native text fallback used.
// Evidence: shape_validated_host_static.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherTaskEditModel } from './TeacherTasksModel';
import { DataState, TeacherTaskUpdateBody } from '../TeacherTypes';
import { NativeCodeEditorFallback } from '../../widgets/WidgetFallbackViews';

@Entry @Component
struct TeacherTaskEditPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherTaskEditModel = new TeacherTaskEditModel(this.apiClient);
  @State taskId: string = '';
  @State title: string = '';
  @State description: string = '';
  @State submissionConfig: string = '';
  @State isSaving: boolean = false;
  @State statusMessage: string = '';
  @State viewVersion: number = 0;

  private refreshView(): void { this.viewVersion += 1; }

  aboutToAppear(): void { this.loadData(); }

  async loadData(): Promise<void> {
    await this.model.loadTask(this.taskId);
    const d = this.model.getState().data;
    if (d) { this.title = d.title; this.description = d.description; }
    this.refreshView();
  }

  private async saveChanges(): Promise<void> {
    const trimmedTitle = this.title.trim();
    if (trimmedTitle.length === 0) {
      this.statusMessage = '请先填写任务标题。';
      return;
    }
    const updates: TeacherTaskUpdateBody = { title: trimmedTitle, description: this.description };
    this.isSaving = true;
    this.statusMessage = '正在保存任务...';
    const ok = await this.model.saveTask(this.taskId, updates);
    this.isSaving = false;
    this.statusMessage = ok ? `任务“${trimmedTitle}”已保存。` : '任务保存失败，请稍后重试。';
  }

  build() {
    Column() {
      if (this.viewVersion < 0) { Text('') }
      Text('Edit Task').fontSize(24).fontWeight(FontWeight.Bold).padding(16)
      // widget_adapter_ready: code editor native fallback active; ArkWeb Monaco remains runtime-gated.
      NativeCodeEditorFallback();

      if (this.model.getState().state === DataState.SUCCESS) {
        Column() {
          Text('Title').fontSize(14).fontColor('#666')
          TextInput({ text: this.title }).onChange(v => this.title = v).width('100%').margin({ top: 4, bottom: 12 })
          Text('Description').fontSize(14).fontColor('#666')
          TextArea({ text: this.description }).onChange(v => this.description = v).width('100%').height(120).margin({ top: 4, bottom: 12 })
          Text('Submission Config (JSON)').fontSize(14).fontColor('#666')
          TextArea({ text: this.submissionConfig }).onChange(v => this.submissionConfig = v).width('100%').height(80).margin({ top: 4, bottom: 16 })
          Button(this.isSaving ? 'Saving...' : 'Save Changes')
            .enabled(!this.isSaving && this.title.trim().length > 0)
            .onClick(() => { this.saveChanges(); })
            .width('100%')
          if (this.statusMessage.length > 0) { Text(this.statusMessage).fontSize(13).fontColor(this.statusMessage.indexOf('失败') >= 0 ? '#e74c3c' : '#1976D2').margin({ top: 10 }) }
        }.padding(16)
      } else if (this.model.getState().state === DataState.ERROR) {
        Text('Failed to load task.').fontSize(16).fontColor('#e74c3c').padding(16)
      } else { LoadingProgress().width(40).height(40) }
    }.width('100%').height('100%')
  }
}
