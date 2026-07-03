// WidgetAdapterRegistry.ets — W3/W4-WIDGETS adapter policy registry.
//
// WIDGET_ADAPTER_REGISTRY
// Evidence ceiling: shape_validated_host_static until DevEco/ArkWeb runtime proof exists.
// Context7 official HarmonyOS docs consulted: Web({ src, controller }),
// webview.WebviewController.registerJavaScriptProxy, CanvasRenderingContext2D,
// Video component/AVPlayer, camera/file picker examples.

export enum WidgetRuntimeMode {
  NATIVE_FALLBACK = 'native_fallback',
  ARKWEB_ISLAND = 'arkweb_island',
  HYBRID = 'hybrid',
  RUNTIME_BLOCKED = 'runtime_blocked'
}

export enum WidgetEvidenceLevel {
  SHAPE_VALIDATED_HOST_STATIC = 'shape_validated_host_static',
  DEVECO_REQUIRED = 'deveco_required',
  REAL_BACKEND_REQUIRED = 'real_backend_required'
}

export interface WidgetAdapterSpec {
  widgetId: string;
  title: string;
  runtimeMode: WidgetRuntimeMode;
  roleRoutes: string[];
  nativeFallback: string;
  arkWebIsland: string;
  backendCoupling: string;
  evidenceLevel: WidgetEvidenceLevel;
  unresolved: boolean;
}

export interface ArkWebSecurityPolicy {
  marker: string;
  allowedOrigins: string[];
  messageShape: string;
  tokenRule: string;
  sessionRule: string;
  errorRule: string;
}

export const ARKWEB_SECURITY_POLICY: ArkWebSecurityPolicy = {
  marker: 'ARKWEB_SECURITY_POLICY',
  allowedOrigins: ['$rawfile widget islands only until DevEco origin evidence exists'],
  messageShape: 'typed JSON command/result envelopes only',
  tokenRule: 'never pass raw access_token or refresh_token into ArkWeb JavaScript',
  sessionRule: 'native ApiClient/AuthClient owns session; ArkWeb receives capability-scoped non-secret context',
  errorRule: 'all bridge errors normalize through native ErrorMapper.normalizeArkWebBridgeError'
};

export const SESSION_PRESERVATION_POLICY: string = 'SESSION_PRESERVATION_POLICY:native-session-owner-no-raw-token-in-webview';
export const WIDGET_UNRESOLVABLE_REGISTER: string = 'WIDGET_UNRESOLVABLE_REGISTER:none_shape_static_all_have_native_fallback_or_arkweb_contract';

export const WIDGET_ADAPTERS: WidgetAdapterSpec[] = [
  {
    widgetId: 'widget-code-editor-monaco',
    title: 'Code editor / diff viewer',
    runtimeMode: WidgetRuntimeMode.HYBRID,
    roleRoutes: ['taskDetail', 'teacherTaskEdit', 'teacherTaskGrade'],
    nativeFallback: 'Native multiline TextArea with monospace styling, line count, submit/review actions, and diff metadata summary.',
    arkWebIsland: 'Optional Monaco ArkWeb island behind security policy after DevEco verification.',
    backendCoupling: 'Uses existing task submit / grading APIs; no backend required for adapter shape proof.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-graph-g6',
    title: 'Knowledge graph canvas',
    runtimeMode: WidgetRuntimeMode.HYBRID,
    roleRoutes: ['knowledgeGraph', 'knowledgeGraphDetail', 'teacherKnowledgeGraphEdit', 'teacherKnowledgeGraphReview'],
    nativeFallback: 'Native node/edge summary list plus CanvasRenderingContext2D mini-map contract.',
    arkWebIsland: 'Optional G6 ArkWeb island; typed node selection/edit commands only.',
    backendCoupling: 'KG status/nodes APIs are backend-blocked; adapter can show cached/fixture summaries.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-chart-echarts',
    title: 'Charts / analytics',
    runtimeMode: WidgetRuntimeMode.NATIVE_FALLBACK,
    roleRoutes: ['courseProgress', 'teacherExamsAnalytics', 'teacherGrades'],
    nativeFallback: 'Native progress bars and simple Canvas chart summaries for mobile parity.',
    arkWebIsland: 'ECharts ArkWeb island only for advanced dashboards after runtime proof.',
    backendCoupling: 'Charts consume analytics payloads; shape proof uses deterministic sample series.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-video-plyr',
    title: 'Video playback',
    runtimeMode: WidgetRuntimeMode.NATIVE_FALLBACK,
    roleRoutes: ['taskDetail', 'teacherCourseMaterials', 'teacherResourcesUpload'],
    nativeFallback: 'ArkUI Video component / AVPlayer contract for mp4 playback; heatmap overlay deferred.',
    arkWebIsland: 'ArkWeb native media takeover only if Web-hosted video becomes mandatory.',
    backendCoupling: 'Video URLs/material upload APIs require backend for runtime proof.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-chat-streaming',
    title: 'SSE / token streaming chat',
    runtimeMode: WidgetRuntimeMode.NATIVE_FALLBACK,
    roleRoutes: ['qa', 'socraticSession'],
    nativeFallback: 'Native List message renderer with streaming state, retry, and partial token buffer.',
    arkWebIsland: 'None by default; native streaming client preferred.',
    backendCoupling: 'Tutor/QA streaming endpoints require backend; host test covers state contract.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-file-upload',
    title: 'File / video upload',
    runtimeMode: WidgetRuntimeMode.NATIVE_FALLBACK,
    roleRoutes: ['teacherResourcesUpload', 'teacherCourseMaterials'],
    nativeFallback: 'Native picker contract plus upload progress, cancel, and retry states.',
    arkWebIsland: 'Not required unless a web-only uploader is retained.',
    backendCoupling: 'Multipart upload runtime requires backend and DevEco picker permission evidence.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-websocket',
    title: 'WebSocket / realtime updates',
    runtimeMode: WidgetRuntimeMode.NATIVE_FALLBACK,
    roleRoutes: ['poll', 'teacherExamsMonitor', 'teacherPoll', 'notifications'],
    nativeFallback: 'Native polling/WebSocket state contract with reconnect/backoff and REST fallback.',
    arkWebIsland: 'Not required for mobile parity unless a browser-only websocket widget remains.',
    backendCoupling: 'Realtime runtime requires backend; shape proof covers state and route wiring.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-pwa-offline',
    title: 'Offline / PWA behavior',
    runtimeMode: WidgetRuntimeMode.NATIVE_FALLBACK,
    roleRoutes: ['settings', 'tasks', 'courses'],
    nativeFallback: 'Native stale-cache banner, retry queue contract, and offline-readable metadata list.',
    arkWebIsland: 'ServiceWorker is not assumed on HarmonyOS; no web-only dependency.',
    backendCoupling: 'Backend not required for offline shell shape, but sync proof needs real runtime.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  },
  {
    widgetId: 'widget-animation-framer',
    title: 'Framer-motion replacement',
    runtimeMode: WidgetRuntimeMode.NATIVE_FALLBACK,
    roleRoutes: ['dashboard', 'onboarding', 'teacherDashboard'],
    nativeFallback: 'ArkUI animateTo/transition contract with reduced-motion safe fallback.',
    arkWebIsland: 'None; use native animation primitives.',
    backendCoupling: 'No backend coupling.',
    evidenceLevel: WidgetEvidenceLevel.SHAPE_VALIDATED_HOST_STATIC,
    unresolved: false
  }
];

export function getWidgetAdapter(widgetId: string): WidgetAdapterSpec | undefined {
  return WIDGET_ADAPTERS.find((adapter: WidgetAdapterSpec) => adapter.widgetId === widgetId);
}

export function getWidgetAdaptersForRoute(routeId: string): WidgetAdapterSpec[] {
  return WIDGET_ADAPTERS.filter((adapter: WidgetAdapterSpec) => adapter.roleRoutes.indexOf(routeId) >= 0);
}

export function hasUnresolvedWidgetAdapters(): boolean {
  return WIDGET_ADAPTERS.some((adapter: WidgetAdapterSpec) => adapter.unresolved);
}

export function computeP0WidgetDebtRatio(p0Rows: number, unresolvedRows: number): number {
  if (p0Rows <= 0) {
    return 0;
  }
  return unresolvedRows / p0Rows;
}
