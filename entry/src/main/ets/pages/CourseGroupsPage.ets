// CourseGroupsPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { CourseGroupsPage as FeaturePage } from '../features/student/StudentSubPages';

@Entry
@Component
struct CourseGroupsPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
