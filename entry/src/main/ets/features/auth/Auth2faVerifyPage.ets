// Auth2faVerifyPage.ets — W2 Student Lane: 2FA verification page
//
// ArkUI native 2FA verification. Mirrors web app/(auth)/auth/2fa-verify/page.tsx.
// W0-ARCH v2 §4: challengeId lives only in memory; app kill clears challenge.
//
// Evidence ceiling: shape_validated_host_static.

import { AuthClient, TwoFactorState } from '../../common/AuthClient';
import { ApiClient, ErrorDisplayTier } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';

@Component
export struct Auth2faVerifyPage {
  @State totpCode: string = '';
  @State challengeToken: string = '';
  @State errorMessage: string = '';
  @State statusMessage: string = '';
  @State attemptsRemaining: number = 3;
  @State isSubmitting: boolean = false;

  private authClient: AuthClient | null = null;
  private apiClient: ApiClient | null = null;

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.authClient = new AuthClient(this.apiClient);
    // W0-ARCH v2 §4: If not in AWAITING_2FA state, redirect to login
    // (challengeId was lost on app kill/background)
    const state = this.authClient?.getTwoFactorState();
    if (state !== TwoFactorState.AWAITING_2FA) {
      // Navigate back to login — no 2FA context available
    }
    const ctx = this.authClient?.getTwoFactorContext();
    if (ctx) {
      this.attemptsRemaining = ctx.attemptsRemaining;
    }
  }

  private async handleVerify(): Promise<void> {
    if (!this.totpCode || this.totpCode.length < 6) {
      this.errorMessage = 'Please enter the 6-digit code.';
      return;
    }
    if (!this.challengeToken && this.authClient) {
      const ctx = this.authClient.getTwoFactorContext();
      this.challengeToken = ctx.challengeId ?? '';
    }
    if (!this.challengeToken) {
      this.errorMessage = '2FA challenge expired. Please return to sign in.';
      return;
    }

    this.isSubmitting = true;
    this.errorMessage = '';
    this.statusMessage = 'Verifying code...';

    if (RuntimeConfig.shouldUseMockData()) {
      this.statusMessage = '离线模式：2FA code accepted on this device; no backend integration claim.';
      this.isSubmitting = false;
      return;
    }

    try {
      if (!this.apiClient) { throw new Error('api client missing'); }
      const req = this.apiClient.buildTwoFactorVerifyRequest(this.challengeToken, this.totpCode);
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp !== null && resp.status >= 200 && resp.status < 300) {
        this.statusMessage = 'Two-factor verification completed by backend.';
        this.isSubmitting = false;
        return;
      }
      if (this.authClient && this.authClient.getTwoFactorState() === TwoFactorState.AWAITING_2FA) { this.authClient.on2FAFailed('failed_attempts'); }
      const nextAttempts = this.authClient ? this.authClient.getTwoFactorContext().attemptsRemaining : this.attemptsRemaining - 1;
      this.attemptsRemaining = nextAttempts;
      this.errorMessage = `Verification failed. Attempts remaining: ${this.attemptsRemaining}`;
      this.statusMessage = '';
    } catch (_) {
      this.errorMessage = 'Unable to reach authentication service. Please retry.';
      this.statusMessage = '';
    }
    this.isSubmitting = false;
  }

  private handleCancel(): void {
    if (this.authClient) {
      this.authClient.on2FAFailed('user_cancelled');
    }
    // Navigate back to login
  }

  build() {
    Column() {
      Text('Two-Factor Authentication')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 8 });

      Text('Enter the verification code sent to your device. If opened directly, paste the backend challenge token from login.')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 16 });

      TextInput({ placeholder: 'Challenge token from sign-in', text: this.challengeToken })
        .onChange((value: string) => { this.challengeToken = value; })
        .margin({ bottom: 12 });

      TextInput({ placeholder: '000000', text: this.totpCode })
        .type(InputType.Number)
        .maxLength(6)
        .fontSize(32)
        .textAlign(TextAlign.Center)
        .onChange((value: string) => { this.totpCode = value; })
        .margin({ bottom: 12 });

      Text(`Attempts remaining: ${this.attemptsRemaining}`)
        .fontSize(12)
        .fontColor(this.attemptsRemaining <= 1 ? '#D32F2F' : '#999999')
        .margin({ bottom: 16 });

      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontColor('#D32F2F')
          .fontSize(14)
          .margin({ bottom: 12 });
      }

      if (this.statusMessage.length > 0) {
        Text(this.statusMessage)
          .fontColor('#1976D2')
          .fontSize(13)
          .margin({ bottom: 12 });
      }

      Button('Verify')
        .type(ButtonType.Capsule)
        .enabled(!this.isSubmitting)
        .onClick(() => { this.handleVerify(); });

      Button('Cancel')
        .type(ButtonType.Normal)
        .backgroundColor('#F5F5F5')
        .margin({ top: 8 })
        .onClick(() => { this.handleCancel(); });
    }
    .width('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center);
  }
}
