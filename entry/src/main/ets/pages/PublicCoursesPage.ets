// PublicCoursesPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { PublicCoursesPage as FeaturePage } from '../features/student/CoursesPage';

@Entry
@Component
struct PublicCoursesPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
