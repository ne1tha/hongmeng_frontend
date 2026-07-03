// ExamPage.ets — W2 Student Lane: Exam taking and reflection pages
//
// ArkUI native exam shell. Mirrors web app/(app)/exams/[id]/page.tsx and
// app/(app)/exams/[id]/reflection/page.tsx. Timer/widgets are native-shell
// only; live backend calls are explicit and never replaced by unverified success.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';
import { RealtimePollFallback, OfflineCapabilityFallback } from '../widgets/WidgetFallbackViews';
import { StudentLaneApi, StudentDataState, StudentBackendBoundary, StudentExamReflectionBody } from './StudentLaneApi';

enum ExamLoadState { LOADING = 'LOADING', READY = 'READY', ERROR = 'ERROR', UNSUPPORTED = 'UNSUPPORTED', SUBMITTED = 'SUBMITTED' }

@Component
export struct ExamPage {
  @State loadState: ExamLoadState = ExamLoadState.LOADING;
  @State timeRemaining: number = 3600; // seconds
  @State currentQuestion: number = 0;
  @State totalQuestions: number = 0;
  @State answers: Map<number, string> = new Map();
  @State isSubmitting: boolean = false;
  @State showTimer: boolean = true;
  @State errorMessage: string = '';
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;
  private examSessionId: string = '';
  private timerInterval: number = -1;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    this.loadExamShell();
  }

  aboutToDisappear(): void {
    // clearInterval(this.timerInterval) when timer is wired in DevEco runtime.
  }

  private loadExamShell(): void {
    this.loadState = ExamLoadState.LOADING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.totalQuestions = 3;
      this.currentQuestion = 0;
      this.errorMessage = '';
      this.loadState = ExamLoadState.READY;
      return;
    }
    // Student exam-taking endpoints are real LMS dynamic routes, but this route
    // wrapper currently has no confirmed session id injection in host evidence.
    // Do not invent questions; show a finite route-param/backend boundary.
    if (this.examSessionId.length === 0) {
      this.totalQuestions = 0;
      this.errorMessage = 'Missing exam session id from route parameters; live exam questions were not requested.';
      this.loadState = ExamLoadState.ERROR;
      return;
    }
    this.totalQuestions = 0;
    this.errorMessage = 'Exam session fetch is pending route-param integration; no device-only exam is shown in live mode.';
    this.loadState = ExamLoadState.UNSUPPORTED;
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
    this.actionMessage = RuntimeConfig.shouldUseMockData()
      ? 'Offline mode: timer expired; a live exam session is required for submission.'
      : 'Timer expired; live auto-submit requires a valid exam session id.';
  }

  private handleSubmit(): void {
    this.isSubmitting = true;
    if (RuntimeConfig.shouldUseMockData()) {
      this.actionMessage = 'Offline mode: answers are kept on this device and were not sent to backend.';
      this.loadState = ExamLoadState.SUBMITTED;
    } else if (this.examSessionId.length === 0) {
      this.actionMessage = 'Cannot submit: live exam session id is missing.';
    } else {
      this.actionMessage = 'Live exam submit path is route-param gated; no unverified backend success emitted.';
    }
    this.isSubmitting = false;
  }

  build() {
    Column() {
      if (this.loadState === ExamLoadState.LOADING) {
        LoadingProgress();
      } else if (this.loadState === ExamLoadState.ERROR || this.loadState === ExamLoadState.UNSUPPORTED) {
        Text(this.errorMessage).fontColor('#D32F2F').padding(16);
        Text('Backend boundary: live exam flow requires real session data; offline questions are not service data.')
          .fontSize(12).fontColor('#666666').padding({ left: 16, right: 16 });
        Button('Retry').onClick(() => { this.loadExamShell(); });
      } else {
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

        if (this.actionMessage.length > 0) {
          Text(this.actionMessage).fontSize(13).fontColor('#1976D2').padding({ left: 16, right: 16, top: 8 });
        }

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
    }
    .width('100%').height('100%');
  }
}

// Exam reflection page
@Component
export struct ExamReflectionPage {
  @State loadState: ExamLoadState = ExamLoadState.READY;
  @State score: number = 0;
  @State feedback: string = '';
  @State strategy: string = '';
  @State resourcesNeeded: string = '';
  @State isSubmitting: boolean = false;
  @State actionMessage: string = '';

  private apiClient: ApiClient | null = null;
  private studentLaneApi: StudentLaneApi | null = null;
  private examSessionId: string = '';

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.studentLaneApi = new StudentLaneApi(this.apiClient);
    if (!RuntimeConfig.shouldUseMockData() && this.examSessionId.length === 0) {
      this.loadState = ExamLoadState.ERROR;
      this.actionMessage = 'Missing exam session id; live reflection endpoint /api/v1/exam/{session_id}/reflection was not called.';
    }
  }

  private async handleSubmitReflection(): Promise<void> {
    this.isSubmitting = true;
    if (RuntimeConfig.shouldUseMockData()) {
      this.actionMessage = 'Offline mode: reflection is kept on this device and was not sent to backend.';
      this.loadState = ExamLoadState.SUBMITTED;
      this.isSubmitting = false;
      return;
    }
    if (this.studentLaneApi === null || this.examSessionId.length === 0) {
      this.actionMessage = 'Cannot submit reflection: live session id or API adapter is missing.';
      this.isSubmitting = false;
      return;
    }
    const body: StudentExamReflectionBody = {
      q1_hardest: this.feedback,
      q2_strategy: this.strategy.length > 0 ? this.strategy : 'not_provided',
      q3_resources_needed: this.resourcesNeeded.length > 0 ? this.resourcesNeeded : 'not_provided',
    };
    const req = this.studentLaneApi.buildExamReflectionSubmitRequest(this.examSessionId, body);
    const resp = await this.studentLaneApi.getApiClient().sendHttpRequest(req.method, req.url, req.headers, body);
    if (resp !== null && resp.status >= 200 && resp.status < 300) {
      this.actionMessage = 'Reflection accepted by backend.';
      this.loadState = ExamLoadState.SUBMITTED;
    } else if (resp !== null && resp.status === 401) {
      this.actionMessage = 'Please sign in again before submitting reflection.';
      this.loadState = ExamLoadState.ERROR;
    } else {
      this.actionMessage = 'Backend did not accept the reflection; no unverified success emitted.';
      this.loadState = ExamLoadState.ERROR;
    }
    this.isSubmitting = false;
  }

  build() {
    Column() {
      Text('Exam Reflection')
        .fontSize(24).fontWeight(FontWeight.Bold).padding(16);

      Text('What was hardest in this exam?')
        .fontSize(16).padding({ left: 16, right: 16 });

      if (this.actionMessage.length > 0) {
        Text(this.actionMessage)
          .fontSize(13)
          .fontColor(this.loadState === ExamLoadState.SUBMITTED ? '#2E7D32' : '#D32F2F')
          .padding({ left: 16, right: 16, bottom: 8 });
      }

      TextInput({ text: this.feedback })
        .type(InputType.Normal).maxLength(500).height(120)
        .onChange((v: string) => { this.feedback = v; })
        .margin(16);

      TextInput({ placeholder: 'Strategy for next time', text: this.strategy })
        .type(InputType.Normal).maxLength(300)
        .onChange((v: string) => { this.strategy = v; })
        .margin({ left: 16, right: 16, bottom: 12 });

      TextInput({ placeholder: 'Resources needed', text: this.resourcesNeeded })
        .type(InputType.Normal).maxLength(300)
        .onChange((v: string) => { this.resourcesNeeded = v; })
        .margin({ left: 16, right: 16, bottom: 12 });

      Button('Submit Reflection')
        .enabled(!this.isSubmitting && this.feedback.length > 10)
        .onClick(() => { this.handleSubmitReflection(); });
    }
    .width('100%').height('100%');
  }
}
