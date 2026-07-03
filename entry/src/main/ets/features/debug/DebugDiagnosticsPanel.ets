// DebugDiagnosticsPanel.ets — hidden developer diagnostics.
// Not part of the product landing page. It is unlocked only by a deliberate
// developer gesture from the app shell and exists for emulator/runtime evidence.

import { ApiClient, UiErrorState } from '../../common/ApiClient';
import { RuntimeConfig } from '../../common/RuntimeConfig';

@Component
export struct DebugDiagnosticsPanel {
  @State backendUrl: string = RuntimeConfig.getDefaultBackendBaseUrl();
  @State statusText: string = 'Diagnostics ready.';
  @State isLoading: boolean = false;

  private apiClient: ApiClient = new ApiClient(RuntimeConfig.getDefaultBackendBaseUrl());

  async runHealthCheck(): Promise<void> {
    this.isLoading = true;
    this.statusText = 'Checking service connectivity...';
    try {
      this.apiClient.setBaseUrl(this.backendUrl);
      const req = this.apiClient.buildHealthCheckRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp !== null && resp.status === 200) {
        this.statusText = 'Service reachable.';
      } else if (resp !== null) {
        const uiState: UiErrorState = this.apiClient.normalizeError(resp.status, resp.body);
        this.statusText = `Service check failed: ${uiState.userMessage}`;
      } else {
        this.statusText = 'No HTTP response returned by runtime adapter.';
      }
    } catch (error) {
      this.statusText = `Diagnostics failed: ${JSON.stringify(error)}`;
    }
    this.isLoading = false;
  }

  build(): void {
    Column() {
      Text('Developer Diagnostics')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 8 })
      Text('Hidden runtime-only panel. Do not use as the product landing page.')
        .fontSize(12)
        .fontColor('#6B7280')
        .margin({ bottom: 12 })
      TextInput({ text: this.backendUrl, placeholder: 'Runtime backend base URL' })
        .onChange((value: string) => {
          this.backendUrl = value;
          this.apiClient.setBaseUrl(value);
        })
        .height(42)
        .margin({ bottom: 8 })
      Button(this.isLoading ? 'Checking...' : 'Run Service Diagnostics')
        .enabled(!this.isLoading)
        .width('100%')
        .onClick(() => { this.runHealthCheck(); })
      Text(this.statusText)
        .fontSize(12)
        .fontColor('#374151')
        .margin({ top: 10 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#F9FAFB')
    .borderRadius(14)
    .margin({ top: 16 })
  }
}
