// OnboardingPage.ets — W2 Student Lane: Onboarding page
//
// ArkUI native onboarding wizard. Mirrors web app/(onboard)/onboarding/page.tsx (1139 LOC).
// W0-ARCH v2 §5: 1139 LOC → split into ~4-5 smaller screens before port.
// This module provides the multi-step wizard shell + sub-steps.
//
// Risk factors: large_page, localStorage → TokenStore.
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, OnboardingProfileRequest } from '../../common/ApiClient';
import { AuthClient } from '../../common/AuthClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';

enum OnboardingStep {
  WELCOME = 'WELCOME',
  PROFILE = 'PROFILE',
  INTERESTS = 'INTERESTS',
  GOALS = 'GOALS',
  COMPLETE = 'COMPLETE',
}

const TOTAL_STEPS = 4; // WELCOME through GOALS

@Component
export struct OnboardingPage {
  @State currentStep: OnboardingStep = OnboardingStep.WELCOME;
  @State stepIndex: number = 0;
  @State isLoading: boolean = false;
  @State errorMessage: string = '';
  @State completionMessage: string = '';

  // Form data
  @State displayName: string = '';
  @State selectedInterests: string[] = [];
  @State learningGoal: string = '';
  @State priorKnowledge: string = 'beginner';
  @State dailyMinutes: string = '30';
  @State helpStyle: string = 'search';

  private apiClient: ApiClient | null = null;
  private authClient: AuthClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.authClient = new AuthClient(this.apiClient);
    // In real runtime: GET /api/auth/onboarding to check state
    // If already onboarded, navigate to dashboard
  }

  private nextStep(): void {
    if (this.currentStep === OnboardingStep.GOALS) {
      this.completeOnboarding();
      return;
    }
    const steps = [OnboardingStep.WELCOME, OnboardingStep.PROFILE, OnboardingStep.INTERESTS, OnboardingStep.GOALS];
    const idx = steps.indexOf(this.currentStep);
    if (idx < steps.length - 1) {
      this.stepIndex = idx + 1;
      this.currentStep = steps[idx + 1];
    }
  }

  private prevStep(): void {
    const steps = [OnboardingStep.WELCOME, OnboardingStep.PROFILE, OnboardingStep.INTERESTS, OnboardingStep.GOALS];
    const idx = steps.indexOf(this.currentStep);
    if (idx > 0) {
      this.stepIndex = idx - 1;
      this.currentStep = steps[idx - 1];
    }
  }

  private async completeOnboarding(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    const profile: OnboardingProfileRequest = {
      prior_knowledge_level: this.priorKnowledge.length > 0 ? this.priorKnowledge : 'beginner',
      learning_goals: this.learningGoal.length > 0 ? [this.learningGoal] : [],
      daily_minutes: Number.parseInt(this.dailyMinutes) > 0 ? Number.parseInt(this.dailyMinutes) : null,
      help_seeking_style: this.helpStyle.length > 0 ? this.helpStyle : null,
      free_text_note: this.displayName.length > 0 ? `display_name:${this.displayName}` : null,
    };

    if (RuntimeConfig.shouldUseMockData()) {
      this.currentStep = OnboardingStep.COMPLETE;
      this.completionMessage = '本地预览：学习画像未写入真实后端；live mode 会 PATCH /api/v1/students/me/profile。';
      this.isLoading = false;
      return;
    }

    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildOnboardingProfileRequest(profile);
      const resp = await this.apiClient.sendHttpRequest('PATCH', req.url, req.headers, req.body);
      if (resp !== null && resp.status >= 200 && resp.status < 300) {
        this.currentStep = OnboardingStep.COMPLETE;
        this.completionMessage = '学习画像已由后端保存，可进入学生工作台。';
      } else if (resp !== null && (resp.status === 401 || resp.status === 403)) {
        this.errorMessage = '请先登录：onboarding profile endpoint requires Bearer auth.';
      } else if (resp !== null) {
        this.errorMessage = `Onboarding save failed with backend status ${resp.status}.`;
      } else {
        this.errorMessage = 'Unable to reach onboarding service. Please retry.';
      }
    } catch (_) {
      this.errorMessage = 'Unable to reach onboarding service. Please retry.';
    }
    this.isLoading = false;
  }


  build() {
    Column() {
      // Progress bar
      if (this.currentStep !== OnboardingStep.COMPLETE) {
        Row() {
          Progress({ value: (this.stepIndex + 1) * 100 / TOTAL_STEPS, total: 100, type: ProgressType.Linear })
            .width('100%').height(4);
        }
        .width('100%').padding({ left: 16, right: 16, top: 16 });
      }

      // Step content
      if (this.currentStep === OnboardingStep.WELCOME) {
        Column() {
          Text('Welcome to Pyxcel!')
            .fontSize(28).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
          Text('Let\'s set up your learning profile in just a few steps.')
            .fontSize(16).fontColor('#666666').textAlign(TextAlign.Center);
        }
        .padding(32).justifyContent(FlexAlign.Center).layoutWeight(1);
      } else if (this.currentStep === OnboardingStep.PROFILE) {
        Column() {
          Text('Your Profile')
            .fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 16 });
          TextInput({ placeholder: 'Display name', text: this.displayName })
            .onChange((v: string) => { this.displayName = v; })
            .margin({ bottom: 12 });
        }
        .padding(24).layoutWeight(1);
      } else if (this.currentStep === OnboardingStep.INTERESTS) {
        Column() {
          Text('What interests you?')
            .fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 16 });
          Text('Choose starter tracks; these become learning_goals in backend profile_json.')
            .fontSize(14).fontColor('#666666').margin({ bottom: 16 });
          ForEach(['Python 基础', '数据结构', 'Pandas 数据分析'], (item: string) => {
            Button(item)
              .type(ButtonType.Normal)
              .margin({ bottom: 8 })
              .onClick(() => { this.learningGoal = item; });
          });
          if (this.learningGoal.length > 0) {
            Text(`Selected: ${this.learningGoal}`).fontSize(13).fontColor('#1976D2');
          }
        }
        .padding(24).layoutWeight(1);
      } else if (this.currentStep === OnboardingStep.GOALS) {
        Column() {
          Text('Learning Goals')
            .fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 16 });
          TextInput({ placeholder: 'What do you want to achieve?', text: this.learningGoal })
            .type(InputType.Normal).maxLength(200)
            .onChange((v: string) => { this.learningGoal = v; })
            .margin({ bottom: 12 });
          TextInput({ placeholder: 'Daily minutes, e.g. 30', text: this.dailyMinutes })
            .type(InputType.Number)
            .onChange((v: string) => { this.dailyMinutes = v; })
            .margin({ bottom: 12 });
          TextInput({ placeholder: 'Help style: search / think / ask_peers', text: this.helpStyle })
            .onChange((v: string) => { this.helpStyle = v; });
        }
        .padding(24).layoutWeight(1);
      } else if (this.currentStep === OnboardingStep.COMPLETE) {
        Column() {
          Text('You\'re All Set!')
            .fontSize(28).fontWeight(FontWeight.Bold).fontColor('#2E7D32')
            .margin({ bottom: 12 });
          Text('Your profile is ready. Start exploring your courses!')
            .fontSize(16).fontColor('#666666').textAlign(TextAlign.Center);
          if (this.completionMessage.length > 0) {
            Text(this.completionMessage)
              .fontSize(13)
              .fontColor('#1976D2')
              .textAlign(TextAlign.Center)
              .margin({ top: 12 });
          }
          Button('Go to Dashboard')
            .type(ButtonType.Capsule).margin({ top: 24 })
            .onClick(() => { this.completionMessage = '请返回首页，学生工作台已可用。'; });
        }
        .padding(32).justifyContent(FlexAlign.Center).layoutWeight(1);
      }

      if (this.errorMessage.length > 0) {
        Text(this.errorMessage)
          .fontSize(13)
          .fontColor('#D32F2F')
          .padding({ left: 16, right: 16, bottom: 8 });
      }

      // Navigation buttons
      if (this.currentStep !== OnboardingStep.COMPLETE) {
        Row() {
          if (this.stepIndex > 0) {
            Button('Back')
              .type(ButtonType.Normal).backgroundColor('#F5F5F5')
              .onClick(() => { this.prevStep(); });
          } else {
            Button('Skip')
              .type(ButtonType.Normal).backgroundColor('#F5F5F5')
              .onClick(() => { this.completeOnboarding(); });
          }
          Blank();
          Button(this.currentStep === OnboardingStep.GOALS ? 'Finish' : 'Next')
            .type(ButtonType.Capsule)
            .enabled(!this.isLoading)
            .onClick(() => { this.nextStep(); });
        }
        .width('100%').padding(16);
      }
    }
    .width('100%').height('100%');
  }
}
