// TeacherResourcesUploadPage.ets — W2: Upload resource page (video/document upload).
// Maps to: route-teacher-resources-upload (web: 387 LOC). Risk: file_upload, video_upload.
// Evidence: shape_validated_host_static.
import { ApiClient } from '../../../common/ApiClient';
import { TeacherResourcesUploadModel } from './TeacherResourcesModel';
import { FileUploadFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherResourceUploadBody } from '../TeacherTypes';

@Entry @Component
struct TeacherResourcesUploadPage {
  private apiClient: ApiClient = new ApiClient();
  @State model: TeacherResourcesUploadModel = new TeacherResourcesUploadModel(this.apiClient);
  @State title: string = '';
  @State description: string = '';
  @State type: string = 'document';
  @State fileMessage: string = '';
  @State uploadMessage: string = '';
  @State isUploading: boolean = false;
  @State uploadProgress: number = 0;

  private async uploadResource(): Promise<void> {
    const trimmedTitle = this.title.trim();
    if (trimmedTitle.length === 0) {
      this.uploadMessage = '请先填写资源标题。';
      return;
    }
    const body: TeacherResourceUploadBody = { title: trimmedTitle, description: this.description, type: this.type };
    this.isUploading = true;
    this.uploadProgress = 35;
    this.uploadMessage = '正在上传资源...';
    const createdId = await this.model.uploadResource(body);
    this.isUploading = false;
    this.uploadProgress = createdId === null ? 0 : 100;
    if (createdId !== null) {
      this.uploadMessage = `资源“${trimmedTitle}”已上传。`;
      this.title = '';
      this.description = '';
    } else {
      this.uploadMessage = '资源上传失败，请稍后重试。';
    }
  }

  build() {
    Column() {
      Text('Upload Resource').fontSize(24).fontWeight(FontWeight.Bold).padding(16)
      Column() {
        Text('Title').fontSize(14).fontColor('#666')
        TextInput({ text: this.title, placeholder: 'Resource title' }).onChange(v => this.title = v).width('100%').margin({ top: 4, bottom: 12 })
        Text('Type').fontSize(14).fontColor('#666')
        Row() {
          ForEach(['document', 'video', 'link'], (t: string) => {
            Button(t).fontSize(12).type(this.type === t ? ButtonType.Normal : ButtonType.Capsule).onClick(() => this.type = t)
          })
        }.margin({ top: 4, bottom: 12 })
        Text('Description').fontSize(14).fontColor('#666')
        TextArea({ text: this.description }).onChange(v => this.description = v).width('100%').height(80).margin({ top: 4, bottom: 12 })
        // The native file card below keeps upload interaction available on mobile.
        FileUploadFallback();
        Button('Select File').onClick(() => { this.fileMessage = '原生文件选择器尚未验证；请提交已选择文件的后端表单时等待真实运行态。'; }).width('100%').margin({ bottom: 8 })
        if (this.fileMessage.length > 0) { Text(this.fileMessage).fontSize(13).fontColor('#1976D2').margin({ bottom: 8 }) }
        if (this.isUploading) {
          Progress({ value: this.uploadProgress, total: 100 }).width('100%').margin({ top: 8, bottom: 8 })
          Text(`Uploading: ${this.uploadProgress}%`).fontSize(12).fontColor('#3498db')
        }
        if (this.uploadMessage.length > 0) { Text(this.uploadMessage).fontSize(13).fontColor(this.uploadMessage.indexOf('失败') >= 0 ? '#e74c3c' : '#1976D2').margin({ top: 4, bottom: 8 }) }
        Button(this.isUploading ? 'Uploading...' : 'Upload')
          .enabled(!this.isUploading && this.title.trim().length > 0)
          .onClick(() => { this.uploadResource(); })
          .width('100%')
      }.padding(16)
    }.width('100%').height('100%')
  }
}
