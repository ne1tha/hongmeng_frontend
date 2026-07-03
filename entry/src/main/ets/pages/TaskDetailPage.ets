// TaskDetailPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { TaskDetailPage as FeaturePage } from '../features/student/TaskDetailPage';

@Entry
@Component
struct TaskDetailPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
