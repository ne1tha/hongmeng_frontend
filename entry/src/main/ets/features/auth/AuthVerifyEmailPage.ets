// AuthVerifyEmailPage.ets — W2 Student Lane: Email verification page
//
// ArkUI native email verification. Mirrors web app/(auth)/auth/verify-email/page.tsx (326 LOC).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, ErrorDisplayTier } from '../../common/ApiClient';

@Component
export struct AuthVerifyEmailPage {
  @State isVerifying: boolean = true;
  @State isVerified: boolean = false;
  @State errorMessage: string = '';
  @State email: string = '';
  @State statusMessage: string = '';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    // In real runtime: read verification token from route/deep-link params
    // PUT/POST /api/auth/verify-email { token }
  }

  private handleResend(): void {
    // In real runtime: POST /api/auth/send-verification-email
    this.errorMessage = '';
    this.statusMessage = '验证邮件已重新发送，请查看邮箱。';
  }

  build() {
    Column() {
      if (this.isVerified) {
        Text('Email Verified!')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#2E7D32')
          .margin({ bottom: 16 });

        Text('Your email has been verified. You can now sign in.')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 24 });

        Button('Continue to Sign In')
          .type(ButtonType.Capsule)
          .onClick(() => { this.statusMessage = '请返回入口页登录。'; });
      } else {
        Text('Verify Your Email')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 8 });

        Text('We sent a verification link to your email. Please check your inbox and click the link.')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 24 });

        if (this.errorMessage) {
          Text(this.errorMessage)
            .fontColor('#D32F2F')
            .fontSize(14)
            .margin({ bottom: 12 });
        }

        Button('Resend Verification Email')
          .type(ButtonType.Normal)
          .onClick(() => { this.handleResend(); });

        Button('Back to Sign In')
          .type(ButtonType.Capsule)
          .margin({ top: 12 })
          .onClick(() => { this.statusMessage = '请返回入口页登录。'; });

        if (this.statusMessage.length > 0) {
          Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 12 });
        }
      }
    }
    .width('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center);
  }
}
