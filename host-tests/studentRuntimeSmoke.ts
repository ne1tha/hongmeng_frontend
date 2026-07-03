#!/usr/bin/env tsx
import { readFileSync } from 'node:fs';

let passed = 0;
let failed = 0;
const failures: string[] = [];

function assert(condition: boolean, message: string): void {
  if (condition) {
    passed += 1;
    console.log(`  ✓ ${message}`);
  } else {
    failed += 1;
    failures.push(message);
    console.error(`  ✗ ${message}`);
  }
}

function read(path: string): string {
  return readFileSync(path, 'utf-8');
}

console.log('\n=== Student Runtime Smoke Guard ===\n');

const dashboard = read('entry/src/main/ets/features/student/DashboardPage.ets');
const courses = read('entry/src/main/ets/features/student/CoursesPage.ets');
const tasks = read('entry/src/main/ets/features/student/TasksPage.ets');
const subpages = read('entry/src/main/ets/features/student/StudentSubPages.ets');

for (const [name, source] of [
  ['DashboardPage', dashboard],
  ['CoursesPage', courses],
  ['TasksPage', tasks],
] as const) {
  assert(source.includes('RuntimeConfig.shouldUseMockData()'), `${name} honors mock data mode at runtime`);
  assert(source.includes('DashboardLoadState.LOADED') || source.includes('LoadState.LOADED'), `${name} can leave LOADING and render loaded content`);
  assert(!/For shape-only:\s*simulate states/.test(source), `${name} no longer ships shape-only loading placeholder`);
}

assert(subpages.includes('private sendQuestion(): void'), 'QaPage has a real sendQuestion handler');
assert(/this\.messages\s*=\s*\[\.\.\.this\.messages/.test(subpages), 'QaPage appends sent/answer messages');
assert(subpages.includes("this.inputText = ''"), 'QaPage clears input after send');
assert(!subpages.includes("Button('Send').onClick(() => { /* POST /api/v1/qa/query */ });"), 'QaPage Send button is not a no-op placeholder');



console.log('\n=== Student Lane Contract-backed Data Guard ===\n');

const studentApi = read('entry/src/main/ets/features/student/StudentLaneApi.ets');
const courseDetail = read('entry/src/main/ets/features/student/CourseDetailPage.ets');
const taskDetail = read('entry/src/main/ets/features/student/TaskDetailPage.ets');
const discuss = read('entry/src/main/ets/features/student/DiscussPage.ets');
const exam = read('entry/src/main/ets/features/student/ExamPage.ets');
const notifications = read('entry/src/main/ets/features/student/NotificationsPage.ets');
const settings = read('entry/src/main/ets/features/student/SettingsPage.ets');

assert(studentApi.includes('STUDENT_ROUTE_BOUNDARIES'), 'StudentLaneApi centralizes backend/fallback route boundaries');
assert(studentApi.includes('/api/v1/profile/me'), 'StudentLaneApi wires profile/me live backend path');
assert(studentApi.includes('/api/v1/courses'), 'StudentLaneApi wires courses live backend path');
assert(studentApi.includes('/api/v1/tasks?course_id='), 'StudentLaneApi uses course-scoped tasks backend path');
assert(studentApi.includes('/api/v1/tasks/${encodeURIComponent(taskId)}/submit'), 'StudentLaneApi wires task submit backend path');
assert(studentApi.includes('SERVICE_UNAVAILABLE') && studentApi.includes('EXTERNAL_SIGNER_REQUIRED') && studentApi.includes('HARMONY_FALLBACK'), 'StudentLaneApi exposes finite fallback boundary labels');
assert(studentApi.includes('fetchDashboard') && studentApi.includes('fetchTasksAcrossCourses'), 'StudentLaneApi provides dashboard/task aggregation methods');

for (const [name, source] of [
  ['DashboardPage', dashboard],
  ['CoursesPage', courses],
  ['CourseDetailPage', courseDetail],
  ['TasksPage', tasks],
  ['TaskDetailPage', taskDetail],
  ['SettingsPage', settings],
] as const) {
  assert(source.includes('StudentLaneApi'), `${name} uses StudentLaneApi instead of local live-mode placeholders`);
}

assert(discuss.includes('SERVICE_UNAVAILABLE') && discuss.includes('No app-local discussion data'), 'DiscussPage labels unavailable community service and blocks fake live data');
assert(subpages.includes('Live backend boundary: QA/tutor service is not exposed'), 'QaPage labels QA/tutor live backend boundary');
assert(subpages.includes('HARMONY_FALLBACK: /api/lms/poll-events'), 'PollPage labels poll-events fallback boundary');
assert(subpages.includes('/api/v1/spaced-repetition/{student_id}/due?course_id='), 'ReviewPage documents real spaced-repetition backend path and missing route context');
assert(exam.includes('/api/v1/exam/{session_id}/reflection') && exam.includes('no unverified success'), 'ExamReflectionPage wires reflection contract and rejects unverified success');
assert(notifications.includes('live mode must not present offline notifications as backend integration'), 'NotificationsPage labels unsupported notification backend');
assert(taskDetail.includes('Offline mode: submission is kept on this device') && taskDetail.includes('not sent to backend'), 'TaskDetailPage does not report offline submission as backend evidence');

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
