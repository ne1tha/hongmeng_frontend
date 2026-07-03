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

console.log('\n=== Ready Data No-DB Guard ===\n');

const runtime = readFileSync('entry/src/main/ets/common/RuntimeConfig.ets', 'utf-8');
const mockData = readFileSync('entry/src/main/ets/common/MockData.ets', 'utf-8');
const index = readFileSync('entry/src/main/ets/pages/Index.ets', 'utf-8');

assert(runtime.includes("RUNTIME_MOCK_DATA_WANT_KEY = 'mockDataMode'"), 'RuntimeConfig exposes mockDataMode want parameter');
assert(runtime.includes('private static mockDataMode: boolean = true'), 'mock data mode defaults on for no-database testing');
assert(runtime.includes('shouldUseMockData()'), 'RuntimeConfig has shouldUseMockData accessor');
assert(runtime.includes("localText === 'false'"), 'mock mode can be disabled for real-backend runtime evidence');

assert(mockData.includes('MOCK_TEST_ACCOUNTS'), 'mock account registry exists');
assert(mockData.includes('student@nexus.edu'), 'student mock account exists');
assert(mockData.includes('teacher@nexus.edu'), 'teacher/classroom mock account exists');
assert(mockData.includes('admin@nexus.edu'), 'admin mock account exists');
assert(mockData.includes('Nexus@2026'), 'documented mock password exists');
assert(mockData.includes('static authenticate'), 'mock authentication function exists');
assert(mockData.includes('getMetrics'), 'mock role metrics exist');
assert(mockData.includes('getFeed'), 'mock role feed exists');

assert(index.includes('RuntimeConfig.shouldUseMockData()'), 'Index uses mock mode decision');
assert(index.includes('MockDataStore.authenticate'), 'Index logs in via mock data when enabled');
assert(index.includes('服务就绪'), 'Index indicates service-ready state');
assert(index.includes('请输入课堂账号登录'), 'Index shows product-style classroom account hint');
assert(index.includes('数据概览'), 'role home renders fake data metrics');
assert(index.includes('今日动态'), 'role home renders fake activity feed');
assert(!index.includes("Text('Backend:'"), 'mock mode does not reintroduce backend URL landing');
assert(!index.includes("Button('Health Check'"), 'mock mode does not expose health check on first page');

console.log('\n=== Results ===\n');
console.log(`  Passed: ${passed}`);
console.log(`  Failed: ${failed}`);
if (failures.length > 0) {
  console.log('\n  Failures:');
  for (const f of failures) console.log(`    - ${f}`);
}
console.log('');
process.exit(failed > 0 ? 1 : 0);
