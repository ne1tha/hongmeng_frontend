// AuthForgotPasswordPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { AuthForgotPasswordPage as FeaturePage } from '../features/auth/AuthForgotPasswordPage';

@Entry
@Component
struct AuthForgotPasswordPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
