// AdminAcademicYearsPage.ets — W2 contract-backed academic year management.
// Live endpoint: /api/v1/academic-years (no /admin prefix).

import { ApiClient } from '../common/ApiClient';
import { RuntimeConfig } from '../common/RuntimeConfig';
import { AdminApiService, AcademicYear, AdminDataState } from '../features/admin/AdminApiService';

@Entry
@Component
struct AdminAcademicYearsPage {
  private apiClient: ApiClient = new ApiClient();
  private adminApi: AdminApiService = new AdminApiService(this.apiClient);

  @State loadState: AdminDataState = AdminDataState.LOADING;
  @State years: AcademicYear[] = [];
  @State yearName: string = '';
  @State startDate: string = '';
  @State endDate: string = '';
  @State currentFlag: boolean = false;
  @State message: string = 'Loading academic years…';

  aboutToAppear(): void {
    this.loadYears();
  }

  private async loadYears(): Promise<void> {
    if (RuntimeConfig.shouldUseMockData()) {
      this.loadState = AdminDataState.MOCK_ONLY;
      this.message = 'Academic year management requires a live backend session; offline CRUD is disabled.';
      return;
    }
    this.loadState = AdminDataState.LOADING;
    this.message = 'Loading /api/v1/academic-years…';
    const result = await this.adminApi.fetchAcademicYears();
    if (result.ok && result.data !== null) {
      this.years = result.data.items;
      this.loadState = this.years.length === 0 ? AdminDataState.EMPTY : AdminDataState.SUCCESS;
      this.message = result.message;
      return;
    }
    this.years = [];
    this.loadState = result.state;
    this.message = result.message;
  }

  private validYearName(name: string): boolean {
    return /^\d{4}-\d{4}$/.test(name);
  }

  private async createYear(): Promise<void> {
    const name = this.yearName.trim();
    if (!this.validYearName(name)) {
      this.message = 'Year name must be YYYY-YYYY, for example 2026-2027.';
      return;
    }
    if (this.startDate.trim().length === 0 || this.endDate.trim().length === 0 || this.endDate <= this.startDate) {
      this.message = 'Start/end dates are required and end date must be later.';
      return;
    }
    if (RuntimeConfig.shouldUseMockData()) {
      this.loadState = AdminDataState.MOCK_ONLY;
      this.message = 'Create requires a live backend session; offline create is disabled.';
      return;
    }
    const result = await this.adminApi.createAcademicYear({ name: name, start_date: this.startDate.trim(), end_date: this.endDate.trim(), is_current: this.currentFlag });
    this.message = result.message;
    if (result.ok) {
      this.yearName = '';
      this.startDate = '';
      this.endDate = '';
      this.currentFlag = false;
      await this.loadYears();
    } else {
      this.loadState = result.state;
    }
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Academic Years').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 8 })
        Text(this.message).fontSize(13).fontColor(this.loadState === AdminDataState.ERROR ? '#C62828' : '#666666').margin({ bottom: 12 })

        this.CreateYearForm()

        if (this.loadState === AdminDataState.LOADING) {
          LoadingProgress().width(40).height(40).margin({ bottom: 12 })
        } else if (this.loadState === AdminDataState.MOCK_ONLY) {
          Text('Offline boundary: no device-only year records are created.').fontSize(14).fontColor('#B26A00').padding(12).backgroundColor('#FFF8E1').borderRadius(10)
        } else if (this.loadState === AdminDataState.EMPTY) {
          Text('No academic years configured on the backend yet.').fontSize(14).fontColor('#666666').padding(16).backgroundColor('#F8FAFC').borderRadius(10)
        } else if (this.loadState === AdminDataState.ERROR || this.loadState === AdminDataState.OFFLINE || this.loadState === AdminDataState.PERMISSION) {
          Button('Retry live load').onClick(() => { this.loadYears(); })
        } else {
          ForEach(this.years, (year: AcademicYear) => {
            Column() {
              Row() {
                Text(year.name).fontSize(17).fontWeight(FontWeight.Medium).layoutWeight(1)
                Text(year.is_current ? 'Current' : 'Archived').fontSize(12).fontColor(year.is_current ? '#2E7D32' : '#666666')
              }.width('100%')
              Text(`${year.start_date} → ${year.end_date}`).fontSize(13).fontColor('#666666').margin({ top: 4 })
              Text(`id: ${year.academic_year_id}`).fontSize(11).fontColor('#999999').margin({ top: 2 })
            }
            .width('100%')
            .padding(12)
            .margin({ bottom: 8 })
            .backgroundColor('#F6F8FB')
            .borderRadius(10)
          })
        }
      }
      .padding(16)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  CreateYearForm(): void {
    Column() {
      Text('Create academic year').fontSize(17).fontWeight(FontWeight.Medium).margin({ bottom: 8 })
      TextInput({ text: this.yearName, placeholder: '2026-2027' })
        .onChange((v: string) => { this.yearName = v; })
        .width('100%')
        .margin({ bottom: 8 })
      TextInput({ text: this.startDate, placeholder: 'Start date YYYY-MM-DD' })
        .onChange((v: string) => { this.startDate = v; })
        .width('100%')
        .margin({ bottom: 8 })
      TextInput({ text: this.endDate, placeholder: 'End date YYYY-MM-DD' })
        .onChange((v: string) => { this.endDate = v; })
        .width('100%')
        .margin({ bottom: 8 })
      Row() {
        Toggle({ type: ToggleType.Checkbox, isOn: this.currentFlag })
          .onChange((checked: boolean) => { this.currentFlag = checked; })
        Text('Set as current').fontSize(13).fontColor('#666666').margin({ left: 8 })
        Blank()
        Button('Create via backend').onClick(() => { this.createYear(); })
      }.width('100%')
    }
    .width('100%')
    .padding(12)
    .margin({ bottom: 16 })
    .backgroundColor('#F8FAFC')
    .borderRadius(12)
  }
}
