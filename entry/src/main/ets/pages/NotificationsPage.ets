// NotificationsPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { NotificationsPage as FeaturePage } from '../features/student/NotificationsPage';

@Entry
@Component
struct NotificationsPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
