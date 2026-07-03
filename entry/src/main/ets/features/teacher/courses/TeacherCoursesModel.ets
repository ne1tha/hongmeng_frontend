// TeacherCoursesModel.ets — W2 Teacher Lane: View models for teacher course pages.
//
// Covers 7 P1 course route rows:
//   route-teacher-courses, route-teacher-courses-id, route-teacher-courses-id-materials,
//   route-teacher-courses-id-sections, route-teacher-courses-id-sections-sectionId,
//   route-teacher-courses-id-sections-sectionId-attendance, route-teacher-courses-new
//
// Evidence ceiling: shape_validated_host_static.
// Real backend hydration requires W1-BACKEND-ORCH runtime readiness.

import { ApiClient, BasicRequest } from '../../../common/ApiClient';
import { AuthClient } from '../../../common/AuthClient';
import { DataState, AsyncPageState, TeacherCourseDTO, SectionDTO, SectionStudentDTO, MaterialDTO, defaultTeacherFilters, TeacherListFilters, copyAsyncPageState, copyTeacherListFilters, setTeacherListFilter, TeacherCourseCreateBody, TeacherCourseStatusBody, TeacherAttendanceMarkBody } from '../TeacherTypes';
import { TeacherLiveEndpoints, TeacherUnsupportedBoundaries } from '../TeacherLiveContract';

// ============================================================================
// TeacherCoursesModel — course list page state
// ============================================================================

export class TeacherCoursesModel {
  courses: AsyncPageState<TeacherCourseDTO[]>;
  filters: TeacherListFilters;
  private apiClient: ApiClient;
  private authClient: AuthClient;

  constructor(apiClient: ApiClient, authClient: AuthClient) {
    this.apiClient = apiClient;
    this.authClient = authClient;
    this.courses = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.filters = defaultTeacherFilters();
  }

  getState(): AsyncPageState<TeacherCourseDTO[]> {
    return copyAsyncPageState<TeacherCourseDTO[]>(this.courses);
  }

  getFilters(): TeacherListFilters {
    return copyTeacherListFilters(this.filters);
  }

  setFilter(key: string, value: string | number): void {
    setTeacherListFilter(this.filters, key, value);
  }

  /** Load courses. Delegates to ApiClient buildGetCoursesRequest. */
  async loadCourses(): Promise<void> {
    this.courses.state = DataState.LOADING;
    try {
      const req = this.apiClient.buildGetCoursesRequest();
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.courses.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        const data = resp.body.data === null ? [] : resp.body.data as TeacherCourseDTO[];
        this.courses.data = data;
        this.courses.state = data.length === 0 ? DataState.EMPTY : DataState.SUCCESS;
        this.courses.lastUpdatedAt = Date.now();
      } else {
        this.courses.state = DataState.ERROR;
        this.courses.errorMessage = 'Failed to load courses.';
      }
    } catch (_e) {
      this.courses.state = DataState.ERROR;
      this.courses.errorMessage = 'Network error loading courses.';
    }
  }

  /** Create a new course. */
  async createCourse(name: string, status: string = 'draft'): Promise<boolean> {
    // W2 live contract: POST /courses accepts only { name }.
    // If the teacher selected published, PATCH status after creation when an id is returned.
    const body: Record<string, Object> = { name: name };
    const req: BasicRequest = {
      url: this.apiClient.buildUrl(TeacherLiveEndpoints.COURSES),
      headers: this.apiClient.buildHeaders(),
    };
    try {
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, body);
      if (resp !== null && resp.status === 201) {
        if (status === 'published' && resp.body !== null && resp.body.data !== null) {
          const created = resp.body.data as Record<string, Object>;
          const createdId = `${created['course_id'] || created['id'] || ''}`;
          if (createdId.length > 0) {
            await this.updateCourseStatus(createdId, 'published');
          }
        }
        await this.loadCourses();
        return true;
      }
      return false;
    } catch {
      return false;
    }
  }

  /** Update course status. */
  async updateCourseStatus(courseId: string, status: string): Promise<boolean> {
    const body: TeacherCourseStatusBody = { status: status };
    const req: BasicRequest = {
      url: this.apiClient.buildUrl(TeacherLiveEndpoints.COURSE_DETAIL(courseId)),
      headers: this.apiClient.buildHeaders(),
    };
    try {
      const resp = await this.apiClient.sendHttpRequest('PATCH', req.url, req.headers, body);
      return resp !== null && resp.status === 200;
    } catch {
      return false;
    }
  }

  /** Delete a course. */
  async deleteCourse(courseId: string): Promise<boolean> {
    const req: BasicRequest = {
      url: this.apiClient.buildUrl(TeacherLiveEndpoints.COURSE_DETAIL(courseId)),
      headers: this.apiClient.buildHeaders(),
    };
    try {
      const resp = await this.apiClient.sendHttpRequest('DELETE', req.url, req.headers);
      return resp !== null && (resp.status === 200 || resp.status === 204);
    } catch {
      return false;
    }
  }
}

// ============================================================================
// TeacherCourseDetailModel — single course detail page state
// ============================================================================

export class TeacherCourseDetailModel {
  course: AsyncPageState<TeacherCourseDTO>;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.course = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
  }

  getState(): AsyncPageState<TeacherCourseDTO> {
    return copyAsyncPageState<TeacherCourseDTO>(this.course);
  }

  async loadCourse(courseId: string): Promise<void> {
    this.course.state = DataState.LOADING;
    try {
      const req = this.apiClient.buildGetCourseRequest(courseId);
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.course.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.course.data = resp.body.data as TeacherCourseDTO;
        this.course.state = DataState.SUCCESS;
        this.course.lastUpdatedAt = Date.now();
      } else if (resp.status === 404) {
        this.course.state = DataState.ERROR;
        this.course.errorMessage = 'Course not found.';
      } else {
        this.course.state = DataState.ERROR;
        this.course.errorMessage = 'Failed to load course.';
      }
    } catch (_e) {
      this.course.state = DataState.ERROR;
      this.course.errorMessage = 'Network error loading course.';
    }
  }
}

// ============================================================================
// TeacherCourseMaterialsModel — materials page state
// ============================================================================

export class TeacherCourseMaterialsModel {
  materials: AsyncPageState<MaterialDTO[]>;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.materials = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
  }

  getState(): AsyncPageState<MaterialDTO[]> {
    return copyAsyncPageState<MaterialDTO[]>(this.materials);
  }

  async loadMaterials(courseId: string): Promise<void> {
    this.materials.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.RESOURCES(courseId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.materials.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.materials.data = resp.body.data === null ? [] : resp.body.data as MaterialDTO[];
        this.materials.state = this.materials.data.length === 0 ? DataState.EMPTY : DataState.SUCCESS;
        this.materials.lastUpdatedAt = Date.now();
      } else {
        this.materials.state = DataState.ERROR;
        this.materials.errorMessage = 'Failed to load materials.';
      }
    } catch (_e) {
      this.materials.state = DataState.ERROR;
      this.materials.errorMessage = 'Network error loading materials.';
    }
  }
}

// ============================================================================
// TeacherCourseSectionsModel — sections page state
// ============================================================================

export class TeacherCourseSectionsModel {
  sections: AsyncPageState<SectionDTO[]>;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.sections = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
  }

  getState(): AsyncPageState<SectionDTO[]> {
    return copyAsyncPageState<SectionDTO[]>(this.sections);
  }

  async loadSections(courseId: string): Promise<void> {
    this.sections.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.COURSE_SECTIONS(courseId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.sections.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.sections.data = resp.body.data === null ? [] : resp.body.data as SectionDTO[];
        this.sections.state = this.sections.data.length === 0 ? DataState.EMPTY : DataState.SUCCESS;
        this.sections.lastUpdatedAt = Date.now();
      } else {
        this.sections.state = DataState.ERROR;
        this.sections.errorMessage = 'Failed to load sections.';
      }
    } catch (_e) {
      this.sections.state = DataState.ERROR;
      this.sections.errorMessage = 'Network error loading sections.';
    }
  }
}

// ============================================================================
// TeacherCourseSectionDetailModel — section detail with students
// ============================================================================

export class TeacherCourseSectionDetailModel {
  section: AsyncPageState<SectionDTO>;
  students: AsyncPageState<SectionStudentDTO[]>;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.section = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
    this.students = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
  }

  getSectionState(): AsyncPageState<SectionDTO> {
    return copyAsyncPageState<SectionDTO>(this.section);
  }

  getStudentsState(): AsyncPageState<SectionStudentDTO[]> {
    return copyAsyncPageState<SectionStudentDTO[]>(this.students);
  }

  async loadSection(courseId: string, sectionId: string): Promise<void> {
    this.section.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.SECTION_DETAIL(sectionId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.section.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.section.data = resp.body.data as SectionDTO;
        this.section.state = DataState.SUCCESS;
        this.section.lastUpdatedAt = Date.now();
      } else {
        this.section.state = DataState.ERROR;
        this.section.errorMessage = 'Section not found.';
      }
    } catch (_e) {
      this.section.state = DataState.ERROR;
      this.section.errorMessage = 'Network error loading section.';
    }

    // Also load students
    await this.loadStudents(courseId, sectionId);
  }

  private async loadStudents(courseId: string, sectionId: string): Promise<void> {
    this.students.state = DataState.LOADING;
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.SECTION_ENROLLMENTS(sectionId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('GET', req.url, req.headers);
      if (resp === null) {
        this.students.state = DataState.OFFLINE;
        return;
      }
      if (resp.status === 200 && resp.body) {
        this.students.data = resp.body.data === null ? [] : resp.body.data as SectionStudentDTO[];
        this.students.state = DataState.SUCCESS;
        this.students.lastUpdatedAt = Date.now();
      }
    } catch (_e) {
      this.students.state = DataState.ERROR;
      this.students.errorMessage = 'Network error loading students.';
    }
  }
}

// ============================================================================
// TeacherCourseAttendanceModel — attendance page state
// ============================================================================

export class TeacherCourseAttendanceModel {
  attendance: AsyncPageState<Record<string, string>>;
  private apiClient: ApiClient;

  constructor(apiClient: ApiClient) {
    this.apiClient = apiClient;
    this.attendance = {
      data: null,
      state: DataState.IDLE,
      errorMessage: null,
      retryCount: 0,
      lastUpdatedAt: null,
    };
  }

  getState(): AsyncPageState<Record<string, string>> {
    return copyAsyncPageState<Record<string, string>>(this.attendance);
  }

  async loadAttendance(courseId: string, sectionId: string): Promise<void> {
    void courseId;
    void sectionId;
    // W2 backend exposes attendance session create/checkin/close but no safe GET
    // list endpoint in the live OpenAPI. Keep this explicit instead of faking rows.
    this.attendance.data = null;
    this.attendance.state = DataState.ERROR;
    this.attendance.errorMessage = TeacherUnsupportedBoundaries.ATTENDANCE_RECORD_LIST;
    this.attendance.retryCount += 1;
  }

  async markAttendance(courseId: string, sectionId: string, studentIds: string[], status: string): Promise<boolean> {
    void courseId;
    const body: TeacherAttendanceMarkBody = { student_ids: studentIds, status: status };
    try {
      const req: BasicRequest = {
        url: this.apiClient.buildUrl(TeacherLiveEndpoints.SECTION_ATTENDANCE_SESSIONS(sectionId)),
        headers: this.apiClient.buildHeaders(),
      };
      const resp = await this.apiClient.sendHttpRequest('POST', req.url, req.headers, body);
      return resp !== null && (resp.status === 200 || resp.status === 201);
    } catch {
      return false;
    }
  }
}
