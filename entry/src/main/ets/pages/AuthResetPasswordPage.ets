// AuthResetPasswordPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { AuthResetPasswordPage as FeaturePage } from '../features/auth/AuthResetPasswordPage';

@Entry
@Component
struct AuthResetPasswordPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
