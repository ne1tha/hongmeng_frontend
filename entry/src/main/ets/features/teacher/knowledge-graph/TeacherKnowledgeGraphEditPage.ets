// TeacherKnowledgeGraphEditPage.ets — explicit unsupported KG edit boundary.

import { NativeGraphFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherUnsupportedBoundaries, teacherUnsupportedMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherKnowledgeGraphEditPage {
  @State nodeTitle: string = '';
  @State actionMessage: string = TeacherUnsupportedBoundaries.KNOWLEDGE_GRAPH_EDIT;
  @State nodes: string[] = [];

  private addNode(): void {
    const title = this.nodeTitle.trim();
    if (title.length === 0) {
      this.actionMessage = '请先填写概念节点名称；未调用后端。';
      return;
    }
    this.actionMessage = teacherUnsupportedMessage('知识图谱节点新增', TeacherUnsupportedBoundaries.KNOWLEDGE_GRAPH_EDIT);
  }

  private linkNodes(): void {
    this.actionMessage = teacherUnsupportedMessage('知识图谱关系编辑', TeacherUnsupportedBoundaries.KNOWLEDGE_GRAPH_EDIT);
  }

  build(): void {
    Column() {
      Text('Knowledge Graph Edit').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      NativeGraphFallback();
      Text(TeacherUnsupportedBoundaries.KNOWLEDGE_GRAPH_EDIT).fontSize(12).fontColor('#92400E').margin({ top: 8, bottom: 8 });
      TextInput({ text: this.nodeTitle, placeholder: 'Concept node title' })
        .onChange((v: string) => { this.nodeTitle = v; })
        .width('100%')
        .margin({ top: 8, bottom: 8 });
      Row() {
        Button('Add node')
          .layoutWeight(1)
          .margin({ right: 4 })
          .onClick(() => { this.addNode(); });
        Button('Link')
          .layoutWeight(1)
          .margin({ left: 4 })
          .onClick(() => { this.linkNodes(); });
      }.width('100%');
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
      if (this.nodes.length === 0) {
        Text('未写入本地图谱节点；等待 KG 后端接入。').fontSize(13).padding(8).width('100%').backgroundColor('#f6f8fb').margin({ top: 6 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
