// ExamPage.ets — W2 Student Lane: Exam taking page
//
// ArkUI native exam taking. Mirrors web app/(app)/exams/[id]/page.tsx (674 LOC).
// Risk: timer, localStorage, fetch. Also covers exam reflection page.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../common/ApiClient';
import { RealtimePollFallback, OfflineCapabilityFallback } from '../widgets/WidgetFallbackViews';

@Component
export struct ExamPage {
  @State timeRemaining: number = 3600; // seconds
  @State currentQuestion: number = 0;
  @State totalQuestions: number = 0;
  @State answers: Map<number, string> = new Map();
  @State isSubmitting: boolean = false;
  @State showTimer: boolean = true;

  private timerInterval: number = -1;

  aboutToAppear(): void {
    // In real runtime: GET /api/v1/exams/{examId}
    // Start countdown timer
    // this.timerInterval = setInterval(() => { this.tick(); }, 1000);
  }

  aboutToDisappear(): void {
    // clearInterval(this.timerInterval);
  }

  private tick(): void {
    if (this.timeRemaining > 0) {
      this.timeRemaining--;
    } else {
      this.handleAutoSubmit();
    }
  }

  private formatTime(seconds: number): string {
    const m = Math.floor(seconds / 60);
    const s = seconds % 60;
    return `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
  }

  private handleAutoSubmit(): void {
    // Auto-submit when timer expires
  }

  private handleSubmit(): void {
    this.isSubmitting = true;
    // In real runtime: POST /api/v1/exams/{examId}/submit
  }

  build() {
    Column() {
      // Timer bar
      Row() {
        Text(this.formatTime(this.timeRemaining))
          .fontSize(18).fontWeight(FontWeight.Bold)
          .fontColor(this.timeRemaining < 300 ? '#D32F2F' : '#333333');
        Blank();
        Text(`${this.currentQuestion + 1} / ${this.totalQuestions}`)
          .fontSize(14).fontColor('#999999');
      }
      .width('100%').padding(16)
      .backgroundColor('#F5F7FA');

      // Question area
      Column() {
        Text('Exam content — native timer/question shell')
          .fontSize(14).fontColor('#333333').padding(16);
        RealtimePollFallback();
        OfflineCapabilityFallback();
      }
      .layoutWeight(1);

      // Navigation
      Row() {
        Button('Previous')
          .enabled(this.currentQuestion > 0)
          .onClick(() => { this.currentQuestion--; });
        Blank();
        Button(this.currentQuestion >= this.totalQuestions - 1 ? 'Submit' : 'Next')
          .enabled(!this.isSubmitting)
          .onClick(() => {
            if (this.currentQuestion >= this.totalQuestions - 1) {
              this.handleSubmit();
            } else {
              this.currentQuestion++;
            }
          });
      }
      .width('100%').padding(16);
    }
    .width('100%').height('100%');
  }
}

// Exam reflection page
@Component
export struct ExamReflectionPage {
  @State score: number = 0;
  @State feedback: string = '';
  @State isSubmitting: boolean = false;

  private handleSubmitReflection(): void {
    this.isSubmitting = true;
    // In real runtime: POST /api/exam/{examId}/reflection
  }

  build() {
    Column() {
      Text('Exam Reflection')
        .fontSize(24).fontWeight(FontWeight.Bold).padding(16);

      Text('What did you learn from this exam?')
        .fontSize(16).padding({ left: 16, right: 16 });

      TextInput({ text: this.feedback })
        .type(InputType.Normal).maxLength(500).height(120)
        .onChange((v: string) => { this.feedback = v; })
        .margin(16);

      Button('Submit Reflection')
        .enabled(!this.isSubmitting && this.feedback.length > 10)
        .onClick(() => { this.handleSubmitReflection(); });
    }
    .width('100%').height('100%');
  }
}
