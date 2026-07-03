// AuthVerifyEmailPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { AuthVerifyEmailPage as FeaturePage } from '../features/auth/AuthVerifyEmailPage';

@Entry
@Component
struct AuthVerifyEmailPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
