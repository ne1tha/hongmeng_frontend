// TeacherKnowledgeGraphEditPage.ets — native knowledge-graph edit surface with graph state.

import { NativeGraphFallback } from '../../widgets/WidgetFallbackViews';

@Entry
@Component
struct TeacherKnowledgeGraphEditPage {
  @State nodeTitle: string = '';
  @State nodes: string[] = ['图的表示', 'Dijkstra 松弛操作', '拓扑排序'];
  @State actionMessage: string = '';

  private addNode(): void {
    const title = this.nodeTitle.trim();
    if (title.length === 0) {
      this.actionMessage = '请先填写概念节点名称。';
      return;
    }
    this.nodes = [...this.nodes, title];
    this.nodeTitle = '';
    this.actionMessage = `已新增概念节点：${title}`;
  }

  private linkNodes(): void {
    if (this.nodes.length < 2) {
      this.actionMessage = '至少需要两个节点才能建立关系。';
      return;
    }
    this.actionMessage = `已建立关系：${this.nodes[0]} → ${this.nodes[this.nodes.length - 1]}`;
  }

  build(): void {
    Column() {
      Text('Knowledge Graph Edit').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      NativeGraphFallback();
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
      ForEach(this.nodes, (node: string) => {
        Text(`节点：${node}`).fontSize(13).padding(8).width('100%').backgroundColor('#f6f8fb').margin({ top: 6 });
      });
    }.padding(16).width('100%').height('100%');
  }
}
