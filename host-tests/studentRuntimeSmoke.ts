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
  assert(/loadState\s*=\s*(?:DashboardLoadState|LoadState)\.LOADED/.test(source), `${name} can leave LOADING and render loaded content`);
  assert(!/For shape-only:\s*simulate states/.test(source), `${name} no longer ships shape-only loading placeholder`);
}

assert(subpages.includes('private sendQuestion(): void'), 'QaPage has a real sendQuestion handler');
assert(/this\.messages\s*=\s*\[\.\.\.this\.messages/.test(subpages), 'QaPage appends sent/answer messages');
assert(subpages.includes("this.inputText = ''"), 'QaPage clears input after send');
assert(!subpages.includes("Button('Send').onClick(() => { /* POST /api/v1/qa/query */ });"), 'QaPage Send button is not a no-op placeholder');

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
