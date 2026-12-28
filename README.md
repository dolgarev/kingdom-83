# Kingdom / Hamurabi and Kingdom of Euphoria — Ada Implementations

This repository contains independent Ada implementations of two related
city-state management games:

- **Hamurabi** (also known as **Kingdom**), represented by three independent
  implementations:
  - `kingdom_83` — a single-file Ada 83 implementation;
  - `kingdom_83_plus` — a modular Ada 83 implementation;
  - `kingdom_modern` — an Ada 2022 implementation with SPARK-oriented contracts;
- **Kingdom of Euphoria**, represented by two separate implementations:
  - `euforia` — an Ada 2022 implementation of the 1998 C version by
    Ponpa Dmitriy with SPARK-oriented contracts;
  - `euforia_1984` — an Ada 2022 implementation of the 1984 D3-28 BASIC
    variant with SPARK-oriented contracts.

All implementations are separate codebases with no shared Ada game core. The
Hamurabi versions implement the same normalized improved rules derived from the
classic BASIC listing; each Euphoria implementation follows its own normalized
specification.

## Quick start

Build and run through Docker (GNAT is not required on the host):

```bash
make image      # build the kingdom-83-gnat image
make build      # build all five implementations
make test       # build and run unit and conformance tests in Docker
make run-83     # run the single-file Ada 83 Hamurabi version
make run-83-plus
make run-modern
make run-euforia
make run-euforia-1984
```

The resulting binaries are statically linked and can be run directly on the
host:

```bash
./kingdom_83/dest/kingdom
./kingdom_83_plus/dest/kingdom
./kingdom_modern/dest/kingdom-main
./euforia/dest/euforia-main
./euforia_1984/dest/euforia-1984
```

Both Euphoria programs use a random seed by default. Pass `--seed N` (with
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
- [`docs/euforia-1984.md`](docs/euforia-1984.md) — the normalized 1984 D3-28
  BASIC specification for `euforia_1984`: provenance, state, land/grain rules,
  events, war, unrest, endings, reporting, CLI and normalized quirks.
- [`docs/development.md`](docs/development.md) — build instructions, project
  layout, static binaries, and the test suite.

## License

The repository's own source code, tests, golden fixtures, and documentation
are released under the MIT License; see [LICENSE](LICENSE). Provenance and
third-party notices are in [NOTICE.md](NOTICE.md).

The classic 1978 BASIC Hamurabi listing and the English interface texts taken
from it are treated as public domain under David H. Ahl's 15 June 2022
public-domain dedication; see
[`NOTICE.md`](NOTICE.md#hamurabi-provenance-and-licensing). Statically linked
binaries include the GNAT runtime under GPLv3 with the GCC Runtime Library
Exception 3.1; the applicable license texts are in `LICENSES/`.

## Historical context

*Hamurabi* began as a FOCAL game by Doug Dyment in 1968 and was later
popularized in BASIC by David H. Ahl in *BASIC Computer Games* (1978). The
CP/M title *Kingdom* is another name for the same game. The specification in
`docs/hamurabi-basic.md` records the classic BASIC listing used as the
reference for the normalized rules.

*Kingdom of Euphoria* is a later family of games with earlier 1981 Tiny BASIC
and 1984 D3-28 BASIC variants (see `docs/euforia-history.md`). The 1998 C
version by Ponpa Dmitriy (41PDM) added exchange trading, caravans, diplomacy,
royal events and war to the earlier Hamurabi-like core. The upstream source
repository is
<https://github.com/sergev/vak-opensource/tree/master/games/euforia>;
`docs/euforia.md` records its provenance and the normalized rules used by
`euforia/`, while `docs/euforia-1984.md` records the 1984 rules used by
`euforia_1984/`.
