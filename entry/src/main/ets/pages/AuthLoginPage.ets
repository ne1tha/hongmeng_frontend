// AuthLoginPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { AuthLoginPage as FeaturePage } from '../features/auth/AuthLoginPage';

@Entry
@Component
struct AuthLoginPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
