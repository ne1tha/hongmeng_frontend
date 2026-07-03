// AdminSemestersPage.ets — W2 contract-backed semester hierarchy.
// Live endpoints: /api/v1/academic-years and /api/v1/semesters.

import { ApiClient } from '../common/ApiClient';
import { RuntimeConfig } from '../common/RuntimeConfig';
import { AdminApiService, AcademicYear, Semester, AdminDataState } from '../features/admin/AdminApiService';

@Entry
@Component
struct AdminSemestersPage {
  private apiClient: ApiClient = new ApiClient();
  private adminApi: AdminApiService = new AdminApiService(this.apiClient);

  @State loadState: AdminDataState = AdminDataState.LOADING;
  @State years: AcademicYear[] = [];
  @State semesters: Semester[] = [];
  @State selectedYearId: string = '';
  @State semesterName: string = '';
  @State termOrder: string = '1';
  @State startDate: string = '';
  @State endDate: string = '';
  @State enrollmentStart: string = '';
  @State enrollmentEnd: string = '';
  @State message: string = 'Loading semesters…';

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    if (RuntimeConfig.shouldUseMockData()) {
      this.loadState = AdminDataState.MOCK_ONLY;
      this.message = 'Semester management requires a live backend session; offline semester rows are disabled.';
      return;
    }
    this.loadState = AdminDataState.LOADING;
    this.message = 'Loading /api/v1/academic-years and /api/v1/semesters…';
    const yearsResult = await this.adminApi.fetchAcademicYears();
    const semestersResult = await this.adminApi.fetchSemesters();
    if (yearsResult.ok && yearsResult.data !== null) {
      this.years = yearsResult.data.items;
      if (this.selectedYearId.length === 0 && this.years.length > 0) {
        this.selectedYearId = this.years[0].academic_year_id;
      }
    }
    if (semestersResult.ok && semestersResult.data !== null) {
      this.semesters = semestersResult.data.items;
    }
    if (yearsResult.ok || semestersResult.ok) {
      this.loadState = this.years.length === 0 && this.semesters.length === 0 ? AdminDataState.EMPTY : AdminDataState.SUCCESS;
      this.message = this.years.length === 0 ? 'No academic years exist yet; create one before adding semesters.' : 'Semester hierarchy loaded from backend.';
      return;
    }
    this.loadState = yearsResult.state;
    this.message = yearsResult.message;
  }

  private semestersForYear(yearId: string): Semester[] {
    return this.semesters.filter((sem: Semester) => sem.academic_year_id === yearId);
  }

  private async createSemester(): Promise<void> {
    if (this.selectedYearId.length === 0) {
      this.message = 'Select or create an academic year before creating a semester.';
      return;
    }
    if (this.semesterName.trim().length === 0 || this.startDate.length === 0 || this.endDate.length === 0) {
      this.message = 'Semester name and dates are required.';
      return;
    }
    if (RuntimeConfig.shouldUseMockData()) {
      this.loadState = AdminDataState.MOCK_ONLY;
      this.message = 'Create requires a live backend session; offline create is disabled.';
      return;
    }
    const result = await this.adminApi.createSemester({
      academic_year_id: this.selectedYearId,
      name: this.semesterName.trim(),
      term_order: Number(this.termOrder),
      start_date: this.startDate.trim(),
      end_date: this.endDate.trim(),
      enrollment_start: this.enrollmentStart.trim(),
      enrollment_end: this.enrollmentEnd.trim(),
      is_current: false,
    });
    this.message = result.message;
    if (result.ok) {
      this.semesterName = '';
      await this.loadData();
    } else {
      this.loadState = result.state;
    }
  }

  build(): void {
    Scroll() {
      Column() {
        Text('Semesters').fontSize(24).fontWeight(FontWeight.Bold).margin({ bottom: 8 })
        Text(this.message).fontSize(13).fontColor(this.loadState === AdminDataState.ERROR ? '#C62828' : '#666666').margin({ bottom: 12 })
        this.CreateSemesterForm()

        if (this.loadState === AdminDataState.LOADING) {
          LoadingProgress().width(40).height(40).margin({ bottom: 12 })
        } else if (this.loadState === AdminDataState.MOCK_ONLY) {
          Text('Offline boundary: semester rows are not fabricated.').fontSize(14).fontColor('#B26A00').padding(12).backgroundColor('#FFF8E1').borderRadius(10)
        } else if (this.loadState === AdminDataState.ERROR || this.loadState === AdminDataState.OFFLINE || this.loadState === AdminDataState.PERMISSION) {
          Button('Retry live load').onClick(() => { this.loadData(); })
        } else if (this.years.length === 0) {
          Text('No academic years were returned. Create an academic year first.').fontSize(14).fontColor('#666666').padding(16).backgroundColor('#F8FAFC').borderRadius(10)
        } else {
          ForEach(this.years, (year: AcademicYear) => {
            Column() {
              Text(`${year.name} · ${this.semestersForYear(year.academic_year_id).length} semesters`)
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
              if (this.semestersForYear(year.academic_year_id).length === 0) {
                Text('No semesters under this academic year.').fontSize(13).fontColor('#666666').margin({ top: 6 })
              } else {
                ForEach(this.semestersForYear(year.academic_year_id), (sem: Semester) => {
                  Text(`${sem.name} · term ${sem.term_order} · ${sem.start_date} → ${sem.end_date}${sem.is_current ? ' · current' : ''}`)
                    .fontSize(13)
                    .fontColor('#444444')
                    .margin({ top: 6 })
                })
              }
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
  CreateSemesterForm(): void {
    Column() {
      Text('Create semester').fontSize(17).fontWeight(FontWeight.Medium).margin({ bottom: 8 })
      TextInput({ text: this.selectedYearId, placeholder: 'Academic year id' })
        .onChange((v: string) => { this.selectedYearId = v; })
        .width('100%')
        .margin({ bottom: 8 })
      TextInput({ text: this.semesterName, placeholder: 'Fall / Spring' })
        .onChange((v: string) => { this.semesterName = v; })
        .width('100%')
        .margin({ bottom: 8 })
      Row() {
        TextInput({ text: this.termOrder, placeholder: 'Term order' })
          .onChange((v: string) => { this.termOrder = v; })
          .layoutWeight(1)
          .margin({ right: 4 })
        TextInput({ text: this.startDate, placeholder: 'Start date' })
          .onChange((v: string) => { this.startDate = v; })
          .layoutWeight(1)
          .margin({ left: 4 })
      }.width('100%').margin({ bottom: 8 })
      Row() {
        TextInput({ text: this.endDate, placeholder: 'End date' })
          .onChange((v: string) => { this.endDate = v; })
          .layoutWeight(1)
          .margin({ right: 4 })
        Button('Create via backend')
          .layoutWeight(1)
          .margin({ left: 4 })
          .onClick(() => { this.createSemester(); })
      }.width('100%')
    }
    .width('100%')
    .padding(12)
    .margin({ bottom: 16 })
    .backgroundColor('#F8FAFC')
    .borderRadius(12)
  }
}
