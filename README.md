# Kingdom / Hamurabi — Ada Implementations

Three independent Ada implementations of the classic Sumerian city-state
management game **Hamurabi** (also known as **Kingdom**):

- `kingdom_83` — a single-file Ada 83 implementation;
- `kingdom_83_plus` — a modular Ada 83 implementation;
- `kingdom_modern` — an Ada 2022 implementation with SPARK-oriented contracts.

All three implement the same normalized "improved" rules derived from the
classic BASIC Hamurabi listing. They are separate codebases: there is no shared
Ada game core, only a common external behaviour and specification.

## Game rules and specification

- [`docs/hamurabi-basic.md`](docs/hamurabi-basic.md) — the classic BASIC
  reference, the normalized improved rules, formulas, event order, constants,
  input handling, output texts and the deterministic RNG contract.
- [`docs/hamurabi-matrix.md`](docs/hamurabi-matrix.md) — the audit matrix of
  how the original three implementations differed from the reference, with the
  task covering each item and the post-fix status.

Key rules of the improved version:

- a ten-year term; start with 100 people, 1000 acres, 2800 bushels of grain;
- land costs 17–26 bushels per acre and is priced and shown every year before
  buying; buying land skips the sale phase for that year;
- 20 bushels feed one person; up to 10 acres per person may be planted, using
  one bushel per two acres; harvest yield is 1–5 bushels per acre;
- rats, immigration and a 15% plague chance are resolved deterministically
  using the documented Park–Miller LCG (seed 12345);
- more than 45% starvation in a year causes impeachment; the final report
  includes average starvation, total deaths, acres per person and a rating;
- input is line-based: negative, non-numeric, empty and out-of-range values
  are rejected with a message and re-prompted; EOF exits cleanly with a
  goodbye message.

The improved version intentionally fixes crashes, overflows, off-by-one
limits and inconsistent texts of the original implementations. It is not a
byte-for-byte replica of the BASIC program (for example, there are no beeps
and no year-11 status report).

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

docs/                         -- specification and audit matrix
tests/
  conformance.adb/.gpr        -- black-box scenario runner (C01–C12)
  kingdom_plus_tests.adb      -- unit tests for Kingdom_Logic.Rules
  kingdom_modern_tests.adb    -- unit tests for Kingdom.Logic
  unit_plus.gpr/unit_modern.gpr
  fixtures/                   -- golden .in/.out full-game and large-value scenarios
Dockerfile                    -- Debian + GNAT + GPRbuild
Makefile                      -- image/build/run/test/shell/clean targets
```

Compiler flags:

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
events, final reports and ratings. Scenarios C01–C12 cover banner/instructions,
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

## Historical context

*Hamurabi* began as a FOCAL game by Doug Dyment in 1968 and was later
popularized in BASIC by David H. Ahl in *BASIC Computer Games* (1978). The
CP/M title *Kingdom* is another name for the same game. The specification in
`docs/hamurabi-basic.md` records the classic BASIC listing used as the
reference for the normalized rules.
