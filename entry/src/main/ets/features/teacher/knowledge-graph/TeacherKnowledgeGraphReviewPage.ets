// TeacherKnowledgeGraphReviewPage.ets — explicit unsupported KG review boundary.

import { NativeGraphFallback } from '../../widgets/WidgetFallbackViews';
import { TeacherUnsupportedBoundaries, teacherUnsupportedMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherKnowledgeGraphReviewPage {
  @State proposals: string[] = [];
  @State actionMessage: string = TeacherUnsupportedBoundaries.KNOWLEDGE_GRAPH_EDIT;

  private reviewProposal(): void {
    this.actionMessage = teacherUnsupportedMessage('知识图谱审核', TeacherUnsupportedBoundaries.KNOWLEDGE_GRAPH_EDIT);
  }

  build(): void {
    Column() {
      Text('Knowledge Graph Review').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      NativeGraphFallback();
      Text(TeacherUnsupportedBoundaries.KNOWLEDGE_GRAPH_EDIT).fontSize(12).fontColor('#92400E').margin({ top: 8, bottom: 8 });
      Button('Check review backend')
        .width('100%')
        .onClick(() => { this.reviewProposal(); });
      if (this.actionMessage.length > 0) {
        Text(this.actionMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8, bottom: 8 });
      }
      if (this.proposals.length === 0) {
        Text('当前不展示本地假审核队列；等待 KG/community proposal 后端接入。').fontSize(14).fontColor('#666666').padding(12);
      }
    }.padding(16).width('100%').height('100%');
  }
}
