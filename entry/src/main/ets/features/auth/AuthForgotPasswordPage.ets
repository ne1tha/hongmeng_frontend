// AuthForgotPasswordPage.ets — W2 Student Lane: Forgot Password page
//
// ArkUI native forgot password. Mirrors web app/(auth)/auth/forgot-password/page.tsx (209 LOC).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, ErrorDisplayTier } from '../../common/ApiClient';

@Component
export struct AuthForgotPasswordPage {
  @State email: string = '';
  @State isSubmitting: boolean = false;
  @State isSent: boolean = false;
  @State errorMessage: string = '';
  @State navigationMessage: string = '';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
  }

  private handleSubmit(): void {
    if (!this.email || !this.email.includes('@')) {
      this.errorMessage = 'Please enter a valid email address.';
      return;
    }

    this.isSubmitting = true;
    // In real runtime: POST /api/auth/forgot-password { email }
    // On success: show confirmation; on failure: show error
    // Mirror web behavior: always show success to avoid email enumeration
    this.isSent = true;
    this.isSubmitting = false;
  }

  build() {
    Column() {
      if (this.isSent) {
        Text('Check Your Email')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 8 });

        Text(`If an account exists for ${this.email}, we've sent a password reset link.`)
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 24 });

    Button('Back to Sign In')
          .type(ButtonType.Capsule)
          .onClick(() => { this.navigationMessage = '请返回入口页登录：student@nexus.edu / Nexus@2026。'; });
        if (this.navigationMessage.length > 0) {
          Text(this.navigationMessage).fontSize(13).fontColor('#1976D2').margin({ top: 12 });
        }
      } else {
        Text('Forgot Password')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 8 });

        Text('Enter your email and we\'ll send you a reset link.')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 24 });

        TextInput({ placeholder: 'Email', text: this.email })
          .type(InputType.Email)
          .onChange((value: string) => { this.email = value; })
          .margin({ bottom: 12 });

        if (this.errorMessage) {
          Text(this.errorMessage)
            .fontColor('#D32F2F')
            .fontSize(14)
            .margin({ bottom: 12 });
        }

        Button('Send Reset Link')
          .type(ButtonType.Capsule)
          .enabled(!this.isSubmitting)
          .onClick(() => { this.handleSubmit(); });

        Text('Back to Sign In')
          .fontColor('#1976D2')
          .margin({ top: 16 })
          .onClick(() => { this.navigationMessage = '请返回入口页登录，当前重置表单内容已保留。'; });
        if (this.navigationMessage.length > 0) {
          Text(this.navigationMessage).fontSize(13).fontColor('#1976D2').margin({ top: 8 });
        }
      }
    }
    .width('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center);
  }
}
