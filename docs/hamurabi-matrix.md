# Implementation conformance gap matrix

Status: **compiled from the pre-fix audit** (`kingdom-r11.2`).
Normalized rules and chosen interpretations are in
[docs/hamurabi-basic.md](hamurabi-basic.md). The columns describe the original
behavior; after completing the tasks the implementations follow the
specification (summary in the "Post-fix status" section).

Legend: `83` — `kingdom_83/src/kingdom_original.adb`;
`plus` — `kingdom_83_plus/src/kingdom_logic.adb` + `kingdom.adb`;
`modern` — `kingdom_modern/src/kingdom-logic.adb` + `kingdom-logic.ads` +
`kingdom-main.adb`.

| # | Item | Improved specification requirement | 83 (original) | plus (original) | modern (original) | Task |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Land price: timing and display | 17..26 at the start of every year, printed before purchase | generated 17..26 and printed in `Buy_Land`; `Random_Range` is biased | same; seed reset in `Initialize` | starts at 19, no display, updated only at year end; first year always 19 | `kingdom-aoj.4` |
| 2 | 10-acre-per-person limit | `Amount <= 10*Population` inclusive | `Amount/10 > Population` allows up to `10P+9` | same | `Amount/10 <= Population` allows up to `10P+9` | `kingdom-3y7.4`, `kingdom-68j.5`, `kingdom-aoj.3` |
| 3 | Starvation comparison base for 45% | `100*Starved > 45*P_Ref`, where `P_Ref` is population at feeding time, before plague/immigration | `Starved` computed before plague, compared with `People(Float(P_after_plague)*0.45)`; wrong base, threshold rounded down | same | `Float(Starved) > Float(P_after_plague)*0.45`; wrong base | `kingdom-3y7.5`, `kingdom-68j.6`, `kingdom-aoj.5` |
| 4 | Year event order | impeachment check -> record starvation -> immigration by `P_Ref` -> plague at year end | in `Process_Events`: plague -> starvation check -> subtraction -> immigration | same in `Process_Year` | same in `Process_Yearly_Events`; price also updated there | `kingdom-3y7.5`, `kingdom-68j.6`, `kingdom-aoj.5` |
| 5 | Plague: chance, survivors, message | 15%; `P/2` survive (floor), `ceil(P/2)` die; message immediately with exact count | 15%; survivors `P - P/2 = ceil(P/2)`; message in the next report | same | 15%; survivors `ceil(P/2)`; message in the next report | `kingdom-3y7.5`, `kingdom-68j.6`, `kingdom-aoj.5` |
| 6 | Rats | roll 1..5, on even (40%) eat `Grain/Roll` (divisor 2 or 4) | 20% (`Random < 0.2`), divisor 2..5 | 20%, divisor 2..5 | 20%, divisor `mod 4 + 2` (2..5) | `kingdom-3y7.5`, `kingdom-68j.6`, `kingdom-aoj.5` |
| 7 | Harvest | 1..5, including when planting 0 | 1..5; biased `Random_Range` | 1..5; biased `Random_Range` | `mod 5 + 1` (modulo bias) | `kingdom-3y7.6`, `kingdom-68j.7`, `kingdom-aoj.8` |
| 8 | Immigration | `C=1..5`; `(C*(20*Land+Grain))/(100*P_Ref)+1`; 0 when `P_Ref=0` | `C*(20A+S)/(100P+1)` without `+1`, `P` after starvation | same | same, `P` after starvation; `mod` bias | `kingdom-3y7.5`, `kingdom-68j.6`, `kingdom-aoj.5` |
| 9 | Buy/sell flow | buying >0 skips sale; when `Land=0` sale is skipped; selling allows `0..Land` | always asks for sale (except `Land=0`), can buy and sell in one year | same | same | `kingdom-3y7.7`, `kingdom-68j.8`, `kingdom-aoj.9` |
| 10 | Overfeeding | `Amount` up to `Grain`, excess consumed, `Starved=0` | checks `Starved<0` after subtraction in `Integer`, works | negative `Amount` not checked; `State.Starved := Population - Amount/20` raises `Constraint_Error` on overfeeding before checking `<0` | negative checked in main, `Amount` converted to narrow `Bushel_Count` without validation | `kingdom-68j.1` (plus), `kingdom-3y7.2`, `kingdom-68j.3`, `kingdom-aoj.2` |
| 11 | Normalizing negative input | reject with a message and re-prompt | `<0` checks in buy/sell/plant are unreachable due to subtype `0..1e6` (`Constraint_Error`/`Data_Error`) | buy/sell/plant have no `<0` checks; `Feed_People` has none | main checks exist, but `Integer -> Land_Area`/`Bushel_Count` conversion can fail before the check | `kingdom-3y7.1`, `kingdom-68j.2`, `kingdom-aoj.1` |
| 12 | Non-numeric input, empty line, >1e6, huge numbers | reject with a message and re-prompt; do not crash | `Acre_IO.Get`/`Bush_IO.Get` into narrow types -> `Data_Error`/`Constraint_Error`; outer `when others` ends the game | same; outer `when others` masks errors | `Get_Amount` reads `Integer`, then `Land_Area(Amount)` >1e6 -> `Constraint_Error` bypasses `Input_Error`; `Feed` reads `Long_Integer` and narrows without validation | `kingdom-3y7.1`, `kingdom-68j.2`, `kingdom-aoj.1` |
| 13 | EOF | clean message and exit | `Get` at EOF raises `End_Error`, caught by `when others` as "unexpected error" | same | `Skip_Line` in the handler can itself raise `End_Error`; outer `when others` | `kingdom-3y7.1`, `kingdom-68j.2`, `kingdom-aoj.1` |
| 14 | Numeric bounds and overflows | wide 64-bit calculations, checks before assignment | `Bushels -1e6..1e6`, `Acres/People 0..1e6`; price, sale, feeding, harvest, immigration can exceed subtype | same, including `People(Imm)` before checking `<0` | `Bushel_Count -1e8..1e8`, `Land_Area/People_Count 0..1e6`; overflows in purchase/sale/harvest/immigration | `kingdom-3y7.2`, `kingdom-68j.3`, `kingdom-aoj.2` |
| 15 | 10-year completion | explicit outcome; final report after year 10 | after year 10 `Year=11`, report printed | same, report based on `Year=11` | same, report based on `Year=11` | `kingdom-3y7.3`, `kingdom-68j.4`, `kingdom-aoj.6` |
| 16 | Impeachment | message and final report; `Total_Starved` includes the last year | `Year:=11` in the event, then the loop sets `Year:=12`; no final report at all | report printed (based on `Year=11`), but `Total_Starved` excludes the last year | report printed (based on `Year=11`), but `Total_Starved` excludes the last year | `kingdom-3y7.3`, `kingdom-68j.4`, `kingdom-aoj.6` |
| 17 | Acres per person | `Land/Population`, 0 when population is 0 | prints total `Land` | prints total `Land` | prints total `Land` | `kingdom-3y7.3`, `kingdom-68j.4`, `kingdom-aoj.6` |
| 18 | Final report: P1, D1, starting phrase, rating | average starvation percentage, `Total_Starved`, `YOU STARTED WITH 10...`, rating 900/940/960/565 | no `P1`, rating, starting phrase, or rating texts | no | no | `kingdom-3y7.3`, `kingdom-68j.4`, `kingdom-aoj.6` |
| 19 | Status report and formatting | unified lines, no double spaces | includes a plague line, base texts | includes a plague line, base texts | `'Image` leading spaces cause double spaces in lines | `kingdom-3y7.7`, `kingdom-68j.8`, `kingdom-aoj.9` |
| 20 | Startup instructions | identical optional Y/N question | has its own question and instructions, but `PRESS ENTER` | absent | absent | `kingdom-3y7.7`, `kingdom-68j.8`, `kingdom-aoj.9` |
| 21 | RNG | Park-Miller 16807/2147483647, seed 12345, overflow-free, fixed reset | LCG 32768/11035/12345: period 16384, dead `if Seed<0`, assumes 32-bit | same | unused `Random_Land`/`Random_Bushel`/`Bush_Gen`/`Land_Gen`, reset without fixed seed, `mod` bias | `kingdom-3y7.6`, `kingdom-68j.7`, `kingdom-aoj.8` |
| 22 | Modern SPARK/contracts | meaningful Pre/Post, no tautologies, `-gnata`, valid SPARK claim | — | — | `pragma Pure` with impure children; `SPARK_Mode=>On`; `Post ... or else True`; `Feed_People` Pre allows `<0`; no `-gnata` | `kingdom-aoj.7` |
| 23 | Magic numbers, dead code | named constants, no dead branches | numbers in code, `if Year<=10`, filename `kingdom_original.adb` mismatches unit `Kingdom` | numbers in code, dead `Starved<0`, `Immigrants<0` | numbers in code, dead checks, extra conditions | `kingdom-3y7.8`, `kingdom-68j.9`, `kingdom-aoj.10` |
| 24 | Build | `-O2`, no warnings | `-gnat83 -gnatwa`, no `-O2` | same | `-gnat2022 -gnatwa`, no `-O2` or `-gnata` | `kingdom-byw.5` |
| 25 | Tests and CI | `make test`, conformance, CI | none | none | none | `kingdom-byw.1`, `kingdom-byw.2`, `kingdom-byw.3` |
| 26 | Documentation | README reflects three independent implementations, specification, Docker, tests, CI | README outdated and mixes versions | — | — | `kingdom-byw.4` |

## New differences found during review

In addition to the original audit, the following were recorded:

1. **The 45% threshold in 83/plus is rounded down**
   (`People(Float(P)*0.45)`) — included in the year-event tasks
   (`kingdom-3y7.5`, `kingdom-68j.6`).
2. **Plague in Ada leaves `ceil(P/2)` instead of `floor(P/2)`** (fewer than
   half die for an odd population) — included in the same tasks.
3. **The plague message is printed in the next report**, while the improved
   version prints it immediately — included in the event and text tasks.
4. **`kingdom_83_plus` does not check negative input in buy/sell/plant** —
   reflected in `kingdom-68j.2` (previously the focus was on `Feed_People`).
5. **`kingdom_modern` does not reset the seed reproducibly** — reflected in
   `kingdom-aoj.8`.

All new items are covered by existing tasks; no additional issues are needed.

## Post-fix status

All 26 matrix items are implemented in the three independent versions:

- `kingdom_83`: single file `src/kingdom.adb` (old `kingdom_original.adb`
  removed), `-gnat83 -gnatwa -O2`;
- `kingdom_83_plus`: `src/kingdom_logic.ads/.adb` + `src/kingdom.adb`,
  `-gnat83 -gnatwa -O2`;
- `kingdom_modern`: `src/kingdom-logic.ads/.adb` + `src/kingdom-main.adb`,
  SPARK-oriented contracts with `-gnata`, `-gnat2022 -gnatwa -O2`;
- shared external layer: `tests/conformance.adb` + golden fixtures in
  `tests/fixtures/`, unit tests `tests/kingdom_plus_tests.adb` and
  `tests/kingdom_modern_tests.adb`, `make test`, Docker image with
  GNAT/GPRbuild; scenarios C01-C12 and unit tests pass for all three versions.

The matrix above is retained as a historical record of the pre-fix audit.
