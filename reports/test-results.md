# PoC Test Results — HarmonyOS NEXT Minimal Frontend

- **Task**: task-002-minimal-harmonyos-poc-20260630
- **Timestamp**: 2026-06-30T10:10:40Z
- **Workspace**: /mnt/nvme/harmonyos-next-minimal-poc

## Toolchain

| Tool | Status |
|------|--------|
| hvigor | ❌ Not found |
| ohpm | ❌ Not found |
| hdc | ❌ Not found |
| DevEco Studio | ❌ Not found |
| **Overall** | **TOOLCHAIN_MISSING** |

## Host Tests (TypeScript)

- **Result**: PASS
- **Runner**: npx tsx
- **File**: host-tests/apiClient.ts

```

=== URL Construction Tests ===

  PASS: buildUrl joins base + path
  PASS: buildUrl with API path
  PASS: buildUrl with auth path
  PASS: buildUrl with xAPI path
  PASS: buildUrl strips trailing slash from base
  PASS: buildUrl with empty base throws descriptive error

=== Auth Header Construction Tests ===

  PASS: buildHeaders has no Authorization when token is null
  PASS: buildHeaders sets Content-Type
  PASS: buildHeaders sets Accept
  PASS: buildHeaders injects Bearer token
  PASS: buildHeaders removes Authorization when token cleared

=== Login Request Shape Tests ===

  PASS: login uses /auth/login path
  PASS: login body has email
  PASS: login body has password
  PASS: login request has no Authorization header

=== Refresh Request Shape Tests ===

  PASS: refresh uses /auth/refresh path
  PASS: refresh body has refresh_token
  PASS: refresh request carries existing token

=== Register Request Shape Tests ===

  PASS: register uses /auth/register path
  PASS: register body has email
  PASS: register body has optional name
  PASS: register body has optional role

=== Course & Task Request Tests ===

  PASS: courses URL correct
  PASS: analytics URL with student ID
  PASS: task submit URL correct

=== Streaming Endpoint Tests ===

  PASS: tutor turn URL
  PASS: QA query URL without stream
  PASS: QA query URL with stream=true

=== Dynamic Endpoint Construction Tests ===

  PASS: course detail path resolved
  PASS: KG status path resolved
  PASS: socratic respond path resolved
  PASS: learning path resolved
  PASS: xAPI statement path resolved
  PASS: node proposal vote path resolved

=== Error Mapping Tests ===

  PASS: AUTH_EXPIRED → banner
  PASS: AUTH_EXPIRED has action label
  PASS: AUTH_EXPIRED should not retry
  PASS: RATE_LIMIT_EXCEEDED → toast
  PASS: RATE_LIMIT_EXCEEDED should retry
  PASS: INTERNAL_ERROR → full_screen
  PASS: INTERNAL_ERROR should retry
  PASS: VALIDATION_ERROR → inline
  PASS: VALIDATION_ERROR should not retry
  PASS: HTTP 401 (no body) → banner (AUTH_EXPIRED fallback)
  PASS: HTTP 429 (unknown body) → toast (rate limit fallback)
  PASS: HTTP 503 → full_screen
  PASS: HTTP 404 → toast
  PASS: Unknown error code → full_screen (fallback)

=== All 26 Error Codes Have Mappings ===

  PASS: BAD_REQUEST has a tier
  PASS: BAD_REQUEST has a userMessage
  PASS: VALIDATION_ERROR has a tier
  PASS: VALIDATION_ERROR has a userMessage
  PASS: AUTH_INVALID_CREDENTIALS has a tier
  PASS: AUTH_INVALID_CREDENTIALS has a userMessage
  PASS: AUTH_EXPIRED has a tier
  PASS: AUTH_EXPIRED has a userMessage
  PASS: AUTH_REQUIRED has a tier
  PASS: AUTH_REQUIRED has a userMessage
  PASS: FORBIDDEN has a tier
  PASS: FORBIDDEN has a userMessage
  PASS: NOT_FOUND has a tier
  PASS: NOT_FOUND has a userMessage
  PASS: CONFLICT has a tier
  PASS: CONFLICT has a userMessage
  PASS: RATE_LIMIT_EXCEEDED has a tier
  PASS: RATE_LIMIT_EXCEEDED has a userMessage
  PASS: INTERNAL_ERROR has a tier
  PASS: INTERNAL_ERROR has a userMessage
  PASS: SERVICE_UNAVAILABLE has a tier
  PASS: SERVICE_UNAVAILABLE has a userMessage
  PASS: UPSTREAM_TIMEOUT has a tier
  PASS: UPSTREAM_TIMEOUT has a userMessage
  PASS: TRUST_LEVEL_INSUFFICIENT has a tier
  PASS: TRUST_LEVEL_INSUFFICIENT has a userMessage
  PASS: RESOURCE_TRUST_MISMATCH has a tier
  PASS: RESOURCE_TRUST_MISMATCH has a userMessage
  PASS: INDEPENDENT_PHASE_LOCKED has a tier
  PASS: INDEPENDENT_PHASE_LOCKED has a userMessage
  PASS: GRADE_VERSION_CONFLICT has a tier
  PASS: GRADE_VERSION_CONFLICT has a userMessage
  PASS: SESSION_LOCKED has a tier
  PASS: SESSION_LOCKED has a userMessage
  PASS: NODE_PROPOSAL_DUPLICATE has a tier
  PASS: NODE_PROPOSAL_DUPLICATE has a userMessage
  PASS: NODE_PROPOSAL_NOT_VOTING has a tier
  PASS: NODE_PROPOSAL_NOT_VOTING has a userMessage
  PASS: NODE_PROPOSAL_SELF_VOTE has a tier
  PASS: NODE_PROPOSAL_SELF_VOTE has a userMessage
  PASS: NODE_PROPOSAL_ALREADY_REVIEWED has a tier
  PASS: NODE_PROPOSAL_ALREADY_REVIEWED has a userMessage
  PASS: SESSION_NOT_FOUND has a tier
  PASS: SESSION_NOT_FOUND has a userMessage
  PASS: SESSION_EXPIRED has a tier
  PASS: SESSION_EXPIRED has a userMessage
  PASS: PAUSE_TIMEOUT has a tier
  PASS: PAUSE_TIMEOUT has a userMessage
  PASS: CONTEXT_LOST has a tier
  PASS: CONTEXT_LOST has a userMessage

=== ApiClient Across Services Coverage ===

  PASS: lms-core auth covered
  PASS: lms-core courses covered
  PASS: lms-core tasks covered
  PASS: lms-core analytics covered
  PASS: lms-core SRS covered
  PASS: community resources covered
  PASS: lightrag KG covered
  PASS: lightrag QA covered
  PASS: ai-tutor turn covered

=== Request Integrity Tests ===

  PASS: Bearer token present for v1/courses
  PASS: Bearer token present for t1/submit
  PASS: Bearer token present for student/s1
  PASS: Bearer token present for tutor/turn
  PASS: Bearer token present for qa/query
  PASS: Bearer token present for v1/resources
  PASS: Bearer token present for learner-map/s1
  PASS: Bearer token present for auth/refresh
  PASS: health check has no Authorization header

=== Results ===

  Passed: 116
  Failed: 0
```

## Static File / Schema Checks

- **Result**: PASS
- **Required files**: 14
- **Missing**: 0
- **Schema errors**: 0


## Summary

| Check | Result |
|-------|--------|
| Host tests (TypeScript) | PASS |
| Static file/schema checks | PASS |
| DevEco/HarmonyOS SDK build | NOT ATTEMPTED (TOOLCHAIN_MISSING) |
| Real device / emulator validation | NOT DONE |
