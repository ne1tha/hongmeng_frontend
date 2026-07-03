// TasksPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { TasksPage as FeaturePage } from '../features/student/TasksPage';

@Entry
@Component
struct TasksPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
