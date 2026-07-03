// Auth2faVerifyPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { Auth2faVerifyPage as FeaturePage } from '../features/auth/Auth2faVerifyPage';

@Entry
@Component
struct Auth2faVerifyPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
