// AuthLoginPage.ets — W2 Student Lane: Login page
//
// ArkUI native login page. Mirrors web app/(auth)/auth/login/page.tsx.
// Uses W1 AuthClient for 2FA state machine and token session model.
// Cookie model → native Bearer token model (W0-ARCH v2 §4).
//
// Evidence ceiling: shape_validated_host_static.
// Real login requires backend runtime + DevEco emulator.

import { AuthClient, TwoFactorState, MeHydrationStatus } from '../../common/AuthClient';
import { ApiClient, ErrorDisplayTier, StudentDTO } from '../../common/ApiClient';
import { ErrorMapper, ErrorSource } from '../../common/ErrorMapper';
import { RuntimeConfig } from '../../common/RuntimeConfig';

// ============================================================================
// Login page state model
// ============================================================================

enum LoginPageState {
  IDLE = 'IDLE',
  SUBMITTING = 'SUBMITTING',
  AWAITING_2FA = 'AWAITING_2FA',
  SUCCESS = 'SUCCESS',
  ERROR = 'ERROR',
  NETWORK_OFFLINE = 'NETWORK_OFFLINE',
}

interface LoginFormData {
  email: string;
  password: string;
  totpCode: string;
}

// ============================================================================
// AuthLoginPage component (shape — for DevEco build)
// ============================================================================

@Component
export struct AuthLoginPage {
  @State pageState: LoginPageState = LoginPageState.IDLE;
  @State formData: LoginFormData = { email: '', password: '', totpCode: '' };
  @State errorMessage: string = '';
  @State errorTier: ErrorDisplayTier = ErrorDisplayTier.INLINE;
  @State showPassword: boolean = false;
  @State navigationMessage: string = '';
  @State passkeyMessage: string = '';

  private authClient: AuthClient | null = null;
  private apiClient: ApiClient | null = null;
  private errorMapper: ErrorMapper = new ErrorMapper();

  aboutToAppear(): void {
    this.apiClient = new ApiClient();
    this.authClient = new AuthClient(this.apiClient);
  }

  // ---- 2FA state machine integration ----

  private async handleLoginSubmit(): Promise<void> {
    if (!this.formData.email || !this.formData.password) {
      this.pageState = LoginPageState.ERROR;
      this.errorMessage = 'Please enter email and password.';
      this.errorTier = ErrorDisplayTier.INLINE;
      return;
    }

    this.pageState = LoginPageState.SUBMITTING;
    if (this.authClient) {
      // W0-ARCH v2 §4: beginCredentialSubmission transitions ANONYMOUS → SUBMITTING_CREDENTIALS
      try {
        this.authClient.beginCredentialSubmission(this.formData.email, this.formData.password);
      } catch (_) {
        this.authClient.clearSession();
        this.authClient.beginCredentialSubmission(this.formData.email, this.formData.password);
      }
    }

    if (RuntimeConfig.shouldUseMockData()) {
      // Local runtime preview is explicitly labeled; it is not backend proof.
      const twoFactorState = this.authClient?.getTwoFactorState();
      if (twoFactorState === TwoFactorState.SUBMITTING_CREDENTIALS) {
        if (this.formData.email.indexOf('2fa') >= 0) {
          this.authClient?.onCredentialsAccepted('local-preview-challenge', 'totp');
          this.pageState = LoginPageState.AWAITING_2FA;
          this.errorMessage = '';
          this.navigationMessage = '本地预览：未连接真实后端，二次验证不会作为集成证据。';
          return;
        }
      }
      this.pageState = LoginPageState.SUCCESS;
      this.errorMessage = '';
      this.navigationMessage = '本地预览登录已完成；真实集成请使用 mockDataMode=false 和后端 Bearer 会话。';
      return;
    }

    await this.submitLiveLogin();
  }

  private async submitLiveLogin(): Promise<void> {
    if (!this.apiClient || !this.authClient) {
      this.pageState = LoginPageState.ERROR;
      this.errorMessage = 'Authentication client is not ready.';
      return;
    }

    try {
      const req = this.apiClient.buildLoginRequest(this.formData.email, this.formData.password);
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp === null) {
        this.authClient.clearSession();
        this.pageState = LoginPageState.NETWORK_OFFLINE;
        this.errorMessage = 'Unable to reach the authentication service.';
        return;
      }
      if (resp.status === 202 || (resp.body !== null && resp.body.requires_2fa)) {
        const challenge = resp.body !== null && resp.body.temp_session_id.length > 0 ? resp.body.temp_session_id : 'server-challenge';
        this.authClient.onCredentialsAccepted(challenge, 'totp');
        this.pageState = LoginPageState.AWAITING_2FA;
        this.errorMessage = '';
        this.navigationMessage = '后端要求二次验证，请输入一次性验证码。';
        return;
      }
      if (resp.status >= 200 && resp.status < 300 && resp.body !== null && resp.body.access_token.length > 0) {
        this.authClient.onCredentialsAccepted(null, null);
        const role = resp.body.role.length > 0 ? resp.body.role : 'student';
        const identityId = resp.body.user_id.length > 0 ? resp.body.user_id : resp.body.student_id;
        const studentId = identityId.length > 0 ? identityId : this.formData.email;
        const student: StudentDTO = {
          id: studentId,
          email: this.formData.email,
          role: role,
          trust_level: 0,
          reputation_score: 0,
          profile_json: {},
          created_at: new Date().toISOString(),
        };
        this.authClient.setSession({
          accessToken: resp.body.access_token,
          refreshToken: resp.body.refresh_token,
          student: student,
          expiresAt: Math.floor(Date.now() / 1000) + 3600,
          obtainedAt: Date.now(),
        });
        this.pageState = LoginPageState.SUCCESS;
        this.errorMessage = '';
        this.navigationMessage = '登录成功，已保存本次 Bearer 会话。';
        return;
      }
      this.authClient.clearSession();
      this.pageState = LoginPageState.ERROR;
      this.errorMessage = 'Login failed. Please check your credentials or try again later.';
      this.errorTier = ErrorDisplayTier.INLINE;
    } catch (_) {
      this.authClient.clearSession();
      this.pageState = LoginPageState.NETWORK_OFFLINE;
      this.errorMessage = 'Unable to connect to the configured backend.';
    }
  }

  private async handle2faSubmit(): Promise<void> {
    if (!this.formData.totpCode) {
      this.errorMessage = 'Please enter the verification code.';
      this.errorTier = ErrorDisplayTier.INLINE;
      return;
    }
    if (!this.apiClient || !this.authClient) {
      this.pageState = LoginPageState.ERROR;
      this.errorMessage = 'Authentication client is not ready.';
      return;
    }

    const ctx = this.authClient.getTwoFactorContext();
    if (!ctx.challengeId) {
      this.pageState = LoginPageState.ERROR;
      this.errorMessage = '2FA challenge expired. Please sign in again.';
      return;
    }

    this.pageState = LoginPageState.SUBMITTING;
    if (RuntimeConfig.shouldUseMockData()) {
      this.pageState = LoginPageState.SUCCESS;
      this.errorMessage = '';
      this.navigationMessage = '本地预览：二次验证通过；未调用真实 /api/v1/auth/2fa/verify。';
      return;
    }

    try {
      const req = this.apiClient.buildTwoFactorVerifyRequest(ctx.challengeId, this.formData.totpCode);
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp !== null && resp.status >= 200 && resp.status < 300 && resp.body !== null && resp.body.access_token.length > 0) {
        const student: StudentDTO = {
          id: resp.body.student_id.length > 0 ? resp.body.student_id : this.formData.email,
          email: this.formData.email,
          role: resp.body.role.length > 0 ? resp.body.role : 'student',
          trust_level: 0,
          reputation_score: 0,
          profile_json: {},
          created_at: new Date().toISOString(),
        };
        this.authClient.on2FASuccess({
          accessToken: resp.body.access_token,
          refreshToken: resp.body.refresh_token,
          student: student,
          expiresAt: Math.floor(Date.now() / 1000) + 3600,
          obtainedAt: Date.now(),
        });
        this.pageState = LoginPageState.SUCCESS;
        this.errorMessage = '';
        this.navigationMessage = '二次验证已由后端确认，Bearer 会话已保存。';
        return;
      }
      this.authClient.on2FAFailed('failed_attempts');
      this.pageState = LoginPageState.ERROR;
      this.errorMessage = 'Verification failed or expired. Please retry.';
    } catch (_) {
      this.pageState = LoginPageState.NETWORK_OFFLINE;
      this.errorMessage = 'Unable to reach the 2FA service.';
    }
  }

  private async handlePasskeyLogin(): Promise<void> {
    this.passkeyMessage = 'Checking passkey availability...';
    if (!this.apiClient) {
      this.passkeyMessage = 'SERVICE_UNAVAILABLE: passkey client is not ready; use password login.';
      return;
    }
    if (RuntimeConfig.shouldUseMockData()) {
      this.passkeyMessage = 'SERVICE_UNAVAILABLE: passkey login is not enabled in local preview; no fake login was performed.';
      return;
    }
    try {
      const req = this.apiClient.buildPasskeyLoginOptionsRequest();
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, req.body);
      if (resp === null || resp.status === 503) {
        this.passkeyMessage = 'SERVICE_UNAVAILABLE: passkey login is unavailable on this backend. Use password login.';
        return;
      }
      if (resp.status >= 200 && resp.status < 300) {
        this.passkeyMessage = 'Passkey options received. Platform credential verification is pending Harmony runtime support.';
        return;
      }
      this.passkeyMessage = `SERVICE_UNAVAILABLE: passkey login returned ${resp.status}. Use password login.`;
    } catch (_) {
      this.passkeyMessage = 'SERVICE_UNAVAILABLE: cannot reach passkey service. Use password login.';
    }
  }

  // ---- Network transition handling (W0-ARCH v2 §4) ----

  private onNetworkLost(): void {
    if (this.authClient) {
      this.authClient.onNetworkLost();
    }
    this.pageState = LoginPageState.NETWORK_OFFLINE;
  }

  private onNetworkRestored(): void {
    if (this.authClient) {
      this.authClient.onNetworkRestored();
    }
  }

  // ---- Rendering (shape reference) ----

  build() {
    Column() {
      // Header
      Text('Sign In')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 24 });

      // Email input
      TextInput({ placeholder: 'Email', text: this.formData.email })
        .type(InputType.Email)
        .onChange((value: string) => { this.formData.email = value; })
        .margin({ bottom: 12 });

      // Password input
      Row() {
        TextInput({ placeholder: 'Password', text: this.formData.password })
          .type(this.showPassword ? InputType.Normal : InputType.Password)
          .onChange((value: string) => { this.formData.password = value; })
          .layoutWeight(1);
        Button(this.showPassword ? 'Hide' : 'Show')
          .onClick(() => { this.showPassword = !this.showPassword; });
      }
      .margin({ bottom: 12 });

      // 2FA field (conditional)
      if (this.pageState === LoginPageState.AWAITING_2FA) {
        TextInput({ placeholder: 'Verification code', text: this.formData.totpCode })
          .type(InputType.Number)
          .maxLength(6)
          .onChange((value: string) => { this.formData.totpCode = value; })
          .margin({ bottom: 12 });
      }

      // Error display
      if (this.pageState === LoginPageState.ERROR) {
        Text(this.errorMessage)
          .fontColor('#D32F2F')
          .fontSize(14)
          .margin({ bottom: 12 });
      }

      if (this.pageState === LoginPageState.SUCCESS || this.navigationMessage.length > 0) {
        Text(this.navigationMessage.length > 0 ? this.navigationMessage : 'Signed in.')
          .fontColor('#2E7D32')
          .fontSize(14)
          .margin({ bottom: 12 });
      }

      // Network offline indicator
      if (this.pageState === LoginPageState.NETWORK_OFFLINE) {
        Text('No network connection. Please check and retry.')
          .fontColor('#F57C00')
          .fontSize(14)
          .margin({ bottom: 12 });
      }

      // Submit button
      Button(this.pageState === LoginPageState.AWAITING_2FA ? 'Verify' : 'Sign In')
        .type(ButtonType.Capsule)
        .enabled(this.pageState !== LoginPageState.SUBMITTING)
        .onClick(() => {
          if (this.pageState === LoginPageState.AWAITING_2FA) {
            this.handle2faSubmit();
          } else {
            this.handleLoginSubmit();
          }
        });

      Button('Use passkey')
        .type(ButtonType.Normal)
        .backgroundColor('#F5F5F5')
        .margin({ top: 8 })
        .onClick(() => { this.handlePasskeyLogin(); });

      if (this.passkeyMessage.length > 0) {
        Text(this.passkeyMessage)
          .fontColor(this.passkeyMessage.indexOf('SERVICE_UNAVAILABLE') >= 0 ? '#B45309' : '#1976D2')
          .fontSize(13)
          .margin({ top: 8 });
      }

      // Register link
      Row() {
        Text("Don't have an account? ");
        Text('Register')
          .fontColor('#1976D2')
          .onClick(() => {
            this.navigationMessage = '请返回入口页点击“注册账号”，或使用课堂账号 student@nexus.edu / Nexus@2026 登录。';
          });
      }
      .margin({ top: 16 });

      // Forgot password link
      Text('Forgot password?')
        .fontColor('#1976D2')
        .margin({ top: 8 })
        .onClick(() => {
          this.navigationMessage = '请返回入口页点击“忘记密码”，当前页已保留登录输入。';
        });
    }
    .width('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center);
  }
}
