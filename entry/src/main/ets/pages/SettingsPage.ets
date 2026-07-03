// SettingsPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { SettingsPage as FeaturePage } from '../features/student/SettingsPage';

@Entry
@Component
struct SettingsPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
