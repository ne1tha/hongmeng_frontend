// TeacherKnowledgeGraphReviewPage.ets — native knowledge-graph review surface with queue actions.

import { NativeGraphFallback } from '../../widgets/WidgetFallbackViews';

@Entry
@Component
struct TeacherKnowledgeGraphReviewPage {
  @State proposals: string[] = ['Node proposal: Binary tree', 'Edge proposal: recursion→stack'];
  @State actionMessage: string = '';

  private reviewProposal(row: string): void {
    this.proposals = this.proposals.filter((item: string) => item !== row);
    this.actionMessage = `已审核：${row}。审核队列已更新。`;
  }

  build(): void {
    Column() {
      Text('Knowledge Graph Review').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      NativeGraphFallback();
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8, bottom: 8 });
      }
      if (this.proposals.length === 0) {
        Text('当前没有待审核的知识图谱变更。').fontSize(14).fontColor('#666666').padding(12);
      } else {
        ForEach(this.proposals, (row: string) => {
          Row() {
            Text(row).layoutWeight(1);
            Button('Review')
              .width(96)
              .onClick(() => { this.reviewProposal(row); });
          }.width('100%').padding(10).backgroundColor('#f6f8fb').margin({ bottom: 8 });
        });
      }
    }.padding(16).width('100%').height('100%');
  }
}
