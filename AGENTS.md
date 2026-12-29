# Repository Guidelines

## Task workflow (one task = one commit)

This project tracks work with Beads (`bd`) in stealth mode. `bd` does not perform git operations; commits are made manually.

For every tracker task:

1. Take exactly one ready task and read its description and acceptance criteria.
2. Implement only that task.
3. Build and run the relevant tests (`make test` before closing a game-logic or infrastructure task).
4. Stage only the files belonging to that task and commit with the issue ID in the subject, for example:
   ```sh
   git add <files>
   git commit -m "kingdom-3y7.1: Add safe input validation"
   ```
5. Do not start the next task until the working tree is clean and the commit exists.
6. Close the tracker task only after its commit. Record the commit hash first:
   ```sh
   bd comment <issue-id> "commit: $(git rev-parse --short HEAD)"
   bd close <issue-id> --reason "Implemented in commit $(git rev-parse --short HEAD)"
   ```

Rules:

- Do not batch multiple tracker tasks into one commit.
- Do not create empty or placeholder commits to imitate per-task history.
- If a task is too large or touches unrelated areas, split it into smaller tracker tasks before starting.
- Do not stage unrelated changes or generated artifacts.

## Project constraints

- There are three independent Hamurabi implementations (`kingdom_83`, `kingdom_83_plus`, `kingdom_modern`), one separate 1998 Euphoria implementation (`euforia`), and one separate 1984 Kingdom of Euphoria implementation (`euforia_1984`). Do not introduce shared Ada application code between any implementations.
- The authoritative Hamurabi rules are in `docs/hamurabi-basic.md`; the audit matrix is `docs/hamurabi-matrix.md`; conformance scenarios are implemented by `tests/conformance.adb` with fixtures in `tests/fixtures/`; unit tests live in `tests/kingdom_plus_tests.adb` and `tests/kingdom_modern_tests.adb`.
- The authoritative Euphoria rules are in `docs/euforia.md`; its code lives in `euforia/src/`; unit tests live in `euforia/tests/euforia_tests.adb`; conformance scenarios are implemented by `euforia/tests/conformance_euforia.adb` with fixtures in `euforia/tests/fixtures/`.
- The authoritative Kingdom 1984 rules are in `docs/euforia-1984.md`; its separate code lives in `euforia_1984/src/`; unit tests live in `euforia_1984/tests/euforia_1984_tests.adb`; conformance scenarios are implemented by `euforia_1984/tests/conformance_euforia_1984.adb` with fixtures in `euforia_1984/tests/fixtures/`. Its source PDF has unverified license status; do not copy BASIC listing text or Russian interface text into the repository.
- The single-file `kingdom_83` implementation is covered by scenario/golden tests; do not split it into packages just to add unit tests.
- All repository content — source code, comments, tests, fixtures, documentation, and commit messages — must be written in English. Do not add Russian text.
- Build and test through the Docker GNAT toolchain: `make build`, `make test` (requires Docker; no host GNAT installation is required).
- Keep implementations behaviorally aligned with their normalized specifications and ensure `make test` passes before closing implementation or infrastructure tasks.

## Commit messages

- Use `<issue-id>: <imperative summary>` as the commit subject.
- For a commit that legitimately covers a split group of already-completed tasks, list all relevant IDs in the subject, for example:
  `kingdom-r11.3, kingdom-byw.2: Add conformance test runner`

<!-- BEGIN BEADS INTEGRATION v:1 profile:full hash:9c890b20 -->
## Issue Tracking with bd (beads)

**IMPORTANT**: This project uses **bd (beads)** for ALL issue tracking. Do NOT use markdown TODOs, task lists, or other tracking methods.

### Why bd?

- Dependency-aware: Track blockers and relationships between issues
- Git-friendly: Dolt-powered version control with native sync
- Agent-optimized: JSON output, ready work detection, discovered-from links
- Prevents duplicate tracking systems and confusion

### Quick Start

**Check for ready work:**

```bash
bd ready --json
```

**Create new issues:**

```bash
bd create "Issue title" --description="Detailed context" -t bug|feature|task -p 0-4 --json
bd create "Issue title" --description="What this issue is about" -p 1 --deps discovered-from:bd-123 --json
```

**Claim and update:**

```bash
bd update <id> --claim --json
bd update bd-42 --priority 1 --json
```

**Complete work:**

```bash
bd close bd-42 --reason "Completed" --json
```

### Issue Types

- `bug` - Something broken
- `feature` - New functionality
- `task` - Work item (tests, docs, refactoring)
- `epic` - Large feature with subtasks
- `chore` - Maintenance (dependencies, tooling)

### Priorities

- `0` - Critical (security, data loss, broken builds)
- `1` - High (major features, important bugs)
- `2` - Medium (default, nice-to-have)
- `3` - Low (polish, optimization)
- `4` - Backlog (future ideas)

### Workflow for AI Agents

1. **Check ready work**: `bd ready` shows unblocked issues
2. **Claim your task atomically**: `bd update <id> --claim`
3. **Work on it**: Implement, test, document
4. **Discover new work?** Create linked issue:
   - `bd create "Found bug" --description="Details about what was found" -p 1 --deps discovered-from:<parent-id>`
5. **Complete**: `bd close <id> --reason "Done"`

### Quality
- Use `--acceptance` and `--design` fields when creating issues
- Use `--validate` to check description completeness

### Lifecycle
- `bd defer <id>` / `bd supersede <id>` for issue management
- `bd stale` / `bd orphans` / `bd lint` for hygiene
- `bd human <id>` to flag for human decisions
- `bd formula list` / `bd mol pour <name>` for structured workflows

### Sync

bd stores issue history in Dolt:

- Each write auto-commits to Dolt history
- Do not treat `.beads/issues.jsonl` as the sync protocol

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/core-concepts/sync-concepts.md for details and anti-patterns.

### Important Rules

- ✅ Use bd for ALL task tracking
- ✅ Always use `--json` flag for programmatic use
- ✅ Link discovered work with `discovered-from` dependencies
- ✅ Check `bd ready` before asking "what should I work on?"
- ❌ Do NOT create markdown TODO lists
- ❌ Do NOT use external issue trackers
- ❌ Do NOT duplicate tracking systems

For more details, see README.md and https://github.com/gastownhall/beads/blob/main/docs/getting-started/quickstart.md.

## Agent Context Profiles

The managed Beads block is task-tracking guidance, not permission to override repository, user, or orchestrator instructions.

- **Conservative (default)**: Use `bd` for task tracking. Do not run git commits, git pushes, or Dolt remote sync unless explicitly asked. At handoff, report changed files, validation, and suggested next commands.
- **Minimal**: Keep tool instruction files as pointers to `bd prime`; use the same conservative git policy unless active instructions say otherwise.
- **Team-maintainer**: Only when the repository explicitly opts in, agents may close beads, run quality gates, commit, and push as part of session close. A current "do not commit" or "do not push" instruction still wins.

## Session Completion

This protocol applies when ending a Beads implementation workflow. It is subordinate to explicit user, repository, and orchestrator instructions.

1. **File issues for remaining work** - Create beads for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **Handle git/sync by active profile**:
   ```bash
   # Conservative/minimal/default: report status and proposed commands; wait for approval.
   git status

   # Team-maintainer opt-in only, unless current instructions forbid it:
   git pull --rebase
   git push
   git status
   ```
5. **Hand off** - Summarize changes, validation, issue status, and any blocked sync/commit/push step

**Critical rules:**
- Explicit user or orchestrator instructions override this Beads block.
- Do not commit or push without clear authority from the active profile or the current user request.
- If a required sync or push is blocked, stop and report the exact command and error.

<!-- END BEADS INTEGRATION -->
