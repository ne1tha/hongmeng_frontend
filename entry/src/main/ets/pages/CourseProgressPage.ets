// CourseProgressPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { CourseProgressPage as FeaturePage } from '../features/student/StudentSubPages';

@Entry
@Component
struct CourseProgressPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
