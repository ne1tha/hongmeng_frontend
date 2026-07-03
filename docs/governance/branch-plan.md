# Branch Plan — HarmonyOS NEXT Frontend Migration

**Program**: harmonyos-next-frontend-migration-urgent
**Wave**: W0
**Base commit**: `a2059fd` (main)
**Current branch**: `program/harmonyos-full-parity/w0-repo-20260702-2330`
**Worktree path**: `/mnt/nvme/harmonyos-worktrees/w0-repo-20260702-2330`
**Last updated**: 2026-07-02

## 1. Branch Topology

```
main (a2059fd) ──────────────────────────────────────────────────> [protected, no direct writes]
     \
      program/harmonyos-full-parity/w0-repo-20260702-2330
           │
           ├── [W0-REPO] governance/docs baseline (this branch)
           │
           ├── [future] program/harmonyos-full-parity/W1/foundation
           │     └── W1-FOUNDATION: shell, navigation, auth, API client
           │
           ├── [future] program/harmonyos-full-parity/W2/student
           ├── [future] program/harmonyos-full-parity/W2/teacher
           ├── [future] program/harmonyos-full-parity/W2/admin
           │
           └── [future] program/harmonyos-full-parity/W3/widgets
```

## 2. Branch Naming Convention

```
program/harmonyos-full-parity/{wave_id}/{task_id}
```

Examples:
- `program/harmonyos-full-parity/w0-repo-20260702-2330` (this branch)
- `program/harmonyos-full-parity/W1/foundation`
- `program/harmonyos-full-parity/W2/student`

## 3. Worktree Isolation Rules

### 3.1 Write Isolation

- **Each task branch** gets its own git worktree (`git worktree add`)
- **No cross-worktree writes** — each executor writes only to its assigned worktree
- **No direct main writes** — main is protected; all changes go through feature branches

### 3.2 Conflict Domains

| Domain | Owner | Lock Required |
|--------|-------|---------------|
| `shixun2-governance` | W0-REPO (this task) | `shixun2-governance` |
| `shixun2-foundation` | W1-FOUNDATION | `app-foundation` |
| `student-surfaces` | W1-STUDENT | `student-surfaces` |
| `teacher-surfaces` | W2-TEACHER | `teacher-surfaces` |
| `admin-surfaces` | W3-ADMIN | `admin-surfaces` |
| `heavy-widgets` | W4-WIDGETS | `heavy-widgets` |

### 3.3 Parallel Safety

- W0 tasks (W0-INVENTORY, W0-BACKEND, W0-REPO) are parallel-safe — they touch different domains
- W2 role tasks (student, teacher, admin) are parallel-safe — they use separate worktrees from the same foundation
- Serialization enforced by merge gates, not by branch locking

## 4. Merge Gate Criteria

### 4.1 GATE-W0 (this wave)

**Required before**: W1-FOUNDATION can start
**Evidence required**:
- [ ] Full parity matrix (from W0-INVENTORY)
- [ ] Backend readiness report (from W0-BACKEND)
- [ ] Governance branch with docs/tests (from W0-REPO — this branch)
- [ ] Important architecture decision (from W0-ARCH)

### 4.2 GATE-E-SHIXUN2-BRANCH-WRITES

**Required before**: Any product write to shixun2 branches
**Evidence required**:
- [ ] GATE-E approval JSON
- [ ] `product-write-scope.json` defining allowed paths
- [ ] Branch isolation evidence (this document)

### 4.3 Per-Wave Merge Process

1. Task executor completes work in isolated worktree
2. Task executor commits all changes to feature branch
3. Lead Manager reviews merge request at integration gate
4. If approved: merge to main; if rejected: remove worktree and delete branch
5. Next wave branches from updated main

## 5. Rollback Procedure

If this branch is rejected at GATE-W0:

```bash
# Remove worktree
git worktree remove /mnt/nvme/harmonyos-worktrees/w0-repo-20260702-2330 --force

# Delete branch
git branch -D program/harmonyos-full-parity/w0-repo-20260702-2330
```

The worktree directory and all uncommitted changes are discarded. Main is unaffected.

## 6. Current Branch State

| Property | Value |
|----------|-------|
| Branch name | `program/harmonyos-full-parity/w0-repo-20260702-2330` |
| Base commit | `a2059fd` (main HEAD as of 2026-06-30) |
| Worktree path | `/mnt/nvme/harmonyos-worktrees/w0-repo-20260702-2330` |
| Remote tracking | None (local only) |
| Push target | None configured |
| Protection | No direct main writes; merge gate required |
