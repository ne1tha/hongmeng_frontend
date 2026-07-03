#!/usr/bin/env tsx
import { readFileSync } from 'node:fs';

let passed = 0;
let failed = 0;
const failures: string[] = [];
function assert(condition: boolean, message: string): void {
  if (condition) { passed += 1; console.log(`  ✓ ${message}`); }
  else { failed += 1; failures.push(message); console.error(`  ✗ ${message}`); }
}
function read(path: string): string { return readFileSync(path, 'utf-8'); }

console.log('\n=== W2 Auth/Public Lane Static Guard ===\n');

const api = read('entry/src/main/ets/common/ApiClient.ets');
const auth = read('entry/src/main/ets/common/AuthClient.ets');
const login = read('entry/src/main/ets/features/auth/AuthLoginPage.ets');
const twofa = read('entry/src/main/ets/features/auth/Auth2faVerifyPage.ets');
const forgot = read('entry/src/main/ets/features/auth/AuthForgotPasswordPage.ets');
const reset = read('entry/src/main/ets/features/auth/AuthResetPasswordPage.ets');
const verify = read('entry/src/main/ets/features/auth/AuthVerifyEmailPage.ets');
const register = read('entry/src/main/ets/features/auth/AuthRegisterPage.ets');
const onboarding = read('entry/src/main/ets/features/onboarding/OnboardingPage.ets');
const publicPages = read('entry/src/main/ets/features/public/PublicPages.ets');
const routes = read('entry/src/main/ets/features/StudentLaneRouteRegistry.ets');
const index = read('entry/src/main/ets/pages/Index.ets');
const publicCoursesWrapper = read('entry/src/main/ets/pages/PublicCoursesPage.ets');

assert(api.includes('AUTH_2FA_VERIFY') && api.includes('/auth/2fa/verify'), 'ApiClient exposes direct 2FA backend endpoint');
assert(api.includes('AUTH_FORGOT_PASSWORD') && api.includes('buildForgotPasswordRequest'), 'ApiClient exposes forgot-password live request builder');
assert(api.includes('AUTH_RESET_PASSWORD') && api.includes('buildResetPasswordRequest'), 'ApiClient exposes reset-password live request builder');
assert(api.includes('AUTH_VERIFY_EMAIL') && api.includes('buildVerifyEmailRequest'), 'ApiClient exposes verify-email live request builder');
assert(api.includes('AUTH_SEND_VERIFICATION_EMAIL') && api.includes('buildSendVerificationEmailRequest'), 'ApiClient exposes resend verification request builder');
assert(api.includes('AUTH_PASSKEY_LOGIN_OPTIONS') && api.includes('AUTH_PASSKEY_LOGIN_VERIFY'), 'ApiClient exposes passkey endpoint boundary');
assert(api.includes('AUTH_ONBOARDING_PROFILE') && api.includes('/students/me/profile'), 'ApiClient exposes onboarding profile backend write path');
assert(api.includes('buildGetResourceRequest'), 'ApiClient exposes resource detail request builder');
assert(api.includes('user_id') && api.includes("obj['user']"), 'ApiResponseBody can extract web-style backend user identity');

assert(auth.includes('buildTwoFactorVerifyRequest') && auth.includes('buildPasskeyLoginOptionsRequest'), 'AuthClient forwards new auth/public request builders');
assert(login.includes('SERVICE_UNAVAILABLE') && login.includes('no sign-in was performed'), 'AuthLoginPage reports passkey unavailable instead of unsupported sign-in');
assert(login.includes('LIVE_BACKEND') || login.includes('Bearer 会话'), 'AuthLoginPage labels live Bearer session path');
assert(twofa.includes('buildTwoFactorVerifyRequest') && twofa.includes('challengeToken'), '2FA page posts backend challenge token/code');
assert(forgot.includes('buildForgotPasswordRequest') && forgot.includes('email enumeration'), 'Forgot password page uses backend path and neutral enumeration-safe handling');
assert(reset.includes('buildResetPasswordRequest') && reset.includes('Reset token is required'), 'Reset password page requires token and posts backend request');
assert(verify.includes('buildVerifyEmailRequest') && verify.includes('buildSendVerificationEmailRequest'), 'Verify email page calls verify/resend backend paths');
assert(register.includes('buildRegisterRequest') && register.includes('离线模式'), 'Register page labels offline mode and preserves live register path');
assert(onboarding.includes('buildOnboardingProfileRequest') && onboarding.includes('requires Bearer auth'), 'Onboarding writes profile via backend and exposes auth boundary');

assert(publicPages.includes('Offline content · not backend evidence'), 'Public pages label offline content as not backend evidence');
assert(publicPages.includes('PublicLoadState.PERMISSION') && publicPages.includes('no unverified course list is shown'), 'Public courses show permission boundary without unverified data');
assert(publicPages.includes('Resources endpoint requires Bearer auth') && publicPages.includes('upload/list success is not confirmed'), 'Resources show auth boundary without unverified upload/list success');
assert(publicPages.includes('SERVICE_UNAVAILABLE') && publicPages.includes('Retry'), 'Public pages include finite unavailable/retry states');
assert(publicPages.includes('隐私政策') && publicPages.includes('服务条款'), 'Legal pages are product content, not placeholders');
assert(publicCoursesWrapper.includes('../features/public/PublicPages'), 'PublicCourses wrapper uses public feature implementation, not authenticated student page');

for (const id of ['authForgotPassword','authResetPassword','authVerifyEmail','onboarding','publicCourses','publicCourseDetail','resources','resourceDetail','legalPrivacy','legalTerms']) {
  assert(routes.includes(`id: '${id}'`), `route registry contains ${id}`);
}

assert(index.includes('LIVE_BACKEND_IDENTITY'), 'Index role entry records live backend identity source');
assert(index.includes('does not synthesize live metrics'), 'Index avoids presenting local dashboard metrics as live backend data');

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failed > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
process.exit(failed > 0 ? 1 : 0);
