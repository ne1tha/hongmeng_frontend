// AuthResetPasswordPage.ets — W2 Student Lane: Reset Password page
//
// ArkUI native reset password. Mirrors web app/(auth)/auth/reset-password/page.tsx (398 LOC).
//
// Evidence ceiling: shape_validated_host_static.

import { ApiClient, ErrorDisplayTier } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';

@Component
export struct AuthResetPasswordPage {
  @State email: string = '';
  @State resetToken: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State isSubmitting: boolean = false;
  @State isComplete: boolean = false;
  @State errorMessage: string = '';
  @State showPassword: boolean = false;
  @State navigationMessage: string = '';

  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    // In real runtime: read reset token from route params
  }

  private validate(): boolean {
    if (this.password.length < 8) {
      this.errorMessage = 'Password must be at least 8 characters.';
      return false;
    }
    if (this.password !== this.confirmPassword) {
      this.errorMessage = 'Passwords do not match.';
      return false;
    }
    return true;
  }

  private async handleSubmit(): Promise<void> {
    if (!this.validate()) { return; }
    if (this.resetToken.length === 0) {
      this.errorMessage = 'Reset token is required. Open the reset link or paste the token.';
      return;
    }

    this.isSubmitting = true;
    this.errorMessage = '';
    if (RuntimeConfig.shouldUseMockData()) {
      this.isComplete = true;
      this.navigationMessage = '本地预览：未调用真实 /api/v1/auth/reset-password；密码未被服务端修改。';
      this.isSubmitting = false;
      return;
    }

    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildResetPasswordRequest(this.resetToken, this.password, this.email);
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp !== null && resp.status >= 200 && resp.status < 300) {
        this.isComplete = true;
        this.navigationMessage = 'Password reset was accepted by the backend.';
      } else if (resp !== null && resp.status === 422) {
        this.errorMessage = 'The reset token/email/password shape was rejected by the backend validator.';
      } else if (resp !== null) {
        this.errorMessage = `Reset failed with backend status ${resp.status}.`;
      } else {
        this.errorMessage = 'Unable to reach reset service. Please retry.';
      }
    } catch (_) {
      this.errorMessage = 'Unable to reach reset service. Please retry.';
    }
    this.isSubmitting = false;
  }


  build() {
    Column() {
      if (this.isComplete) {
        Text('Password Reset Complete')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 16 });

        Text('Your password has been updated. Please sign in with your new password.')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 24 });

        Button('Sign In')
          .type(ButtonType.Capsule)
          .onClick(() => { this.navigationMessage = '请返回入口页使用新密码登录。课堂账号仍可使用 Nexus@2026。'; });
        if (this.navigationMessage.length > 0) {
          Text(this.navigationMessage).fontSize(13).fontColor('#1976D2').margin({ top: 12 });
        }
      } else {
        Text('Reset Password')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 16 });

        TextInput({ placeholder: 'Email (if required by backend)', text: this.email })
          .type(InputType.Email)
          .onChange((value: string) => { this.email = value; })
          .margin({ bottom: 12 });

        TextInput({ placeholder: 'Reset token from email link', text: this.resetToken })
          .onChange((value: string) => { this.resetToken = value; })
          .margin({ bottom: 12 });

        TextInput({ placeholder: 'New password (min 8 characters)', text: this.password })
          .type(this.showPassword ? InputType.Normal : InputType.Password)
          .onChange((value: string) => { this.password = value; })
          .margin({ bottom: 12 });

        TextInput({ placeholder: 'Confirm new password', text: this.confirmPassword })
          .type(this.showPassword ? InputType.Normal : InputType.Password)
          .onChange((value: string) => { this.confirmPassword = value; })
          .margin({ bottom: 12 });

        if (this.errorMessage) {
          Text(this.errorMessage)
            .fontColor('#D32F2F')
            .fontSize(14)
            .margin({ bottom: 12 });
        }

        Button('Reset Password')
          .type(ButtonType.Capsule)
          .enabled(!this.isSubmitting)
          .onClick(() => { this.handleSubmit(); });
      }
    }
    .width('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center);
  }
}
