// DeferredPageStubs.ets — W2/W5 Teacher Lane: non-entry evidence notes for P2 route rows.
//
// W5 split each routable P2 page into one file under features/teacher/* so
// HarmonyOS main_pages can point at a single @Entry per page. This file is kept
// as a host/static evidence anchor for widget fallback coverage.

import { NativeGraphFallback, NativeChartFallback, RealtimePollFallback } from '../widgets/WidgetFallbackViews';

export const TEACHER_DEFERRED_WIDGET_EVIDENCE = {
  graph: 'NativeGraphFallback',
  chart: 'NativeChartFallback',
  realtime: 'RealtimePollFallback',
  claimCeiling: 'shape_validated_host_static_runtime_pending',
};

@Component
export struct TeacherDeferredEvidencePanel {
  build(): void {
    Column() {
      Text('Teacher deferred route evidence — split @Entry pages exist under features/teacher/*').fontSize(14).padding(16);
      NativeGraphFallback();
      NativeChartFallback();
      RealtimePollFallback();
    }.width('100%').height('100%');
  }
}
