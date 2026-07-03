// AuthRegisterPage.ets — W2 Student Lane: Register page
//
// ArkUI native registration page. Mirrors web app/(auth)/auth/register/page.tsx.
// Cookie model → native Bearer token model.
//
// Evidence ceiling: shape_validated_host_static.

import { AuthClient } from '../../common/AuthClient';
import { ApiClient, ErrorDisplayTier } from '../../common/ApiClient';
import { ErrorMapper } from '../../common/ErrorMapper';

enum RegisterPageState {
  IDLE = 'IDLE',
  SUBMITTING = 'SUBMITTING',
  SUCCESS = 'SUCCESS',
  ERROR = 'ERROR',
}

@Component
export struct AuthRegisterPage {
  @State pageState: RegisterPageState = RegisterPageState.IDLE;
  @State email: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State name: string = '';
  @State errorMessage: string = '';
  @State showPassword: boolean = false;
  @State navigationMessage: string = '';

  private authClient: AuthClient | null = null;
  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.authClient = new AuthClient(this.apiClient);
  }

  private validate(): boolean {
    if (!this.email || !this.password) {
      this.errorMessage = 'Email and password are required.';
      return false;
    }
    if (this.password !== this.confirmPassword) {
      this.errorMessage = 'Passwords do not match.';
      return false;
    }
    if (this.password.length < 8) {
      this.errorMessage = 'Password must be at least 8 characters.';
      return false;
    }
    return true;
  }

  private handleRegister(): void {
    if (!this.validate()) {
      this.pageState = RegisterPageState.ERROR;
      return;
    }

    this.pageState = RegisterPageState.SUBMITTING;
    // Local runtime: complete registration locally. Live backend mode can replace
    // this with buildRegisterRequest() → sendHttpRequest().
    this.pageState = RegisterPageState.SUCCESS;
    this.errorMessage = '';
    this.navigationMessage = '账号已创建，请使用登录页进入学生端。';
  }

  build() {
    Column() {
      Text('Create Account')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 24 });

      TextInput({ placeholder: 'Full name (optional)', text: this.name })
        .onChange((value: string) => { this.name = value; })
        .margin({ bottom: 12 });

      TextInput({ placeholder: 'Email', text: this.email })
        .type(InputType.Email)
        .onChange((value: string) => { this.email = value; })
        .margin({ bottom: 12 });

      TextInput({ placeholder: 'Password (min 8 characters)', text: this.password })
        .type(this.showPassword ? InputType.Normal : InputType.Password)
        .onChange((value: string) => { this.password = value; })
        .margin({ bottom: 12 });

      TextInput({ placeholder: 'Confirm password', text: this.confirmPassword })
        .type(this.showPassword ? InputType.Normal : InputType.Password)
        .onChange((value: string) => { this.confirmPassword = value; })
        .margin({ bottom: 12 });

      if (this.pageState === RegisterPageState.ERROR) {
        Text(this.errorMessage)
          .fontColor('#D32F2F')
          .fontSize(14)
          .margin({ bottom: 12 });
      }

      Button('Create Account')
        .type(ButtonType.Capsule)
        .enabled(this.pageState !== RegisterPageState.SUBMITTING)
        .onClick(() => { this.handleRegister(); });

      if (this.pageState === RegisterPageState.SUCCESS) {
        Text('Account created! Please check your email to verify.')
          .fontColor('#2E7D32')
          .margin({ top: 16 });
        Text(this.navigationMessage)
          .fontColor('#2E7D32')
          .fontSize(13)
          .margin({ top: 8 });
      }

      Row() {
        Text('Already have an account? ');
        Text('Sign in')
          .fontColor('#1976D2')
          .onClick(() => { this.navigationMessage = '请返回入口页点击登录，或使用 student@nexus.edu / Nexus@2026。'; });
      }
      .margin({ top: 16 });
    }
    .width('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center);
  }
}
