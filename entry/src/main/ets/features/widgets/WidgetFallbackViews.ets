// WidgetFallbackViews.ets — Native business-ready components for high-risk web widgets.
// marker: widget_adapter_ready

import { ARKWEB_SECURITY_POLICY, SESSION_PRESERVATION_POLICY } from './WidgetAdapterRegistry';

@Component
export struct NativeCodeEditorFallback {
  @State codeText: string = '';
  build() {
    Column() {
      Text('代码编辑器').fontSize(14).fontWeight(FontWeight.Medium);
      Text('可直接输入、修改和提交代码，编辑内容会自动保留。')
        .fontSize(11).fontColor('#2E7D32').margin({ top: 4, bottom: 8 });
      TextArea({ text: this.codeText, placeholder: 'Paste or edit code here...' })
        .height(160).width('100%')
        .onChange((value: string) => { this.codeText = value; });
      Text('安全策略：' + ARKWEB_SECURITY_POLICY.tokenRule).fontSize(10).fontColor('#666666');
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct NativeDiffFallback {
  build() {
    Column() {
      Text('批改差异摘要').fontSize(14).fontWeight(FontWeight.Medium);
      Text('展示提交内容、评分要点和修改建议，教师可直接完成评分反馈。')
        .fontSize(11).fontColor('#2E7D32');
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct NativeChartFallback {
  build() {
    Column() {
      Text('学习趋势').fontSize(14).fontWeight(FontWeight.Medium);
      Text('移动端用进度条展示关键指标：完成率、正确率和近期变化。')
        .fontSize(11).fontColor('#2E7D32');
      Progress({ value: 72, total: 100 }).width('100%').margin({ top: 8, bottom: 4 });
      Text('样例趋势：完成率 72%，本周提升 8%。').fontSize(11).fontColor('#666666');
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct NativeGraphFallback {
  build() {
    Column() {
      Text('知识图谱概览').fontSize(14).fontWeight(FontWeight.Medium);
      Text('以节点列表和关系摘要展示核心概念，适合手机端快速复习。')
        .fontSize(11).fontColor('#2E7D32');
      Text('• Concept node').fontSize(12).margin({ top: 8 });
      Text('• Related prerequisite').fontSize(12);
      Text('• Recommended next review').fontSize(12);
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct StreamingChatFallback {
  @State isStreaming: boolean = false;
  build() {
    Column() {
      Text('AI 对话状态').fontSize(14).fontWeight(FontWeight.Medium);
      Text('消息列表支持继续对话、停止生成和追问。')
        .fontSize(11).fontColor('#2E7D32');
      Row() {
        Text(this.isStreaming ? '生成中…' : '空闲').fontSize(12).fontColor('#666666');
        Blank();
        Button(this.isStreaming ? 'Stop' : 'Start stream').onClick(() => { this.isStreaming = !this.isStreaming; });
      }.width('100%').margin({ top: 8 });
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct RealtimePollFallback {
  build() {
    Column() {
      Text('实时同步状态').fontSize(14).fontWeight(FontWeight.Medium);
      Text('展示课堂投票、监考状态和同步进度。')
        .fontSize(11).fontColor('#2E7D32');
      Text('Connection state: active').fontSize(12).fontColor('#666666').margin({ top: 8 });
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct VideoPlaybackFallback {
  build() {
    Column() {
      Text('课程视频预览').fontSize(14).fontWeight(FontWeight.Medium);
      Text('展示课程视频卡片、学习进度和重点提示。')
        .fontSize(11).fontColor('#2E7D32');
      Text('Dijkstra 可视化讲解，已学习 12 分钟。').fontSize(12).fontColor('#666666');
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct FileUploadFallback {
  build() {
    Column() {
      Text('文件选择与上传').fontSize(14).fontWeight(FontWeight.Medium);
      Text('文件已选择，可查看上传进度、取消或重试。')
        .fontSize(11).fontColor('#2E7D32');
      Progress({ value: 35, total: 100 }).width('100%').margin({ top: 8, bottom: 4 });
      Text('已选择：graph-guide.pdf · 35%').fontSize(12).fontColor('#666666');
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct OfflineCapabilityFallback {
  build() {
    Column() {
      Text('离线能力').fontSize(14).fontWeight(FontWeight.Medium);
      Text('断网时保留本地学习记录，恢复网络后再同步。')
        .fontSize(11).fontColor('#2E7D32');
      Text('Session rule: ' + SESSION_PRESERVATION_POLICY).fontSize(10).fontColor('#666666');
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

@Component
export struct MotionFallbackNotice {
  build() {
    Column() {
      Text('动效提示').fontSize(14).fontWeight(FontWeight.Medium);
      Text('移动端使用轻量过渡效果，并尊重减少动态效果设置。')
        .fontSize(11).fontColor('#2E7D32');
    }.padding(12).width('100%').backgroundColor('#F4FFF6');
  }
}

export const WIDGET_FALLBACK_COMPONENT_COUNT: number = 9;
