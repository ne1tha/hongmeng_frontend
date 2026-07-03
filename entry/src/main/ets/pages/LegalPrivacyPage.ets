// LegalPrivacyPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { LegalPrivacyPage as FeaturePage } from '../features/public/PublicPages';

@Entry
@Component
struct LegalPrivacyPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
