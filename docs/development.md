# Development guide

This document contains the build, project structure, static linking, and test
details for the three independent Hamurabi implementations.

## Project structure

```text
kingdom_83/
  kingdom_83.gpr
  src/kingdom.adb             -- single-file Ada 83 game (unit Kingdom)

kingdom_83_plus/
  kingdom_83_plus.gpr
  src/kingdom.adb             -- main interaction loop
  src/kingdom_logic.ads/.adb  -- game state, rules, input, events and texts

kingdom_modern/
  kingdom_modern.gpr
  src/kingdom.ads             -- root package
  src/kingdom-logic.ads/.adb  -- SPARK-oriented game logic (no I/O)
  src/kingdom-main.adb        -- Ada 2022 main program and I/O

docs/
  hamurabi-basic.md           -- normalized specification and BASIC reference
  hamurabi-matrix.md          -- implementation gap matrix and post-fix status
  development.md              -- this guide

tests/
  conformance.adb/.gpr        -- black-box scenario runner (C01-C12)
  kingdom_plus_tests.adb      -- unit tests for Kingdom_Logic.Rules
  kingdom_modern_tests.adb    -- unit tests for Kingdom.Logic
  unit_plus.gpr/unit_modern.gpr
  fixtures/                   -- golden .in/.out full-game and large-value scenarios
Dockerfile                    -- Debian + GNAT + GPRbuild
Makefile                      -- image/build/run/test/shell/clean targets
```

## Compiler flags and SPARK

- Ada 83 implementations: `-gnat83 -gnatwa -O2`;
- modern implementation: `-gnat2022 -gnatwa -gnata -O2`.

All three GPR projects statically link their executables using `-static` in
the `Binder` and `Linker` packages. The resulting binaries are self-contained
and can run directly on the host without GNAT or `libgnat` installed.

The modern `kingdom-logic` package uses `SPARK_Mode => On` with explicit
pre/postconditions checked at runtime by `-gnata`. The Docker toolchain does
not include `gnatprove`; the code is SPARK-oriented and runtime-contract
checked, not machine-proved.

## Using Docker (recommended)

GNAT is not required on the host. Build through the provided Docker image;
the resulting binaries are statically linked and run directly on the host:

```bash
make image      # build the kingdom-83-gnat image
make build      # build all three implementations
make test       # build and run unit and conformance tests in Docker
make run-83     # run the single-file Ada 83 version locally
make run-83-plus
make run-modern
make shell      # interactive shell with GNAT and GPRbuild
make clean      # remove local build output directories
```

You can also launch the built static binaries directly:

```bash
./kingdom_83/dest/kingdom
./kingdom_83_plus/dest/kingdom
./kingdom_modern/dest/kingdom-main
```

The image is based on `debian:trixie-slim` and installs `gnat` and
`gprbuild`. Build outputs are written to each project's `dest/` directory.

## Using GPRbuild directly

With GNAT and GPRbuild installed locally:

```bash
gprbuild -P kingdom_83/kingdom_83.gpr
gprbuild -P kingdom_83_plus/kingdom_83_plus.gpr
gprbuild -P kingdom_modern/kingdom_modern.gpr
```

Run the resulting binaries:

```bash
./kingdom_83/dest/kingdom
./kingdom_83_plus/dest/kingdom
./kingdom_modern/dest/kingdom-main
```

The single-file Ada 83 version can also be compiled manually:

```bash
cd kingdom_83/src
gnatmake -gnat83 kingdom.adb
```

## Tests

`make test` builds the three implementations and runs two kinds of Ada tests.

**Unit tests** check the public game-logic packages against fixed values from
the specification:

- `tests/kingdom_plus_tests.adb` exercises `Kingdom_Logic.Rules` (RNG
  sequence, feeding/starvation, impeachment boundary, land limits, seed
  consumption, rats, immigration, plague survivors/deaths, final metrics);
- `tests/kingdom_modern_tests.adb` exercises `Kingdom.Logic` operations and
  state transitions directly (price preparation, buy/sell, feeding, planting
  limits, impeachment boundary, plague, final metrics, year-10 completion).

**Scenario (conformance) tests** in `tests/conformance.adb` run each compiled
binary as an external process through `GNAT.Expect`, supply deterministic input
from `tests/fixtures/*.in` and check the transcript against golden
`tests/fixtures/*.out` files plus explicit assertions on statuses, prices,
events, final reports and ratings. Scenarios C01-C12 cover banner/instructions,
invalid input in every phase, EOF, numeric limits, land price/report, buy/sell
flow, planting limit, impeachment, four complete 10-year games (all four rating
branches), determinism, status invariants, large values and selling all land.

The single-file `kingdom_83` implementation is covered by the scenario/golden
tests; `kingdom_83_plus` and `kingdom_modern` are covered by both unit and
scenario tests. Expected values are stored in unit tests and fixtures rather
than computed by a copy of the game rules at test time.

```bash
make test
```
