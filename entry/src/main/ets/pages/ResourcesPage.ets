// ResourcesPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { ResourcesPage as FeaturePage } from '../features/public/PublicPages';

@Entry
@Component
struct ResourcesPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
