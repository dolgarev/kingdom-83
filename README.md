# Kingdom / Hamurabi and Kingdom of Euphoria — Ada Implementations

This repository contains independent Ada implementations of two related
city-state management games:

- **Hamurabi** (also known as **Kingdom**), represented by three independent
  implementations:
  - `kingdom_83` — a single-file Ada 83 implementation;
  - `kingdom_83_plus` — a modular Ada 83 implementation;
  - `kingdom_modern` — an Ada 2022 implementation with SPARK-oriented contracts;
- **Kingdom of Euphoria**, the later 1998 game by Ponpa Dmitriy, represented by
  `euforia` — a separate Ada 2022 implementation with SPARK-oriented contracts.

All implementations are separate codebases with no shared Ada game core. The
Hamurabi versions implement the same normalized improved rules derived from the
classic BASIC listing; Euphoria implements its own normalized rules.

## Quick start

Build and run through Docker (GNAT is not required on the host):

```bash
make image      # build the kingdom-83-gnat image
make build      # build all four implementations
make test       # build and run unit and conformance tests in Docker
make run-83     # run the single-file Ada 83 Hamurabi version
make run-83-plus
make run-modern
make run-euforia
```

The resulting binaries are statically linked and can be run directly on the
host:

```bash
./kingdom_83/dest/kingdom
./kingdom_83_plus/dest/kingdom
./kingdom_modern/dest/kingdom-main
./euforia/dest/euforia-main
```

Euphoria uses a random seed by default. Pass `--seed N` (with
`1 <= N <= 2147483646`) to reproduce a game; tests use seed `12345`.

See [`docs/development.md`](docs/development.md) for the project structure,
compiler flags, static linking, direct GPRbuild usage, and test details.

## Documentation

- [`docs/hamurabi-basic.md`](docs/hamurabi-basic.md) — the classic BASIC
  reference, the normalized improved Hamurabi rules, formulas, event order,
  constants, input handling, output texts and the deterministic RNG contract.
- [`docs/hamurabi-matrix.md`](docs/hamurabi-matrix.md) — the audit matrix of
  how the original Hamurabi implementations differed from the reference, with
  the task covering each item and the post-fix status.
- [`docs/euforia.md`](docs/euforia.md) — the normalized Kingdom of Euphoria
  specification: provenance, state, annual cycle, events, war, scoring,
  input/output, normalized source bugs and deterministic RNG contract.
- [`docs/euforia-history.md`](docs/euforia-history.md) — historical variants
  and provenance: the 1981 Tiny BASIC version, the 1984 D3-28 BASIC listing,
  and the 1998 C version, with copyright and copying notes.
- [`docs/development.md`](docs/development.md) — build instructions, project
  layout, static binaries, and the test suite.

## License

This project is released under the MIT License; see [LICENSE](LICENSE).
Provenance and third-party runtime notices are in [NOTICE.md](NOTICE.md).

## Historical context

*Hamurabi* began as a FOCAL game by Doug Dyment in 1968 and was later
popularized in BASIC by David H. Ahl in *BASIC Computer Games* (1978). The
CP/M title *Kingdom* is another name for the same game. The specification in
`docs/hamurabi-basic.md` records the classic BASIC listing used as the
reference for the normalized rules.

*Kingdom of Euphoria* is a later game by Ponpa Dmitriy (41PDM, 1998), inspired
by Hamurabi and adding exchange trading, caravans, diplomacy, royal events and
war. The upstream source repository is
<https://github.com/sergev/vak-opensource/tree/master/games/euforia>;
`docs/euforia.md` records its provenance and the normalized rules used here.
