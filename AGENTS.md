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
