// Auth2faVerifyPage.ets — W2 Student Lane: 2FA verification page
//
// ArkUI native 2FA verification. Mirrors web app/(auth)/auth/2fa-verify/page.tsx.
// W0-ARCH v2 §4: challengeId lives only in memory; app kill clears challenge.
//
// Evidence ceiling: shape_validated_host_static.

import { AuthClient, TwoFactorState } from '../../common/AuthClient';
import { ApiClient, ErrorDisplayTier } from '../../common/ApiClient';

@Component
export struct Auth2faVerifyPage {
  @State totpCode: string = '';
  @State errorMessage: string = '';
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

  private handleVerify(): void {
    if (!this.totpCode || this.totpCode.length < 6) {
      this.errorMessage = 'Please enter the 6-digit code.';
      return;
    }

    this.isSubmitting = true;
    // In real runtime: POST /api/auth/2fa-verify
    // On success: authClient.on2FASuccess(session)
    // On failure: authClient.on2FAFailed('failed_attempts')
    //   3 failed → reset to ANONYMOUS, return to login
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

      Text('Enter the verification code sent to your device.')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 24 });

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
