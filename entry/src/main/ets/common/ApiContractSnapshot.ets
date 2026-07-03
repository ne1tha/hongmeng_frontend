// ApiContractSnapshot.ets — W1 Foundation: API drift snapshot support.
//
// Captures DTO/schema versions, expected paths, and drift checklist
// for comparison against real backend runtime when W1-BACKEND-ORCH
// supplies a runtime URL.
//
// W0-ARCH v2 §3: API drift controls — if runtime schemas diverge,
// role lanes stop at STOP-API-DRIFT until DTO/contract reconciled.
//
// Phase A (shape_validated_host_static): Type-level design, host-test validation.
// Real backend comparison requires W1-BACKEND-ORCH runtime evidence.

// ============================================================================
// API contract snapshot — pinned from current backend/web contract
// ============================================================================

export interface ApiContractVersion {
  /** Semantic version of the API contract this snapshot captures. */
  contractVersion: string;
  /** Backend commit or tag that this snapshot was taken from. */
  sourceRef: string;
  /** When this snapshot was created. */
  capturedAt: string;
}

export interface ApiEndpointSnapshot {
  path: string;
  methods: string[];
  expectedRequestShape: Record<string, string>;  // field name → type
  expectedResponseShape: Record<string, string>; // field name → type
  authRequired: boolean;
  rateLimitCategory: 'general' | 'ai_tutor' | 'upload' | 'admin';
  notes: string;
}

export interface ApiContractSnapshot {
  version: ApiContractVersion;
  services: ApiServiceLayer[];
  totalEndpoints: number;
}

export interface ApiServiceLayer {
  name: string;
  basePath: string;
  endpoints: ApiEndpointSnapshot[];
}

// ============================================================================
// Drift checklist — run against real backend when W1-BACKEND-ORCH supplies URL
// ============================================================================

export enum DriftCheckStatus {
  MATCH = 'MATCH',
  FIELD_ADDED = 'FIELD_ADDED',         // backend has new field not in snapshot
  FIELD_REMOVED = 'FIELD_REMOVED',     // snapshot expects field backend doesn't send
  TYPE_CHANGED = 'TYPE_CHANGED',       // field type differs
  PATH_CHANGED = 'PATH_CHANGED',       // endpoint path differs
  METHOD_CHANGED = 'METHOD_CHANGED',   // HTTP method differs
  STATUS_CHANGED = 'STATUS_CHANGED',   // expected status code differs
  NOT_CHECKED = 'NOT_CHECKED',         // not yet compared (backend runtime not available)
}

export interface DriftCheckEntry {
  endpointPath: string;
  method: string;
  status: DriftCheckStatus;
  snapshotField: string | null;
  runtimeValue: string | null;
  snapshotValue: string | null;
  checkedAt: string | null;
  blocking: boolean;
}

export interface DriftCheckReport {
  contractVersion: ApiContractVersion;
  checkedAt: string | null;
  backendUrl: string | null;
  totalEndpoints: number;
  entries: DriftCheckEntry[];
  summary: {
    match: number;
    fieldAdded: number;
    fieldRemoved: number;
    typeChanged: number;
    pathChanged: number;
    methodChanged: number;
    statusChanged: number;
    notChecked: number;
    blocking: number;
  };
  overallStatus: 'OK' | 'DRIFT_DETECTED' | 'NOT_CHECKED';
}

// ============================================================================
// Known API endpoint catalog for snapshot/audit
// ============================================================================

export function buildApiContractSnapshot(contractVersion: string, sourceRef: string, capturedAt: string): ApiContractSnapshot {
  return {
    version: { contractVersion, sourceRef, capturedAt },
    services: [
      {
        name: 'lms-core',
        basePath: '/api/v1',
        endpoints: [
          { path: '/auth/register', methods: ['POST'], expectedRequestShape: { email: 'string', password: 'string', name: 'string?', role: 'string?' }, expectedResponseShape: { access_token: 'string', refresh_token: 'string', student: 'StudentDTO' }, authRequired: false, rateLimitCategory: 'general', notes: 'Registration endpoint' },
          { path: '/auth/login', methods: ['POST'], expectedRequestShape: { email: 'string', password: 'string' }, expectedResponseShape: { access_token: 'string', refresh_token: 'string', student: 'StudentDTO' }, authRequired: false, rateLimitCategory: 'general', notes: 'Login with optional 2FA challenge' },
          { path: '/auth/refresh', methods: ['POST'], expectedRequestShape: { refresh_token: 'string' }, expectedResponseShape: { access_token: 'string', refresh_token: 'string' }, authRequired: false, rateLimitCategory: 'general', notes: 'Single-use refresh token rotation' },
          { path: '/auth/me', methods: ['GET'], expectedRequestShape: {}, expectedResponseShape: { id: 'string', email: 'string', role: 'string', trust_level: 'number', reputation_score: 'number', profile_json: 'object' }, authRequired: true, rateLimitCategory: 'general', notes: 'Current user profile hydration' },
          { path: '/courses', methods: ['GET'], expectedRequestShape: {}, expectedResponseShape: { data: 'CourseDTO[]', pagination: 'PageInfo' }, authRequired: true, rateLimitCategory: 'general', notes: 'List courses' },
          { path: '/courses/{courseId}', methods: ['GET'], expectedRequestShape: { courseId: 'string' }, expectedResponseShape: { data: 'CourseDTO' }, authRequired: true, rateLimitCategory: 'general', notes: 'Course detail' },
          { path: '/tasks', methods: ['GET'], expectedRequestShape: {}, expectedResponseShape: { data: 'TaskDTO[]', pagination: 'PageInfo' }, authRequired: true, rateLimitCategory: 'general', notes: 'List tasks' },
          { path: '/tasks/{taskId}/submit', methods: ['POST'], expectedRequestShape: { content: 'object' }, expectedResponseShape: { data: 'SubmissionDTO' }, authRequired: true, rateLimitCategory: 'general', notes: 'Submit task' },
          { path: '/analytics/student/{studentId}', methods: ['GET'], expectedRequestShape: { studentId: 'string' }, expectedResponseShape: { data: 'object' }, authRequired: true, rateLimitCategory: 'general', notes: 'Student analytics' },
          { path: '/spaced-repetition/{studentId}/due', methods: ['GET'], expectedRequestShape: { studentId: 'string' }, expectedResponseShape: { data: 'object' }, authRequired: true, rateLimitCategory: 'general', notes: 'SRS due items' },
        ],
      },
      {
        name: 'community',
        basePath: '/api/v1',
        endpoints: [
          { path: '/resources', methods: ['GET', 'POST'], expectedRequestShape: {}, expectedResponseShape: { data: 'ResourceDTO[]' }, authRequired: true, rateLimitCategory: 'general', notes: 'Community resources' },
          { path: '/forums/threads', methods: ['GET', 'POST'], expectedRequestShape: {}, expectedResponseShape: { data: 'ThreadDTO[]' }, authRequired: true, rateLimitCategory: 'general', notes: 'Discussion forums' },
          { path: '/peer-reviews', methods: ['GET'], expectedRequestShape: {}, expectedResponseShape: { data: 'PeerReviewDTO[]' }, authRequired: true, rateLimitCategory: 'general', notes: 'Peer reviews' },
        ],
      },
      {
        name: 'ai-tutor',
        basePath: '/api/v1',
        endpoints: [
          { path: '/tutor/turn', methods: ['POST'], expectedRequestShape: { message: 'string', context: 'object?' }, expectedResponseShape: { stream: 'SSE events' }, authRequired: true, rateLimitCategory: 'ai_tutor', notes: 'AI tutor streaming endpoint' },
          { path: '/qa/query', methods: ['POST'], expectedRequestShape: { question: 'string' }, expectedResponseShape: { stream: 'NDJSON' }, authRequired: true, rateLimitCategory: 'ai_tutor', notes: 'LightRAG QA query' },
        ],
      },
    ],
    totalEndpoints: 16, // count matches above — expand as backend contract evolves
  };
}

// Create empty drift report (NOT_CHECKED until backend runtime available)
export function createEmptyDriftReport(snapshot: ApiContractSnapshot): DriftCheckReport {
  const entries: DriftCheckEntry[] = [];
  for (const service of snapshot.services) {
    for (const ep of service.endpoints) {
      for (const method of ep.methods) {
        entries.push({
          endpointPath: `${service.basePath}${ep.path}`,
          method,
          status: DriftCheckStatus.NOT_CHECKED,
          snapshotField: null,
          runtimeValue: null,
          snapshotValue: null,
          checkedAt: null,
          blocking: false,
        });
      }
    }
  }

  return {
    contractVersion: snapshot.version,
    checkedAt: null,
    backendUrl: null,
    totalEndpoints: entries.length,
    entries,
    summary: {
      match: 0, fieldAdded: 0, fieldRemoved: 0, typeChanged: 0,
      pathChanged: 0, methodChanged: 0, statusChanged: 0,
      notChecked: entries.length, blocking: 0,
    },
    overallStatus: 'NOT_CHECKED',
  };
}
