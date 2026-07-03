// AuthVerifyEmailPage.ets — W2 Student Lane: Email verification page
//
// ArkUI native email verification. Mirrors web app/(auth)/auth/verify-email/page.tsx (326 LOC).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, ErrorDisplayTier } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';

@Component
export struct AuthVerifyEmailPage {
  @State isVerifying: boolean = true;
  @State isVerified: boolean = false;
  @State errorMessage: string = '';
  @State email: string = '';
  @State verificationToken: string = '';
  @State statusMessage: string = '';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    // In real runtime: read verification token from route/deep-link params.
    this.isVerifying = false;
  }

  private async handleVerify(): Promise<void> {
    if (this.verificationToken.length === 0) {
      this.errorMessage = 'Verification token is required.';
      return;
    }
    this.isVerifying = true;
    this.errorMessage = '';
    this.statusMessage = 'Verifying email...';
    if (RuntimeConfig.shouldUseMockData()) {
      this.isVerified = true;
      this.statusMessage = '本地预览：未调用真实 /api/v1/auth/verify-email。';
      this.isVerifying = false;
      return;
    }
    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildVerifyEmailRequest(this.verificationToken);
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp !== null && resp.status >= 200 && resp.status < 300) {
        this.isVerified = true;
        this.statusMessage = 'Email verified by backend.';
      } else if (resp !== null) {
        this.errorMessage = `Verification failed with backend status ${resp.status}.`;
        this.statusMessage = '';
      } else {
        this.errorMessage = 'Unable to reach verification service.';
        this.statusMessage = '';
      }
    } catch (_) {
      this.errorMessage = 'Unable to reach verification service.';
      this.statusMessage = '';
    }
    this.isVerifying = false;
  }

  private async handleResend(): Promise<void> {
    this.errorMessage = '';
    this.statusMessage = 'Sending verification email...';
    if (RuntimeConfig.shouldUseMockData()) {
      this.statusMessage = '本地预览：验证邮件未由真实后端发送。';
      return;
    }
    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildSendVerificationEmailRequest();
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp !== null && resp.status >= 200 && resp.status < 300) {
        this.statusMessage = 'Verification email request accepted by backend.';
      } else if (resp !== null && resp.status === 401) {
        this.statusMessage = '';
        this.errorMessage = 'Please sign in before resending verification email.';
      } else if (resp !== null) {
        this.statusMessage = '';
        this.errorMessage = `Resend failed with backend status ${resp.status}.`;
      } else {
        this.statusMessage = '';
        this.errorMessage = 'Unable to reach verification email service.';
      }
    } catch (_) {
      this.statusMessage = '';
      this.errorMessage = 'Unable to reach verification email service.';
    }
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

        Text('We sent a verification link to your email. Paste the token if the deep link opened this page directly.')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 16 });

        TextInput({ placeholder: 'Verification token', text: this.verificationToken })
          .onChange((value: string) => { this.verificationToken = value; })
          .margin({ bottom: 12 });

        Button('Verify Email Token')
          .type(ButtonType.Capsule)
          .enabled(!this.isVerifying)
          .onClick(() => { this.handleVerify(); })
          .margin({ bottom: 12 });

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
