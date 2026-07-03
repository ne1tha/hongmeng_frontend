// ExamReflectionPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { ExamReflectionPage as FeaturePage } from '../features/student/ExamPage';

@Entry
@Component
struct ExamReflectionPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
