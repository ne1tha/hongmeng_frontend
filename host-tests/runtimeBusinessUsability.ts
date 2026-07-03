#!/usr/bin/env tsx
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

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
function walk(dir: string): string[] {
  const out: string[] = [];
  for (const name of readdirSync(dir)) {
    const p = join(dir, name);
    const st = statSync(p);
    if (st.isDirectory()) out.push(...walk(p));
    else if (p.endsWith('.ets')) out.push(p);
  }
  return out;
}
function read(p: string): string { return readFileSync(p, 'utf-8'); }

console.log('\n=== Runtime Business Usability Guard ===\n');

const sourceFiles = [...walk('entry/src/main/ets/features'), ...walk('entry/src/main/ets/pages')];
const noOpClickFiles: string[] = [];
const buttonsWithoutRuntimeAction: string[] = [];
const commentOnlySuccessBranches: string[] = [];
const disabledByUnsetRequiredState: string[] = [];
const fireAndForgetSubmitHandlers: string[] = [];
const modelLoadWithoutPageRefresh: string[] = [];
const shapeOnlyFiles: string[] = [];
const staticClaimFiles: string[] = [];
const infiniteLoadingFiles: string[] = [];
const visiblePlaceholderFiles: string[] = [];
const userVisibleImplementationTerms: string[] = [];

function findButtonLinesWithoutClick(file: string, src: string): string[] {
  const lines = src.split(/\r?\n/);
  const findings: string[] = [];
  for (let i = 0; i < lines.length; i += 1) {
    const line = lines[i];
    if (!line.includes('Button(') || line.trim().startsWith('//')) {
      continue;
    }

    const block: string[] = [line];
    for (let j = i + 1; j < Math.min(lines.length, i + 12); j += 1) {
      const next = lines[j];
      if (next.includes('Button(') && !next.trim().startsWith('.') && !next.trim().startsWith('//')) {
        break;
      }
      block.push(next);
      if (next.includes(';') || next.trim().endsWith(');')) {
        break;
      }
    }

    if (!block.join('\n').includes('.onClick')) {
      findings.push(`${file}:${i + 1}: ${line.trim()}`);
    }
  }
  return findings;
}

function hasVisibleBusinessPlaceholder(src: string): boolean {
  const textLiteralPatterns = [
    /Text\(\s*['"`][^'"`]*(?:will appear here|content here|content goes here|static text page)/i,
    /Text\(\s*['"`][^'"`]*(?:widget_adapter_ready|runtime proof|proof pending|backend stream proof)/i,
    /Text\(\s*['"`][^'"`]*(?:Native .* fallback|fallback waits|Pending file selection|offline-safe pending)/i,
    /Text\(\s*['"`][^'"`]*(?:runtime-gated|waits for DevEco|DevEco ArkWeb proof)/i,
  ];
  return textLiteralPatterns.some(pattern => pattern.test(src));
}

function findImplementationTermsInStringLiterals(file: string, src: string): string[] {
  const findings: string[] = [];
  const literalPattern = /(['"`])((?:\\.|(?!\1)[\s\S])*?)\1/g;
  const forbidden = /演示|仿真|mock|demo|simulate/i;
  let match: RegExpExecArray | null = literalPattern.exec(src);
  while (match !== null) {
    const value = match[2];
    const quoteStart = match.index;
    const line = src.slice(0, quoteStart).split(/\r?\n/).length;
    const isImportPath = value.startsWith('./') || value.startsWith('../');
    const isRouteOrUrl = value.startsWith('pages/') || value.startsWith('features/') || value.startsWith('http') || value.startsWith('/api/');
    if (!isImportPath && !isRouteOrUrl && forbidden.test(value)) {
      findings.push(`${file}:${line}: ${value.replace(/\s+/g, ' ').slice(0, 120)}`);
    }
    match = literalPattern.exec(src);
  }
  return findings;
}

for (const file of sourceFiles) {
  const src = read(file);
  if (/onClick\s*\(\s*\(\)\s*=>\s*\{\s*\/\*/.test(src) || /onClick\s*\(\s*\(\)\s*=>\s*\{\s*\}\s*\)/.test(src)) {
    noOpClickFiles.push(file);
  }
  if (/if\s*\([^)]+\)\s*\{\s*\/\*/.test(src)) {
    commentOnlySuccessBranches.push(file);
  }
  if (/@State\s+[^;\n]*courseId:\s*string\s*=\s*''/.test(src) &&
      /\.enabled\([^)]*courseId\.length\s*>\s*0/.test(src) &&
      !/this\.courseId\s*=/.test(src)) {
    disabledByUnsetRequiredState.push(file);
  }
  if (/private\s+\w+\(\):\s*void\s*\{[\s\S]{0,400}this\.model\.(?:uploadResource|saveTask)\(/.test(src) &&
      !/await\s+this\.model\.(?:uploadResource|saveTask)\(/.test(src)) {
    fireAndForgetSubmitHandlers.push(file);
  }
  if (/@State\s+model:/.test(src) &&
      /model\.get(?:State|TaskState|StudentsState|SubmissionsState|SectionState)\(\)/.test(src) &&
      (/(?:aboutToAppear|loadData)\(\):\s*(?:void|Promise<void>)\s*\{[^}]*this\.model\.load/.test(src)) &&
      !/await\s+this\.model\.load/.test(src) &&
      !/refreshView\(\)/.test(src)) {
    modelLoadWithoutPageRefresh.push(file);
  }
  buttonsWithoutRuntimeAction.push(...findButtonLinesWithoutClick(file, src));
  if (/For shape-only:\s*simulate|shape-only:\s*simulate/.test(src)) {
    shapeOnlyFiles.push(file);
  }
  if (/Claim ceiling:\s*native_interaction_shape_static;.*pending/i.test(src)) {
    staticClaimFiles.push(file);
  }
  if (/will appear here|content here|content goes here|waits for backend|Video component placeholder|file picker stub|DEPRECATED legacy route/.test(src) ||
      hasVisibleBusinessPlaceholder(src)) {
    visiblePlaceholderFiles.push(file);
  }
  userVisibleImplementationTerms.push(...findImplementationTermsInStringLiterals(file, src));
  if ((src.includes('LoadingProgress') || src.includes('LOADING')) &&
      (/loadState\s*=\s*(?:LoadState|DashboardLoadState)\.LOADING/.test(src)) &&
      !(/loadState\s*=\s*(?:LoadState|DashboardLoadState)\.(?:LOADED|EMPTY|ERROR|STALE|OFFLINE)/.test(src))) {
    infiniteLoadingFiles.push(file);
  }
}

assert(noOpClickFiles.length === 0, `no comment-only/no-op onClick handlers remain (${noOpClickFiles.length})`);
for (const f of noOpClickFiles) console.log(`    no-op: ${f}`);
assert(commentOnlySuccessBranches.length === 0, `no form success branches are comment-only placeholders (${commentOnlySuccessBranches.length})`);
for (const f of commentOnlySuccessBranches) console.log(`    success placeholder: ${f}`);
assert(disabledByUnsetRequiredState.length === 0, `no create forms are disabled by required state with no setter (${disabledByUnsetRequiredState.length})`);
for (const f of disabledByUnsetRequiredState) console.log(`    unset required state: ${f}`);
assert(fireAndForgetSubmitHandlers.length === 0, `no upload/save form handlers fire-and-forget without visible result handling (${fireAndForgetSubmitHandlers.length})`);
for (const f of fireAndForgetSubmitHandlers) console.log(`    fire-and-forget form: ${f}`);
assert(modelLoadWithoutPageRefresh.length === 0, `no model-backed pages load data without forcing a page state refresh (${modelLoadWithoutPageRefresh.length})`);
for (const f of modelLoadWithoutPageRefresh) console.log(`    model refresh risk: ${f}`);
assert(buttonsWithoutRuntimeAction.length === 0, `no visible Button controls lack runtime onClick handlers (${buttonsWithoutRuntimeAction.length})`);
for (const f of buttonsWithoutRuntimeAction) console.log(`    button: ${f}`);
assert(shapeOnlyFiles.length === 0, `no shipped shape-only simulated runtime flows remain (${shapeOnlyFiles.length})`);
for (const f of shapeOnlyFiles) console.log(`    shape-only: ${f}`);
assert(staticClaimFiles.length === 0, `no routable pages still declare static-only pending runtime claims (${staticClaimFiles.length})`);
for (const f of staticClaimFiles) console.log(`    static claim: ${f}`);
assert(infiniteLoadingFiles.length === 0, `no obvious loadState LOADING pages lack terminal states (${infiniteLoadingFiles.length})`);
for (const f of infiniteLoadingFiles) console.log(`    loading: ${f}`);
assert(visiblePlaceholderFiles.length === 0, `no visible placeholder business copy remains (${visiblePlaceholderFiles.length})`);
for (const f of visiblePlaceholderFiles) console.log(`    placeholder: ${f}`);
assert(userVisibleImplementationTerms.length === 0, `no user-visible strings expose demo/mock/simulation wording (${userVisibleImplementationTerms.length})`);
for (const f of userVisibleImplementationTerms) console.log(`    implementation wording: ${f}`);

const expectedRuntimeFiles = [
  'entry/src/main/ets/features/student/CourseDetailPage.ets',
  'entry/src/main/ets/features/student/DiscussPage.ets',
  'entry/src/main/ets/features/student/NotificationsPage.ets',
  'entry/src/main/ets/features/student/TaskDetailPage.ets',
  'entry/src/main/ets/features/student/StudentSubPages.ets',
  'entry/src/main/ets/features/auth/AuthLoginPage.ets',
  'entry/src/main/ets/features/auth/AuthRegisterPage.ets',
  'entry/src/main/ets/features/auth/AuthForgotPasswordPage.ets',
  'entry/src/main/ets/features/onboarding/OnboardingPage.ets',
];
for (const file of expectedRuntimeFiles) {
  const src = read(file);
  assert(src.includes('@State') && /message|Message|status|Status|state|State|banner|Banner|toast|Toast|selected|Selected|submitted|Submitted|loadState/.test(src), `${file} exposes runtime-visible state`);
}

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
