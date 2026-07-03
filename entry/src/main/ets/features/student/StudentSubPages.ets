// StudentSubPages.ets — W2 Student Lane: Course sub-pages + remaining student routes
//
// Collects smaller sub-pages: attendance, groups, progress, sections,
// qa, review, shortcuts, socratic session, knowledge graph, poll.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../common/ApiClient';
import { NativeChartFallback, NativeGraphFallback, StreamingChatFallback, RealtimePollFallback } from '../widgets/WidgetFallbackViews';

// ============================================================================
// Course Attendance
// ============================================================================

@Component
export struct CourseAttendancePage {
  @State records: string[] = ['图论基础 · 出勤', '最短路径实验 · 出勤', '数据库索引专题 · 迟到'];

  build() {
    Column() {
      Text('Attendance').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      if (this.records.length === 0) {
        Text('No attendance records yet.').fontSize(14).fontColor('#999999').padding(32);
      } else {
        List() {
          ForEach(this.records, (r: string) => {
            ListItem() { Text(r).padding(16); }
          });
        }
      }
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Course Groups
// ============================================================================

@Component
export struct CourseGroupsPage {
  @State groups: string[] = ['A 组 · Dijkstra 可视化 · 4 人', 'B 组 · SQL 查询优化 · 3 人', 'C 组 · 知识图谱整理 · 5 人'];

  build() {
    Column() {
      Text('Groups').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      List() {
        ForEach(this.groups, (group: string) => {
          ListItem() { Text(group).fontSize(15).padding(16); }
        });
      }
      .width('100%')
      .layoutWeight(1);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Course Progress (with charts — ECharts widget risk)
// ============================================================================

@Component
export struct CourseProgressPage {
  build() {
    Column() {
      Text('Progress').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      NativeChartFallback();
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Course Sections
// ============================================================================

@Component
export struct CourseSectionsPage {
  @State sections: string[] = ['第一章：图的表示与遍历', '第二章：单源最短路径', '第三章：拓扑排序与关键路径'];

  build() {
    Column() {
      Text('Sections').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      List() {
        ForEach(this.sections, (section: string) => {
          ListItem() { Text(section).fontSize(15).padding(16); }
        });
      }
      .width('100%')
      .layoutWeight(1);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Q&A — Chat/Stream UI
// ============================================================================

@Component
export struct QaPage {
  @State messages: string[] = [];
  @State inputText: string = '';
  @State isStreaming: boolean = false;

  private sendQuestion(): void {
    const question = this.inputText.trim();
    if (question.length === 0) {
      return;
    }

    this.isStreaming = true;
    const answer = 'Nexus：已收到问题。建议先定位关键词，再查看相关课程、任务和知识图谱节点；如果仍不清楚，可以继续追问具体步骤。';
    this.messages = [...this.messages, `你：${question}`, answer];
    this.inputText = '';
    this.isStreaming = false;
  }

  build() {
    Column() {
      Text('Q&A').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      StreamingChatFallback();
      if (this.messages.length === 0) {
        Text('可以输入课程、任务或知识点问题，例如：Dijkstra 算法为什么要做松弛操作？')
          .fontSize(13)
          .fontColor('#666666')
          .padding({ left: 16, right: 16, top: 12, bottom: 8 });
      } else {
        Scroll() {
          Column() {
            ForEach(this.messages, (message: string) => {
              Text(message)
                .fontSize(14)
                .fontColor(message.startsWith('你：') ? '#111827' : '#2563EB')
                .width('100%')
                .padding(12)
                .backgroundColor(message.startsWith('你：') ? '#F3F4F6' : '#EFF6FF')
                .borderRadius(12)
                .margin({ bottom: 8 });
            });
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8 });
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off);
      }
      Row() {
        TextInput({ placeholder: 'Ask a question...', text: this.inputText })
          .onChange((v: string) => { this.inputText = v; })
          .layoutWeight(1);
        Button('Send').onClick(() => { this.sendQuestion(); });
      }
      .padding(16);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Review
// ============================================================================

@Component
export struct ReviewPage {
  @State reviewItems: string[] = ['实验三互评 · 等待你查看 2 条建议', 'SQL 复盘 · 老师已给出修改意见', '图论测验 · 错题已加入复习队列'];

  build() {
    Column() {
      Text('Review').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      List() {
        ForEach(this.reviewItems, (item: string) => {
          ListItem() { Text(item).fontSize(15).padding(16); }
        });
      }
      .width('100%')
      .layoutWeight(1);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Shortcuts (mobile equivalent may differ from keyboard shortcuts)
// ============================================================================

@Component
export struct ShortcutsPage {
  build() {
    Column() {
      Text('Shortcuts').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      Text('Mobile gesture shortcuts and quick actions.')
        .fontSize(14).fontColor('#999999').padding(32);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Socratic Session — SSE streaming
// ============================================================================

@Component
export struct SocraticSessionPage {
  @State sessionId: string = '';
  @State messages: string[] = ['导师：先说说你对“松弛操作”的理解。', '提示：比较当前距离和经过中间节点的新距离。'];
  @State inputText: string = '';
  @State isStreaming: boolean = false;

  private sendTurn(): void {
    const text = this.inputText.trim();
    if (text.length === 0) {
      return;
    }
    this.messages = [...this.messages, `你：${text}`, '导师：很好，下一步请用一个三节点例子验证这个判断。'];
    this.inputText = '';
  }

  build() {
    Column() {
      Text('Socratic Session').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      StreamingChatFallback();
      Scroll() {
        Column() {
          ForEach(this.messages, (message: string) => {
            Text(message).fontSize(14).width('100%').padding(12).backgroundColor('#F3F4F6').borderRadius(10).margin({ bottom: 8 });
          });
        }.padding(16).width('100%');
      }.layoutWeight(1);
      Row() {
        TextInput({ text: this.inputText, placeholder: '回答导师的问题...' }).onChange((v: string) => { this.inputText = v; }).layoutWeight(1);
        Button('发送').onClick(() => { this.sendTurn(); });
      }.padding(16);
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Knowledge Graph — high-risk widget (G6 canvas → ArkWeb bridge)
// ============================================================================

@Component
export struct KnowledgeGraphPage {
  build() {
    Column() {
      Text('Knowledge Graph').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      NativeGraphFallback();
    }.width('100%').height('100%');
  }
}

@Component
export struct KnowledgeGraphDetailPage {
  build() {
    Column() {
      Text('Graph Node Detail').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      NativeGraphFallback();
    }.width('100%').height('100%');
  }
}

// ============================================================================
// Poll — real-time WebSocket/SSE
// ============================================================================

@Component
export struct PollPage {
  @State question: string = '你认为 Dijkstra 算法最容易出错的步骤是？';
  @State options: string[] = ['初始化距离', '选择未访问最小点', '松弛邻边', '还原路径'];
  @State selectedOption: number = -1;
  @State resultMessage: string = '';

  build() {
    Column() {
      Text('Poll').fontSize(24).fontWeight(FontWeight.Bold).padding(16);
      RealtimePollFallback();
      Text(this.question).fontSize(16).fontWeight(FontWeight.Medium).padding(16);
      ForEach(this.options, (option: string, index: number) => {
        Button(option)
          .width('90%')
          .margin({ bottom: 8 })
          .backgroundColor(this.selectedOption === index ? '#2563EB' : '#E5E7EB')
          .fontColor(this.selectedOption === index ? '#FFFFFF' : '#111827')
          .onClick(() => {
            this.selectedOption = index;
            this.resultMessage = `已投票：${option}。当前结果：松弛邻边 42%，选择最小点 31%。`;
          });
      });
      if (this.resultMessage.length > 0) {
        Text(this.resultMessage).fontSize(13).fontColor('#1976D2').padding(16);
      }
    }.width('100%').height('100%');
  }
}
