#!/usr/bin/env node
/**
 * HarmonyOS NEXT runtime evidence runner.
 *
 * Purpose: run on a machine where DevEco Studio / HarmonyOS SDK / hdc are actually installed.
 * This script does not store secrets. It captures build/install/launch/hot-start evidence and
 * writes a claim-bounded report under reports/runtime-evidence-report.json.
 */
import fs from 'node:fs';
import http from 'node:http';
import https from 'node:https';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const PROJECT_ROOT = path.resolve(new URL('..', import.meta.url).pathname);
const DEFAULT_BUNDLE = 'com.pythondatanexus.harmonyospoc';
const DEFAULT_ABILITY = 'EntryAbility';
const DEFAULT_HAP = path.join(PROJECT_ROOT, 'entry', 'build', 'default', 'outputs', 'default', 'entry-default-signed.hap');
const DEFAULT_REPORT = path.join(PROJECT_ROOT, 'reports', 'runtime-evidence-report.json');
const PLACEHOLDER_BACKEND_HOST = 'api.example.com';

function parseArgs(argv) {
  const args = {
    backendBaseUrl: process.env.HARMONYOS_BACKEND_BASE_URL || '',
    bundleName: DEFAULT_BUNDLE,
    abilityName: DEFAULT_ABILITY,
    hapPath: DEFAULT_HAP,
    output: DEFAULT_REPORT,
    sdkHome: process.env.DEVECO_SDK_HOME || process.env.HOS_SDK_HOME || process.env.OHOS_SDK_HOME || '',
    hdc: process.env.HDC_BIN || '',
    hvigor: process.env.HVIGOR_BIN || '',
    skipBuild: false,
    skipInstall: false,
    dryRun: false,
    requireBackendMarker: true,
    timeoutMs: 120000,
  };
  for (let i = 0; i < argv.length; i += 1) {
    const a = argv[i];
    const next = () => argv[++i] || '';
    if (a === '--backend-base-url') args.backendBaseUrl = next();
    else if (a === '--bundle-name') args.bundleName = next();
    else if (a === '--ability-name') args.abilityName = next();
    else if (a === '--hap') args.hapPath = path.resolve(next());
    else if (a === '--output') args.output = path.resolve(next());
    else if (a === '--sdk-home') args.sdkHome = path.resolve(next());
    else if (a === '--hdc') args.hdc = path.resolve(next());
    else if (a === '--hvigor') args.hvigor = next();
    else if (a === '--skip-build') args.skipBuild = true;
    else if (a === '--skip-install') args.skipInstall = true;
    else if (a === '--dry-run') args.dryRun = true;
    else if (a === '--no-require-backend-marker') args.requireBackendMarker = false;
    else if (a === '--timeout-ms') args.timeoutMs = Number(next()) || args.timeoutMs;
    else if (a === '--help' || a === '-h') {
      printHelp();
      process.exit(0);
    } else {
      throw new Error(`Unknown argument: ${a}`);
    }
  }
  return args;
}

function printHelp() {
  console.log(`Usage:
  node scripts/run-runtime-evidence.mjs --backend-base-url http://<host>:<port> [options]

Options:
  --sdk-home <path>        DevEco/HarmonyOS SDK home. Also reads DEVECO_SDK_HOME/HOS_SDK_HOME/OHOS_SDK_HOME.
  --hvigor <path|command>  hvigor executable/command. Also reads HVIGOR_BIN.
  --hdc <path>            hdc executable. Also reads HDC_BIN.
  --hap <path>            HAP path, default entry/build/default/outputs/default/entry-default-signed.hap.
  --bundle-name <name>    Bundle name, default ${DEFAULT_BUNDLE}.
  --ability-name <name>   Ability name, default ${DEFAULT_ABILITY}.
  --skip-build            Do not run hvigor assembleHap.
  --skip-install          Do not run hdc install.
  --dry-run               Only discover tools and print planned commands.
  --no-require-backend-marker
                           Do not require HARMONY_RUNTIME_BACKEND_CALL in hilog for PASS.
  --output <path>         Report path, default reports/runtime-evidence-report.json.
`);
}

function sanitizeForLog(value) {
  return String(value)
    .replace(/https?:\/\/[^\s"'<>]+/gi, 'REDACTED_URL')
    .replace(/(Authorization\s*[:=]\s*Bearer\s+)[^\s"'<>]+/gi, '$1REDACTED')
    .replace(/(access[_-]?token[=:\s]+)[^\s"'<>]+/gi, '$1REDACTED')
    .replace(/(refresh[_-]?token[=:\s]+)[^\s"'<>]+/gi, '$1REDACTED');
}

function quoteForLog(args) {
  return args.map((x) => {
    const clean = sanitizeForLog(x);
    return clean.includes(' ') ? JSON.stringify(clean) : clean;
  }).join(' ');
}

function sanitizeOutput(value) {
  return sanitizeForLog(value || '').slice(-12000);
}

function isPlaceholderBackendUrl(value) {
  const text = String(value || '').trim().toLowerCase();
  return !text || text.includes(PLACEHOLDER_BACKEND_HOST);
}

function withHealthPath(baseUrl) {
  const url = new URL(baseUrl);
  const basePath = url.pathname.endsWith('/') ? url.pathname.slice(0, -1) : url.pathname;
  url.pathname = `${basePath}/health`;
  url.search = '';
  return url;
}

function backendHealthProbe(baseUrl, timeoutMs = 10000) {
  const startedAt = new Date().toISOString();
  return new Promise((resolve) => {
    let healthUrl;
    try {
      healthUrl = withHealthPath(baseUrl);
    } catch (error) {
      resolve({
        name: 'backend_health_probe',
        status: 'FAIL',
        command: 'node_http_health_probe REDACTED_URL/health',
        startedAt,
        endedAt: new Date().toISOString(),
        exitCode: 1,
        stdout: '',
        stderr: sanitizeOutput(error?.message || String(error)),
        responseCode: null,
      });
      return;
    }

    const client = healthUrl.protocol === 'https:' ? https : http;
    const req = client.request(healthUrl, { method: 'GET', timeout: timeoutMs, headers: { Accept: 'application/json' } }, (res) => {
      let body = '';
      res.setEncoding('utf8');
      res.on('data', (chunk) => {
        body += chunk;
        if (body.length > 4096) body = body.slice(-4096);
      });
      res.on('end', () => {
        resolve({
          name: 'backend_health_probe',
          status: res.statusCode && res.statusCode >= 200 && res.statusCode < 500 ? 'PASS' : 'FAIL',
          command: 'node_http_health_probe REDACTED_URL/health',
          startedAt,
          endedAt: new Date().toISOString(),
          exitCode: res.statusCode && res.statusCode >= 200 && res.statusCode < 500 ? 0 : 1,
          stdout: sanitizeOutput(body),
          stderr: '',
          responseCode: res.statusCode || null,
        });
      });
    });
    req.on('timeout', () => {
      req.destroy(new Error('backend health probe timed out'));
    });
    req.on('error', (error) => {
      resolve({
        name: 'backend_health_probe',
        status: 'FAIL',
        command: 'node_http_health_probe REDACTED_URL/health',
        startedAt,
        endedAt: new Date().toISOString(),
        exitCode: 1,
        stdout: '',
        stderr: sanitizeOutput(error?.message || String(error)),
        responseCode: null,
      });
    });
    req.end();
  });
}

function which(cmd) {
  const probe = process.platform === 'win32'
    ? spawnSync('where', [cmd], { encoding: 'utf8' })
    : spawnSync('bash', ['-lc', `command -v ${cmd}`], { encoding: 'utf8' });
  if (probe.status === 0) return probe.stdout.split(/\r?\n/).find(Boolean)?.trim() || '';
  return '';
}

function candidateFiles(sdkHome, names) {
  if (!sdkHome) return [];
  const suffixes = process.platform === 'win32' ? ['.exe', '.cmd', '.bat', ''] : ['', '.sh'];
  const dirs = [
    sdkHome,
    path.join(sdkHome, 'toolchains'),
    path.join(sdkHome, 'HarmonyOS-NEXT2', 'toolchains'),
    path.join(sdkHome, 'HarmonyOS-NEXT', 'toolchains'),
    path.join(sdkHome, 'HarmonyOS-5.0.0', 'toolchains'),
    path.join(sdkHome, 'hmscore', 'toolchains'),
    path.join(sdkHome, 'command-line-tools', 'bin'),
  ];
  const out = [];
  for (const d of dirs) {
    for (const n of names) {
      for (const s of suffixes) out.push(path.join(d, n + s));
    }
  }
  return out;
}

function firstExecutable(paths) {
  for (const p of paths) {
    try {
      if (p && fs.existsSync(p) && fs.statSync(p).isFile()) return p;
    } catch { /* ignore */ }
  }
  return '';
}

function discover(args) {
  const hdc = args.hdc || firstExecutable(candidateFiles(args.sdkHome, ['hdc'])) || which('hdc');
  const hvigor = args.hvigor || which('hvigor') || which('hvigorw') || firstExecutable([
    path.join(PROJECT_ROOT, 'hvigorw'),
    path.join(PROJECT_ROOT, 'hvigorw.bat'),
    ...candidateFiles(args.sdkHome, ['hvigor', 'hvigorw']),
  ]);
  const ohpm = firstExecutable(candidateFiles(args.sdkHome, ['ohpm'])) || which('ohpm');
  return { hdc, hvigor, ohpm, sdkHome: args.sdkHome };
}

function runStep(name, cmd, cmdArgs, options = {}) {
  const startedAt = new Date().toISOString();
  if (options.dryRun) {
    return { name, status: 'DRY_RUN', command: quoteForLog([cmd, ...cmdArgs]), startedAt, endedAt: new Date().toISOString(), stdout: '', stderr: '', exitCode: null };
  }
  const result = spawnSync(cmd, cmdArgs, {
    cwd: options.cwd || PROJECT_ROOT,
    encoding: 'utf8',
    timeout: options.timeoutMs || 120000,
    shell: process.platform === 'win32',
    env: { ...process.env, ...(options.env || {}) },
  });
  return {
    name,
    status: result.status === 0 ? 'PASS' : 'FAIL',
    command: quoteForLog([cmd, ...cmdArgs]),
    startedAt,
    endedAt: new Date().toISOString(),
    exitCode: result.status,
    signal: result.signal,
    stdout: sanitizeOutput(result.stdout),
    stderr: sanitizeOutput(result.stderr),
    error: result.error ? String(result.error.message || result.error) : undefined,
  };
}


function buildLaunchArgs(args) {
  const launchArgs = ['shell', 'aa', 'start', '-a', args.abilityName, '-b', args.bundleName];
  if (args.backendBaseUrl) {
    launchArgs.push('--ps', 'backendBaseUrl', args.backendBaseUrl);
    launchArgs.push('--ps', 'autoHealthCheck', 'true');
    launchArgs.push('--ps', 'mockDataMode', 'false');
  }
  return launchArgs;
}

function collectRuntimeMarkers(steps) {
  const combined = steps.map((s) => `${s.stdout || ''}\n${s.stderr || ''}`).join('\n');
  return {
    entryAbilityOnCreate: combined.includes('EntryAbility onCreate'),
    indexLoaded: combined.includes('pages/Index loaded successfully'),
    appRuntimeBackendCall: combined.includes('HARMONY_RUNTIME_BACKEND_CALL'),
    localDataTrue: combined.includes('localData=true'),
    liveModeBackendCall: combined
      .split(/\r?\n/)
      .some((line) => line.includes('HARMONY_RUNTIME_BACKEND_CALL') && line.includes('mode=live') && line.includes('localData=false')),
    backendCallLines: combined
      .split(/\r?\n/)
      .filter((line) => line.includes('HARMONY_RUNTIME_BACKEND_CALL'))
      .slice(-20),
  };
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  fs.mkdirSync(path.dirname(args.output), { recursive: true });
  const outputBase = path.basename(args.output).replace(/\.json$/i, '');
  const logDir = path.join(path.dirname(args.output), `${outputBase}-logs`);
  fs.rmSync(logDir, { recursive: true, force: true });
  fs.mkdirSync(logDir, { recursive: true });

  const tools = discover(args);
  const blockers = [];
  if (!tools.hdc) blockers.push('HDC_NOT_FOUND');
  if (!args.skipBuild && !tools.hvigor) blockers.push('HVIGOR_NOT_FOUND');
  if (!args.backendBaseUrl) blockers.push('BACKEND_BASE_URL_NOT_SET');
  if (args.backendBaseUrl && isPlaceholderBackendUrl(args.backendBaseUrl)) blockers.push('BACKEND_BASE_URL_PLACEHOLDER_OR_MOCK_ONLY');

  const steps = [];
  if (args.backendBaseUrl && !isPlaceholderBackendUrl(args.backendBaseUrl)) {
    const healthProbe = args.dryRun
      ? {
        name: 'backend_health_probe',
        status: 'DRY_RUN',
        command: 'node_http_health_probe REDACTED_URL/health',
        startedAt: new Date().toISOString(),
        endedAt: new Date().toISOString(),
        stdout: '',
        stderr: '',
        exitCode: null,
        responseCode: null,
      }
      : await backendHealthProbe(args.backendBaseUrl, Math.min(args.timeoutMs, 10000));
    steps.push(healthProbe);
    if (!args.dryRun && healthProbe.status !== 'PASS') blockers.push('BACKEND_HEALTH_PROBE_FAILED');
  }

  if (blockers.length === 0 || args.dryRun) {
    if (!args.skipBuild) {
      steps.push(runStep('hvigor_assemble_hap', tools.hvigor || '<hvigor>', ['assembleHap'], { dryRun: args.dryRun, timeoutMs: args.timeoutMs }));
    }
    const hapExists = fs.existsSync(args.hapPath);
    if (!hapExists && !args.dryRun) blockers.push('HAP_NOT_FOUND_AFTER_BUILD');
    if (!args.skipInstall && (hapExists || args.dryRun)) {
      steps.push(runStep('hdc_install', tools.hdc || '<hdc>', ['install', args.hapPath], { dryRun: args.dryRun, timeoutMs: args.timeoutMs }));
    }
    steps.push(runStep('hdc_target_list', tools.hdc || '<hdc>', ['list', 'targets'], { dryRun: args.dryRun, timeoutMs: args.timeoutMs }));
    const launchArgs = buildLaunchArgs(args);
    steps.push(runStep('hdc_launch', tools.hdc || '<hdc>', launchArgs, { dryRun: args.dryRun, timeoutMs: args.timeoutMs }));
    steps.push(runStep('hdc_hot_start_relaunch', tools.hdc || '<hdc>', launchArgs, { dryRun: args.dryRun, timeoutMs: args.timeoutMs }));
    steps.push(runStep('hdc_hilog_tail', tools.hdc || '<hdc>', ['hilog', '-x'], { dryRun: args.dryRun, timeoutMs: 15000 }));
  }

  for (const step of steps) {
    fs.writeFileSync(path.join(logDir, `${step.name}.json`), JSON.stringify(step, null, 2));
  }

  const passedSteps = steps.filter((s) => s.status === 'PASS').map((s) => s.name);
  const failedSteps = steps.filter((s) => s.status === 'FAIL').map((s) => s.name);
  const runtimeMarkers = collectRuntimeMarkers(steps);
  if (!args.dryRun && blockers.length === 0 && args.requireBackendMarker && !runtimeMarkers.appRuntimeBackendCall) {
    blockers.push('APP_RUNTIME_BACKEND_MARKER_NOT_FOUND');
  }
  if (!args.dryRun && runtimeMarkers.localDataTrue) {
    blockers.push('APP_RUNTIME_LOCAL_DATA_MARKER_DISQUALIFIES_LIVE_PASS');
  }
  if (!args.dryRun && blockers.length === 0 && args.requireBackendMarker && !runtimeMarkers.liveModeBackendCall) {
    blockers.push('APP_RUNTIME_LIVE_MODE_MARKER_NOT_FOUND');
  }
  const runtimePass = blockers.length === 0 && failedSteps.length === 0 && !args.dryRun;
  const report = {
    artifact_type: 'harmonyos_runtime_evidence_report',
    created_at: new Date().toISOString(),
    project_root: PROJECT_ROOT,
    evidence_level: runtimePass ? 'emulator_runtime_smoke' : (args.dryRun ? 'dry_run_command_plan' : 'blocked_runtime_evidence'),
    claim_boundary: runtimePass ? 'runtime_smoke_only_not_full_parity' : 'not_runtime_verified',
    args: {
      backendBaseUrl: args.backendBaseUrl ? 'PRESENT_REDACTED_HOST_ONLY' : 'MISSING',
      bundleName: args.bundleName,
      abilityName: args.abilityName,
      hapPath: args.hapPath,
      output: args.output,
      skipBuild: args.skipBuild,
      skipInstall: args.skipInstall,
      dryRun: args.dryRun,
      requireBackendMarker: args.requireBackendMarker,
      mockDataMode: args.backendBaseUrl ? 'false' : 'not_supplied',
    },
    tool_discovery: {
      sdkHome: tools.sdkHome || 'MISSING',
      hvigor: tools.hvigor || 'MISSING',
      ohpm: tools.ohpm || 'MISSING',
      hdc: tools.hdc || 'MISSING',
      platform: `${os.platform()}-${os.arch()}`,
    },
    blockers,
    passedSteps,
    failedSteps,
    logDir,
    steps,
    runtime_markers: runtimeMarkers,
    runtime_evidence: {
      hap_build: passedSteps.includes('hvigor_assemble_hap') || args.skipBuild,
      hdc_install: passedSteps.includes('hdc_install') || args.skipInstall,
      emulator_launch: passedSteps.includes('hdc_launch'),
      hot_start: passedSteps.includes('hdc_hot_start_relaunch'),
      app_runtime_backend_call: runtimeMarkers.appRuntimeBackendCall,
      app_runtime_live_mode_call: runtimeMarkers.liveModeBackendCall,
      app_runtime_local_data_disqualified: runtimeMarkers.localDataTrue,
      backend_health_probe: passedSteps.includes('backend_health_probe'),
    },
    next_manual_check: runtimePass
      ? 'Open the app in emulator, exercise student/teacher/admin/auth/widget flows, and inspect NetworkKit/backend logs for real API calls.'
      : 'Run this script on a DevEco-capable Windows x64 or macOS arm64 host with SDK/hdc visible.',
    secret_safety: { contains_secrets: false, note: 'Backend URL is redacted in the report; do not pass tokens/cookies to this script.' },
  };
  fs.writeFileSync(args.output, JSON.stringify(report, null, 2));
  console.log(JSON.stringify({ status: runtimePass ? 'PASS' : 'BLOCKED_OR_DRY_RUN', report: args.output, blockers, failedSteps }, null, 2));
  process.exit(runtimePass ? 0 : 2);
}

main().catch((error) => {
  console.error(error?.stack || String(error));
  process.exit(1);
});
