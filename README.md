# Kingdom / Hamurabi — Ada Implementations

Three independent Ada implementations of the classic Sumerian city-state
management game **Hamurabi** (also known as **Kingdom**):

- `kingdom_83` — a single-file Ada 83 implementation;
- `kingdom_83_plus` — a modular Ada 83 implementation;
- `kingdom_modern` — an Ada 2022 implementation with SPARK-oriented contracts.

All three implement the same normalized "improved" rules derived from the
classic BASIC Hamurabi listing. They are separate codebases: there is no shared
Ada game core, only a common external behaviour and specification.

## Quick start

Build and run through Docker (GNAT is not required on the host):

```bash
make image      # build the kingdom-83-gnat image
make build      # build all three implementations
make test       # build and run unit and conformance tests in Docker
make run-83     # run the single-file Ada 83 version
make run-83-plus
make run-modern
```

The resulting binaries are statically linked and can be run directly on the
host:

```bash
./kingdom_83/dest/kingdom
./kingdom_83_plus/dest/kingdom
./kingdom_modern/dest/kingdom-main
```

See [`docs/development.md`](docs/development.md) for the project structure,
compiler flags, static linking, direct GPRbuild usage, and test details.

## Documentation

- [`docs/hamurabi-basic.md`](docs/hamurabi-basic.md) — the classic BASIC
  reference, the normalized improved rules, formulas, event order, constants,
  input handling, output texts and the deterministic RNG contract.
- [`docs/hamurabi-matrix.md`](docs/hamurabi-matrix.md) — the audit matrix of
  how the original three implementations differed from the reference, with the
  task covering each item and the post-fix status.
- [`docs/development.md`](docs/development.md) — build instructions, project
  layout, static binaries, and the test suite.

## License

This project is released under the MIT License; see [LICENSE](LICENSE).

## Historical context

*Hamurabi* began as a FOCAL game by Doug Dyment in 1968 and was later
popularized in BASIC by David H. Ahl in *BASIC Computer Games* (1978). The
CP/M title *Kingdom* is another name for the same game. The specification in
`docs/hamurabi-basic.md` records the classic BASIC listing used as the
reference for the normalized rules.
