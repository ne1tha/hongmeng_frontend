// AuthRegisterPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { AuthRegisterPage as FeaturePage } from '../features/auth/AuthRegisterPage';

@Entry
@Component
struct AuthRegisterPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
