# Hamurabi: BASIC reference and normalized specification

Status: **approved for the improved version** (task `kingdom-r11.1`).

This document records:

1. the rules and flow of the classic BASIC journal listing HAMURABI;
2. the ambiguities in that listing and the normalized interpretation chosen
   for the three independent Ada implementations.

The `kingdom_83`, `kingdom_83_plus`, and `kingdom_modern` implementations are
independent. Only this external contract, the documentation, and the external
tests are shared.

## 1. Reference source

Canonical listing:

- `HAMURABI` from *BASIC Computer Games: Microcomputer Edition*,
  David H. Ahl, Creative Computing Press, 1978;
- listing text: <https://raw.githubusercontent.com/philspil66/Hamurabi/main/hammurabi.bas>
  (verified against <https://programmingpraxis.com/2010/07/27/hamurabi-bas/2/>).

Different reprints contain minor differences (for example, `D<=A` versus
`D<A` in the planting check). For this document the listing at the link above
is treated as the base reference; differences are listed in section 4 and
resolved by the normalized rules.

The 1978 BASIC listing and the English interface texts taken from it are
treated as public domain under David H. Ahl's 15 June 2022 public-domain
dedication. See
[`NOTICE.md`](../NOTICE.md#hamurabi-provenance-and-licensing) for the
provenance evidence, attribution, and scope of this project decision. No
FOCAL source code or FOCAL-specific text is copied into this repository. The
three Ada implementations and this normalized specification are original work
released under the repository's MIT License.

## 2. Classic BASIC: constants and formulas

Notation: `P` is population, `A` is land (acres), `S` is grain (bushels),
`Z` is the year number, `D` is deaths from starvation in the year, `I` is
immigrants, `D1` is total starvation deaths, and `P1` is the average starvation
percentage.

| Quantity | BASIC value | Listing lines |
| --- | --- | --- |
| Starting population `P` | 95 (100 after the first immigrants in the report) | 100, 110 |
| Starting land `A` | 1000 acres | 100 |
| Starting grain `S` | 2800 bushels | 100 |
| Starting yield `Y` | 3 bushels/acre | 110 |
| Starting rats `E` | 200 bushels | 100 |
| First immigrants `I` | 5 | 110 |
| Term of office | 10 years (`Z` from 1 to 10, year-11 report) | 90, 270 |
| Land price | `17..26` bushels/acre | 310-312 |
| Consumption | 20 bushels per person per year | 540 |
| Seeding | 1 bushel per 2 acres (`INT(D/2)`) | 450, 510 |
| Planting limit | less than `10*P` acres per person | 455 |
| Harvest | `1..5` bushels/acre | 511, 515, 800-801 |
| Rats | roll 1..5; on even (`2` or `4`) they eat `INT(S/C)` | 521-525 |
| Immigration | `INT(C*(20*A+S)/P/100+1)`, `C=1..5` | 532-533, 800 |
| Plague | `Q=INT(10*(2*RND(1)-.3))`, when `Q<=0` | 540-542, 227-229 |
| Plague survivors | `P=INT(P/2)` | 228 |
| Starvation | `C=INT(Q/20)`, `D=P-C` when `P>=C` | 540-552 |
| Impeachment | `D > 0.45*P` (strictly) | 552, 560 |
| Average starvation percentage | `P1=((Z-1)*P1+D*100/P)/Z` | 553 |
| Land per person | `L=A/P` | 865 |
| Rating | `P1>33` or `L<7` -> 565; `P1>10` or `L<9` -> 940; `P1>3` or `L<10` -> 960; otherwise 900 | 880-896 |

### 2.1. Year flow in BASIC

1. At the start of the iteration `Z:=Z+1`; print the report: year, previous
   year's starvation, previous year's immigrants, then `P:=P+I`. If the
   plague triggered, `P=INT(P/2)`; print population, land, yield, rats, and
   grain.
2. If `Z=11`, jump to the final report without player choices.
3. The land price `Y=INT(10*RND)+17` is chosen and printed every year.
4. Land purchase. If more than zero acres are bought, the sale phase is
   skipped. Otherwise a sale is offered (in BASIC only strictly less than `A`
   may be sold).
5. Feeding: `Q` bushels are subtracted from `S`.
6. Planting: `D` acres, cost `INT(D/2)` bushels, checks for land, grain, and
   `D<10*P`.
7. Harvest and rats: a harvest roll `1..5`, a separate roll 1..5 for rats,
   then `S := S - E + D*Y`.
8. Immigration `I` is computed before subtracting starvation and before the
   next year's plague.
9. Starvation and impeachment: `C=INT(Q/20)`, `D=P-C`; if `D>0.45*P`, print
   the impeachment message and stop immediately (without a final report).
   Otherwise update `P1`, `P=C`, and `D1:=D1+D`.
10. At the end of the year the plague is rolled; it is applied at the start
    of the next report (including the year-11 report).
11. The final report prints `P1`, `D1`, `L=A/P`, the phrase about starting
    with 10 acres per person, the rating, and `SO LONG FOR NOW.`

## 3. Normalized specification for the improved version

The improved version keeps the balance and main rules of BASIC but removes
ambiguities, overflows, crashes, and obvious off-by-one errors. All three
implementations follow the rules below.

### 3.1. State and constants

| Parameter | Value |
| --- | --- |
| Term | 10 years |
| Starting population | 100 |
| Starting land | 1000 acres |
| Starting grain | 2800 bushels |
| Starting yield (for the first report) | 3 bushels/acre |
| Starting rats (for the first report) | 200 bushels |
| First report | `0` starved, `5` immigrants, population `100` |
| Consumption | 20 bushels per person per year |
| Seeding | 1 bushel per 2 acres, `Seed = Amount / 2` (integer division) |
| Maximum planting | `Amount <= 10 * Population` (inclusive) |
| Land price | integer `17..26`, chosen at the start of every year before purchase |
| Harvest | integer `1..5` bushels/acre |
| Rats | roll 1..5; on an even value they eat `Grain / Roll` (divisor 2 or 4) |
| Immigration | `1..5`; formula below |
| Plague | 15% chance; `Population / 2` survive (integer division) |
| Impeachment threshold | strictly `Starved > 45%` of the population at feeding time |
| Input | integer `0..1_000_000_000`; negative, non-numeric, or too-large values are rejected with a re-prompt |
| Resources | 64-bit integers, without narrow subtype limits |

### 3.2. Annual cycle

For each year `1..10`:

1. **Status report.** Print: year number, previous year's starvation and
   immigrants, current population, land, yield, rats, and grain. In the first
   year print the starting values from the table above.
2. **Land price.** Generate `17..26` and print
   `LAND IS TRADING AT <price> BUSHELS PER ACRE.` before purchase.
3. **Purchase.** `Amount` acres at the current price. If
   `Amount*Price > Grain`, print the insufficient-grain message and re-prompt.
   On success: `Land := Land + Amount`, `Grain := Grain - Amount*Price`.
4. **Sale.** If more than zero acres were bought, skip this phase (as in
   BASIC). Otherwise, if `Land=0`, skip the phase; otherwise ask for `0..Land`
   acres (selling all land is allowed). On success:
   `Land := Land - Amount`, `Grain := Grain + Amount*Price`.
5. **Feeding.** Accept `Amount` from `0` to `Grain` (overfeeding is allowed:
   excess grain is consumed). `Grain := Grain - Amount`;
   `Fed := Amount / 20`; `Starved := max(0, Population - Fed)`.
   Record `P_Ref := Population` at this point as the base for the impeachment
   threshold and the immigration formula.
6. **Planting.** Accept `Amount` when all conditions hold:
   `Amount <= Land`, `Amount / 2 <= Grain`, and `Amount <= 10*Population`.
   Otherwise print the corresponding message and re-prompt.
   `Grain := Grain - Amount/2`; draw `Yield` (1..5) and the rat roll (1..5).
   If the roll is even, `Rats_Ate := Grain / Roll` (2 or 4), otherwise 0.
   Then `Grain := Grain - Rats_Ate + Amount*Yield`.
   The yield and rat draws are also made when `Amount=0` (as in BASIC); rats
   may eat grain from the granary.
7. **Year events:**
   1. Impeachment check against population `P_Ref` (before immigration and
      plague): impeach if `100 * Starved > 45 * P_Ref` (exact integer
      comparison, without rounding `0.45`).
   2. On impeachment: record the year, `Total_Starved := Total_Starved +
      Starved`, and the yearly starvation percentage;
      `Population := max(0, P_Ref - Starved)`; print the impeachment message;
      finish the game without immigration or plague for that year; print the
      final report.
   3. Otherwise: record `Total_Starved`, the yearly starvation percentage,
      and `Years_Played`; `Population := P_Ref - Starved`.
   4. Immigration: `C` is a roll 1..5. If `P_Ref=0`, `Immigrants=0`;
      otherwise `Immigrants := (C * (20*Land + Grain)) / (100 * P_Ref) + 1`
      (integer division). `Population := Population + Immigrants`.
   5. Plague: 15% chance (roll 1..100 `<= 15`). When triggered:
      `Survivors := Population / 2`,
      `Plague_Deaths := Population - Survivors` (that is,
      `ceil(Population/2)` die), `Population := Survivors`; print
      `A HORRIBLE PLAGUE STRUCK!  <Plague_Deaths> PEOPLE DIED.` immediately
      when the event occurs.
   6. If the year was the tenth, finish the game (`Completed`); otherwise
      `Year := Year + 1`.
8. After year 10 completes or impeachment occurs, print the final report.

### 3.3. Final report and rating

- Yearly starvation percentage: `floor(100 * Starved / P_Ref)` (0 when
  `P_Ref=0`). The average percentage `Avg_Starved` is the integer average of
  those percentages over all played years, including the impeachment year:
  `floor(Sum_Percent / Years_Played)`.
- `Total_Starved` includes starvation in all played years, including the
  impeachment year.
- `Acres_Per_Person := Land / Population` (integer division); when
  `Population=0` use 0.
- The report prints:
  - `IN YOUR <Years_Played>-YEAR TERM OF OFFICE, <Avg_Starved> PERCENT OF THE`
    `POPULATION STARVED PER YEAR ON THE AVERAGE, I.E. A TOTAL OF`
    `<Total_Starved> PEOPLE DIED!!`
  - `YOU STARTED WITH 10 ACRES PER PERSON AND ENDED WITH`
    `<Acres_Per_Person> ACRES PER PERSON.`
  - on normal completion of 10 years, the rating:
    - `Avg_Starved > 33` or `Acres_Per_Person < 7` -> rating 565
      (national fink / impeachment);
    - otherwise `Avg_Starved > 10` or `Acres_Per_Person < 9` -> rating 940
      (Nero and Ivan the Terrible);
    - otherwise `Avg_Starved > 3` or `Acres_Per_Person < 10` -> rating 960
      (somewhat better);
    - otherwise rating 900 (fantastic rule);
  - `SO LONG FOR NOW.`
- On impeachment the impeachment message has already been printed by the year
  events; the final report prints the summary and `SO LONG FOR NOW.` without
  duplicating the rating.

### 3.4. Input, errors, and termination

- Input is read as a whole line and parsed into a wide integer.
- Accepted number range: `0..1_000_000_000`.
- Negative number: `HAMURABI:  THAT NUMBER CANNOT BE NEGATIVE.  TRY AGAIN.`
  and re-prompt without changing state.
- Non-numeric string, empty line, parser overflow, or number greater than
  `1_000_000_000`: `HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.`
  and re-prompt.
- A violation of game constraints produces a clear message (`THINK AGAIN...`)
  and re-prompts without changing state.
- `EOF` at any point (including at the instructions question) prints
  `HAMURABI:  END OF INPUT.  GOODBYE.` and exits cleanly, without an
  unhandled exception.
- Wide intermediate calculations and checks before state changes prevent
  `Constraint_Error` and overflows.

### 3.5. Texts and flow

- Banner:
  `HAMURABI`, `CREATIVE COMPUTING  MORRISTOWN, NEW JERSEY`,
  `TRY YOUR HAND AT GOVERNING ANCIENT SUMERIA`,
  `FOR A TEN-YEAR TERM OF OFFICE.`
- Before the first year, all three versions identically offer optional
  instructions:
  `WISH TO READ THE INSTRUCTIONS? (Y/N) `. Answer `Y`/`YES` shows the
  instructions, `N`/`NO` skips them; any other answer repeats the question.
  This is a deliberate improvement over the BASIC listing (which has no such
  question), identical in all implementations.
- Main prompts and messages:
  - `HOW MANY ACRES DO YOU WISH TO BUY? `
  - `HOW MANY ACRES DO YOU WISH TO SELL? `
  - `HOW MANY BUSHELS DO YOU WISH TO FEED YOUR PEOPLE? `
  - `HOW MANY ACRES DO YOU WISH TO PLANT WITH SEED? `
  - `LAND IS TRADING AT <price> BUSHELS PER ACRE.`
  - `HAMURABI:  THINK AGAIN.  YOU HAVE ONLY <n> BUSHELS OF GRAIN.`
  - `HAMURABI:  THINK AGAIN.  YOU OWN ONLY <n> ACRES.`
  - `HAMURABI:  BUT YOU HAVE ONLY <n> PEOPLE TO TEND THE FIELDS!`
- Numbers are formatted without extra spaces (`'Image` with a leading space
  must be trimmed or replaced by `Integer_Text_IO.Put(..., Width=>0)`).
- BASIC's sound beeps (`CHR$(7)`) are not reproduced: this is a deliberate
  deviation for non-interactive tests and modern terminals.
- The improved version does not print a year-11 report: after the year-10
  events it prints the final report directly.

### 3.6. Random number generator

For reproducibility and identical behavior across all implementations, use a
deterministic Park-Miller generator (full-period LCG):

- modulus `M = 2_147_483_647` (Mersenne prime);
- multiplier `A = 16_807` (primitive root modulo `M`, period
  `M-1 = 2_147_483_646`);
- initial seed `Seed_0 = 12_345`, reset when the game is initialized;
- step: `Seed := (16_807 * Seed) mod M` (product computed in a 64-bit
  integer, no overflow);
- choice from inclusive range `Low..High`:
  `Low + (Seed * (High - Low + 1)) / M` (integer division).
- All random values in the game: land price `17..26`, yield `1..5`, rat roll
  `1..5`, immigration `1..5`, plague `Random_Range(1,100) <= 15`.

No additional CLI/env seed is required: the sequence is fully reproducible
and tests rely on invariants and/or this contract.

### 3.7. Numeric bounds

- Internal calculations and state use 64-bit signed integers (`Long_Integer`
  in GNAT x86_64; `kingdom_modern` may use an equivalent wide type).
- User input is bounded by `1_000_000_000`; game values over 10 years fit
  safely in 64-bit integers.
- Before multiplication/addition that affects state, validate the operation
  (for example, `Amount * Price <= Grain`) or use a sufficiently wide
  intermediate type.

## 4. BASIC ambiguities and chosen interpretations

| # | BASIC location | BASIC behavior | Chosen improved-version interpretation |
| --- | --- | --- | --- |
| 1 | Plague | comment says "15%", formula gives about 20% | exactly 15% (`Random_Range(1,100) <= 15`) |
| 2 | Plague survivors | `INT(P/2)`, with an odd population the majority dies | `Survivors = P/2` (floor), `Plague_Deaths = P - Survivors` (ceil), exact count in the message |
| 3 | Starvation comparison base | `D>0.45*P`, where `P` is population before plague/immigration | same base `P_Ref` as at feeding time; exact comparison `100*Starved > 45*P_Ref` |
| 4 | Event order | immigration computed before starvation, plague applied in the next report | impeachment check -> record starvation -> immigration (by `P_Ref`) -> plague at the end of the same year |
| 5 | Land price | chosen and printed every year before purchase | same, including the first year; not fixed at 19 |
| 6 | 10-acre limit | `D<10*P` (maximum `10*P-1`) | `Amount <= 10*P` (inclusive) |
| 7 | Purchase+sale | buying >0 skips the sale; cannot sell all land | buying >0 skips the sale; selling allows `0..Land` inclusively; when `Land=0` the phase is skipped |
| 8 | Negative input | ends the game | rejected with a message and re-prompted |
| 9 | Non-numeric input/EOF | crashes or unspecified | rejected and re-prompted; EOF exits cleanly |
| 10 | Immigration | `INT(C*(20*A+S)/P/100+1)` | `(C*(20*Land+Grain))/(100*P_Ref)+1`; 0 when `P_Ref=0` |
| 11 | Rats | 40%, eat `INT(S/C)` when `C=2` or `4` | 40% (roll 1..5, even), `Grain/Roll` after seeding; the roll is also made when `Amount=0` |
| 12 | Final report | no report on impeachment; `D1`/`P1` exclude the impeachment year | report in both outcomes; `Total_Starved` and average percentage include the impeachment year |
| 13 | Acres per person | `L=A/P` (real division) | `Land / Population` integer division; 0 when population is 0 |
| 14 | Rating | 4 levels, phrase with `RND` | same 4 levels based on integer `Avg_Starved` and `L`; no random phrase |
| 15 | Instructions | listing has no Y/N question | optional instructions with the same question in all three versions |
| 16 | Sound, year-11 report | 10 beeps, year-11 report | no beeps; no year-11 report, final report directly |
| 17 | Plague message | printed in the next year's report | printed immediately when the event triggers |
| 18 | RNG | depends on the BASIC interpreter | fixed Park-Miller with seed 12345 (section 3.6) |

## 5. Task references

- `kingdom-r11.2` — implementation gap matrix against this document
  (`docs/hamurabi-matrix.md`).
- `kingdom-r11.3` — conformance scenarios implemented by
  `tests/conformance.adb` with fixtures in `tests/fixtures/`.
- `kingdom-3y7.*`, `kingdom-68j.*`, `kingdom-aoj.*` — fixes to the three
  independent implementations according to this specification.
- `kingdom-byw.*` — tests, Makefile, README, and compiler flags.
