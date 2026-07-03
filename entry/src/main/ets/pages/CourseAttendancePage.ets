// CourseAttendancePage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { CourseAttendancePage as FeaturePage } from '../features/student/StudentSubPages';

@Entry
@Component
struct CourseAttendancePageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
