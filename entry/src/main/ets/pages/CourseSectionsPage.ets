// CourseSectionsPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { CourseSectionsPage as FeaturePage } from '../features/student/StudentSubPages';

@Entry
@Component
struct CourseSectionsPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
