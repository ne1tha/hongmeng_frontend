// Index.ets — Python Data Nexus / HarmonyOS NEXT PoC
// Main page with minimal UI intent: backend base URL, login placeholder,
// health check, auth preview, streaming capability summary.

import { ApiClient, UiErrorState, ErrorDisplayTier } from '../common/ApiClient';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'IndexPage';
const DOMAIN = 0x0001;

// ---- State model ----

interface PoCState {
  backendUrl: string;
  accessToken: string;
  statusText: string;
  isLoading: boolean;
  streamingCapabilities: string[];
}

@Entry
@Component
struct Index {
  @State backendUrl: string = 'https://api.example.com';
  @State tokenPlaceholder: string = '';
  @State statusText: string = 'Ready. Set backend URL and explore the API surface.';
  @State isLoading: boolean = false;
  @State streamingCapList: string = '';

  private apiClient: ApiClient = new ApiClient();

  aboutToAppear(): void {
    this.apiClient = new ApiClient(this.backendUrl);
    this.updateStreamingSummary();
  }

  // ---- Streaming capability summary ----
  updateStreamingSummary(): void {
    const caps: string[] = [
      'SSE — AI Tutor streaming (text/event-stream)',
      'NDJSON — LightRAG QA streaming (application/x-ndjson)',
      'WSS — Gateway-enabled via Kong; code usage unconfirmed',
      'Push Kit — Not yet in backend; must be added',
      'Status Polling — KG upload progress (REST polling)',
    ];
    this.streamingCapList = caps.join('\n');
  }

  // ---- Action: health / status check ----
  async onHealthCheck(): Promise<void> {
    this.isLoading = true;
    this.statusText = 'Checking backend status...';

    try {
      this.apiClient.setBaseUrl(this.backendUrl);
      const req = this.apiClient.buildHealthCheckRequest();
      hilog.info(DOMAIN, TAG, `Health check → ${req.url}`);

      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.statusText = 'TOOLCHAIN_MISSING: HTTP runtime not available (no rcp / @ohos.net.http).\n\n'
          + `Would request: GET ${req.url}\n`
          + 'This validates correctly in host tests. Real-device verification pending.';
      } else if (resp.status === 200) {
        this.statusText = `✅ Health OK (HTTP ${resp.status})\n${JSON.stringify(resp.body, null, 2)}`;
      } else {
        const uiState: UiErrorState = this.apiClient.normalizeError(resp.status, resp.body);
        this.statusText = `❌ Health check failed: ${uiState.userMessage}`;
      }
    } catch (e) {
      this.statusText = `Error: ${JSON.stringify(e)}`;
    }

    this.isLoading = false;
  }

  // ---- Action: auth preview (no real credentials) ----
  onAuthPreview(): void {
    this.apiClient.setBaseUrl(this.backendUrl);
    const req = this.apiClient.buildLoginRequest('demo@example.com', 'REDACTED');
    this.statusText = 'Auth Preview (no real credentials sent):\n\n'
      + `POST ${req.url}\n`
      + `Headers: ${JSON.stringify(req.headers, null, 2)}\n`
      + `Body shape: { email, password }\n\n`
      + 'Login returns: { access_token, refresh_token, student }\n'
      + 'Token: JWT RS256, verified by Kong gateway\n'
      + 'Refresh: single-use, revokes old token';
  }

  // ---- Action: streaming capability summary ----
  onStreamingSummary(): void {
    this.statusText = 'Streaming / Realtime Capability Summary:\n\n'
      + 'SSE (text/event-stream):\n'
      + '  - AI Tutor tutor/turn — active\n'
      + '  - Socratic respond — active\n'
      + '  - HarmonyOS: native HTTP streaming or ArkWeb EventSource\n\n'
      + 'NDJSON (application/x-ndjson):\n'
      + '  - LightRAG qa/query?stream=true — active\n'
      + '  - HarmonyOS: custom parser over HTTP streaming\n\n'
      + 'WSS (WebSocket Secure):\n'
      + '  - Gateway-enabled (discussion, tutor), code unconfirmed\n'
      + '  - HarmonyOS: @ohos.net.webSocket\n\n'
      + 'Push Kit:\n'
      + '  - Not in backend; server-side integration required\n'
      + '  - HarmonyOS: @ohos.push\n\n'
      + 'Status Polling:\n'
      + '  - LightRAG kg/status/{track_id}\n'
      + '  - Standard REST polling';
  }

  // ---- Action: endpoint surface preview ----
  onEndpointSurface(): void {
    this.apiClient.setBaseUrl(this.backendUrl);
    const sample = this.apiClient.buildGetCoursesRequest();
    this.statusText = 'Endpoint Surface (135 endpoints across 7 services):\n\n'
      + `Example: GET ${sample.url}\n`
      + `Headers: ${JSON.stringify(sample.headers, null, 2)}\n\n`
      + 'Services: lms-core(37), community(40), discussion(22),\n'
      + '  lightrag(9), ai-tutor(17), ralph-lrs(8), pykt(2)\n\n'
      + 'Protocols: REST JSON, Multipart Upload, SSE, NDJSON, WSS(?), xAPI\n'
      + 'Auth: JWT RS256 via Kong gateway\n'
      + 'Rate limits: 60/min (general), 10/min (ai-tutor)';
  }

  // ---- Action: error mapping preview ----
  onErrorPreview(): void {
    const sampleErrors = [
      { code: 'AUTH_EXPIRED', status: 401 },
      { code: 'RATE_LIMIT_EXCEEDED', status: 429 },
      { code: 'VALIDATION_ERROR', status: 422 },
      { code: 'INTERNAL_ERROR', status: 500 },
    ];
    let text = 'Error → UX Mapping Preview:\n\n';
    for (const e of sampleErrors) {
      const ui = this.apiClient.normalizeError(e.status, { error_code: e.code, message: 'Sample' });
      text += `${e.code} (${e.status}): [${ui.tier}] ${ui.userMessage}\n`;
    }
    this.statusText = text;
  }

  build(): void {
    Column() {
      // Title
      Text('Python Data Nexus')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1a73e8')
        .margin({ top: 24, bottom: 4 })

      Text('HarmonyOS NEXT PoC')
        .fontSize(14)
        .fontColor('#5f6368')
        .margin({ bottom: 20 })

      // Backend URL input
      Row() {
        Text('Backend:')
          .fontSize(13)
          .width(72)
        TextInput({ text: this.backendUrl, placeholder: 'https://api.example.com' })
          .fontSize(13)
          .layoutWeight(1)
          .onChange((value: string) => {
            this.backendUrl = value;
            this.apiClient.setBaseUrl(value);
          })
      }
      .width('100%')
      .padding(8)
      .backgroundColor('#f1f3f4')
      .borderRadius(6)
      .margin({ bottom: 12 })

      // Token placeholder
      Row() {
        Text('Token:')
          .fontSize(13)
          .width(72)
        TextInput({ text: this.tokenPlaceholder, placeholder: '(not set — auth preview only)' })
          .fontSize(13)
          .layoutWeight(1)
          .onChange((value: string) => {
            this.tokenPlaceholder = value;
            this.apiClient.setAccessToken(value || null);
          })
      }
      .width('100%')
      .padding(8)
      .backgroundColor('#f1f3f4')
      .borderRadius(6)
      .margin({ bottom: 16 })

      // Action buttons
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        Button('Health Check')
          .fontSize(12)
          .margin(4)
          .onClick(() => { this.onHealthCheck(); })

        Button('Auth Preview')
          .fontSize(12)
          .margin(4)
          .onClick(() => { this.onAuthPreview(); })

        Button('Streaming')
          .fontSize(12)
          .margin(4)
          .onClick(() => { this.onStreamingSummary(); })

        Button('Endpoints')
          .fontSize(12)
          .margin(4)
          .onClick(() => { this.onEndpointSurface(); })

        Button('Error UX')
          .fontSize(12)
          .margin(4)
          .onClick(() => { this.onErrorPreview(); })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // Status / result area
      Scroll() {
        Text(this.statusText)
          .fontSize(11)
          .fontFamily('monospace')
          .padding(12)
          .width('100%')
      }
      .backgroundColor('#fafafa')
      .border({ width: 1, color: '#dadce0', radius: 6 })
      .layoutWeight(1)
      .margin({ bottom: 12 })

      // Status bar
      Row() {
        if (this.isLoading) {
          LoadingProgress()
            .width(16)
            .height(16)
            .margin({ right: 8 })
          Text('Working...')
            .fontSize(12)
            .fontColor('#5f6368')
        } else {
          Text('PoC — no real device execution')
            .fontSize(11)
            .fontColor('#9aa0a6')
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ top: 4, bottom: 8 })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
  }
}
