// EntryAbility.ets — HarmonyOS NEXT main ability
// Loads pages/Index as the entry point.

import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { RuntimeConfig } from '../common/RuntimeConfig';

const TAG = 'EntryAbility';
const DOMAIN = 0x0001;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    void launchParam;
    RuntimeConfig.applyWantParameters(want.parameters);
    hilog.info(DOMAIN, TAG, 'EntryAbility onCreate — Python Data Nexus PoC');
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    void launchParam;
    RuntimeConfig.applyWantParameters(want.parameters);
    hilog.info(DOMAIN, TAG, 'EntryAbility onNewWant — runtime parameters reapplied');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'onWindowStageCreate');
    try {
      windowStage.loadContent('pages/Index');
    } catch (error) {
      hilog.error(DOMAIN, TAG, `loadContent failed: ${error}`);
    }
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'onBackground');
  }
}
