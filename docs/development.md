# Development guide

This document contains the build, project structure, static linking, and test
details for the three independent Hamurabi implementations, the separate 1998
Kingdom of Euphoria implementation, and the separate 1984 Kingdom of Euphoria
BASIC variant implementation.

## Project structure

```text
kingdom_83/
  kingdom_83.gpr
  src/kingdom.adb             -- single-file Ada 83 Hamurabi game (unit Kingdom)

kingdom_83_plus/
  kingdom_83_plus.gpr
  src/kingdom.adb             -- main interaction loop
  src/kingdom_logic.ads/.adb  -- game state, rules, input, events and texts

kingdom_modern/
  kingdom_modern.gpr
  src/kingdom.ads             -- root package
  src/kingdom-logic.ads/.adb  -- SPARK-oriented Hamurabi logic (no I/O)
  src/kingdom-main.adb        -- Ada 2022 main program and I/O

euforia/
  euforia.gpr
  src/euforia.ads             -- root package
  src/euforia-rng.ads/.adb    -- deterministic Park-Miller RNG
  src/euforia-logic.ads/.adb  -- SPARK-oriented Euphoria logic (no I/O)
  src/euforia-main.adb        -- Ada 2022 CLI, menus, reports and I/O
  tests/
    euforia_tests.adb         -- unit tests for Euphoria.RNG and Euphoria.Logic
    unit_euforia.gpr
    conformance_euforia.adb/.gpr -- black-box Euphoria scenario runner
    fixtures/                 -- golden .in/.out scenario transcripts

euforia_1984/
  euforia_1984.gpr
  src/euforia_1984.ads        -- root package
  src/euforia_1984-rng.ads/.adb   -- deterministic Park-Miller RNG
  src/euforia_1984-logic.ads/.adb -- SPARK-oriented Kingdom 1984 logic (no I/O)
  src/euforia_1984-main.adb   -- Ada 2022 CLI, menus, reports and I/O
  tests/
    euforia_1984_tests.adb    -- unit tests for Euforia_1984.RNG and Logic
    unit_euforia_1984.gpr
    conformance_euforia_1984.adb/.gpr -- black-box Kingdom 1984 scenario runner
    fixtures/                 -- golden .in/.out scenario transcripts

docs/
  hamurabi-basic.md           -- normalized Hamurabi specification and BASIC reference
  hamurabi-matrix.md          -- Hamurabi implementation gap matrix and post-fix status
  euforia.md                  -- normalized 1998 Kingdom of Euphoria specification
  euforia-history.md          -- historical variants and provenance notes
  euforia-1984.md             -- normalized 1984 D3-28 BASIC specification
  development.md              -- this guide

tests/
  conformance.adb/.gpr        -- Hamurabi black-box scenario runner (C01-C12)
  kingdom_plus_tests.adb      -- unit tests for Kingdom_Logic.Rules
  kingdom_modern_tests.adb    -- unit tests for Kingdom.Logic
  unit_plus.gpr/unit_modern.gpr
  fixtures/                   -- Hamurabi golden .in/.out scenarios
Dockerfile                    -- Debian + GNAT + GPRbuild
Makefile                      -- image/build/run/test/shell/clean targets
```

## Compiler flags and SPARK

- Ada 83 Hamurabi implementations: `-gnat83 -gnatwa -O2`;
- Ada 2022 Hamurabi and Euphoria implementations: `-gnat2022 -gnatwa -gnata -O2`.

All five GPR projects statically link their executables using `-static` in the
`Binder` and `Linker` packages. The resulting binaries are self-contained and
can run directly on the host without GNAT or `libgnat` installed.

The modern `kingdom-logic` package, the Euphoria `Euforia.RNG` and
`Euforia.Logic` packages, and the Kingdom 1984 `Euforia_1984.RNG` and
`Euforia_1984.Logic` packages use `SPARK_Mode => On` with explicit
pre/postconditions checked at runtime by `-gnata`. The Docker toolchain does
not include `gnatprove`; the code is SPARK-oriented and runtime-contract
checked, not machine-proved.

## Using Docker (recommended)

GNAT is not required on the host. Build through the provided Docker image;
the resulting binaries are statically linked and run directly on the host:

```bash
make image      # build the kingdom-83-gnat image
make build      # build all five implementations
make test       # build and run unit and conformance tests in Docker
make run-83     # run the single-file Ada 83 Hamurabi version locally
make run-83-plus
make run-modern
make run-euforia
make run-euforia-1984
make shell      # interactive shell with GNAT and GPRbuild
make clean      # remove local build output directories
```

You can also launch the built static binaries directly:

```bash
./kingdom_83/dest/kingdom
./kingdom_83_plus/dest/kingdom
./kingdom_modern/dest/kingdom-main
./euforia/dest/euforia-main
./euforia_1984/dest/euforia-1984
```

Both Euphoria programs choose a random seed for each new game by default. Use
`--seed N` with an integer `N` in `1..2147483646` to reproduce a game or to
debug a particular sequence. For example:
`./euforia_1984/dest/euforia-1984 --seed N`. The conformance tests for both
implementations always use seed `12345`.

The image is based on `debian:trixie-slim` and installs `gnat` and
`gprbuild`. Build outputs are written to each project's `dest/` directory.

## Using GPRbuild directly

With GNAT and GPRbuild installed locally:

```bash
gprbuild -P kingdom_83/kingdom_83.gpr
gprbuild -P kingdom_83_plus/kingdom_83_plus.gpr
gprbuild -P kingdom_modern/kingdom_modern.gpr
gprbuild -P euforia/euforia.gpr
gprbuild -P euforia_1984/euforia_1984.gpr
```

Run the resulting binaries:

```bash
./kingdom_83/dest/kingdom
./kingdom_83_plus/dest/kingdom
./kingdom_modern/dest/kingdom-main
./euforia/dest/euforia-main
./euforia_1984/dest/euforia-1984
```

The single-file Ada 83 version can also be compiled manually:

```bash
cd kingdom_83/src
gnatmake -gnat83 kingdom.adb
```

## Tests

`make test` builds all five implementations and runs unit and conformance
tests.

**Hamurabi unit tests** check the public game-logic packages against fixed
values from the specification:

- `tests/kingdom_plus_tests.adb` exercises `Kingdom_Logic.Rules` (RNG
  sequence, feeding/starvation, impeachment boundary, land limits, seed
  consumption, rats, immigration, plague survivors/deaths, final metrics);
- `tests/kingdom_modern_tests.adb` exercises `Kingdom.Logic` operations and
  state transitions directly (price preparation, buy/sell, feeding, planting
  limits, impeachment boundary, plague, final metrics, year-10 completion).

**Hamurabi scenario (conformance) tests** in `tests/conformance.adb` run each
compiled binary as an external process through `GNAT.Expect`, supply
deterministic input from `tests/fixtures/*.in` and check the transcript
against golden `tests/fixtures/*.out` files plus explicit assertions on
statuses, prices, events, final reports and ratings. Scenarios C01-C12 cover
banner/instructions, invalid input in every phase, EOF, numeric limits, land
price/report, buy/sell flow, planting limit, impeachment, four complete 10-year
games (all four rating branches), determinism, status invariants, large values
and selling all land. The single-file `kingdom_83` implementation is covered by
these scenario/golden tests; `kingdom_83_plus` and `kingdom_modern` are covered
by both unit and scenario tests.

**Euphoria unit tests** in `euforia/tests/euforia_tests.adb` exercise
`Euforia.RNG` and `Euforia.Logic` against fixed values from `docs/euforia.md`:
RNG determinism, initial state and prices, exchange buy/sell validation,
grain allocation, feeding boundaries and revolution, annual economy events
(harvest, rats, flight, births, salary, desertion, theft), vizier recovery,
caravans and bandits, temple donations, war, royal events, illness and shaman
branches, endings, scoring and all rating bands. The 13 tests use seed `12345`
and assert fixed expected values rather than recomputing the rules.

**Euphoria scenario (conformance) tests** in
`euforia/tests/conformance_euforia.adb` run `euforia/dest/euforia-main
--seed 12345` as an external process with inputs from
`euforia/tests/fixtures/*.in`, compare transcripts with golden
`euforia/tests/fixtures/*.out` files, and assert key values. The 10 scenarios
cover help/exit, invalid input, EOF handling, exchange trading, feeding
boundaries, caravans, temple and ball, marriage/queen/illness/death, a complete
50-year game, and determinism/seed handling.

**Kingdom 1984 unit tests** in `euforia_1984/tests/euforia_1984_tests.adb`
exercise `Euforia_1984.RNG` and `Euforia_1984.Logic` against fixed values from
`docs/euforia-1984.md`: RNG determinism, initial state and land price, land
purchase/sale prices and limits, sowing and food allocation, feeding and
famine unrest, harvest/locust/rats, epidemics/births/old age, war threat,
peace, victory, defeat, mercenary payment/robbery and mobilization, and
unrest/rating/endings plus year reset. The 8 tests use seed `12345` and assert
fixed expected values rather than recomputing the rules.

**Kingdom 1984 scenario (conformance) tests** in
`euforia_1984/tests/conformance_euforia_1984.adb` run
`euforia_1984/dest/euforia-1984 --seed 12345` as an external process with
inputs from `euforia_1984/tests/fixtures/*.in`, compare transcripts with golden
`euforia_1984/tests/fixtures/*.out` files, and assert key values. The 9
scenarios cover help/exit, EOF handling, invalid menu/land/seed/food/yes-no
input, famine and emigration, multi-year normal play with rats, epidemics and
war, land market buying/selling, a long locust sequence with war defeat and
execution, determinism, and invalid `--seed` handling.

Expected values are stored in unit tests and fixtures rather than computed by a
copy of the game rules at test time.

```bash
make test
```
