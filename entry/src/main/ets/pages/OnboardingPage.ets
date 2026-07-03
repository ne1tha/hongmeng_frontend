// OnboardingPage.ets — W5 runtime route wrapper.
// Registers exported feature component as a routable HarmonyOS page.

import { OnboardingPage as FeaturePage } from '../features/onboarding/OnboardingPage';

@Entry
@Component
struct OnboardingPageEntry {
  build(): void {
    Column() {
      FeaturePage()
    }
    .width('100%')
    .height('100%')
  }
}
