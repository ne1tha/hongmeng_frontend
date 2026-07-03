// PublicCourseDetailPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { PublicCourseDetailPage as FeaturePage } from '../features/public/PublicPages';

@Entry
@Component
struct PublicCourseDetailPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
