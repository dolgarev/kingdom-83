# Kingdom of Euphoria: normalized 1984 BASIC specification

Status: **approved specification** (task `kingdom-twg.1`).

This document is the authoritative English specification for the separate
`euforia_1984` Ada 2022 implementation of the 1984 BASIC variant of
**Kingdom of Euphoria**. It preserves the rules and event order of the
listing while making edge cases, input handling, and arithmetic explicit.

## 1. Reference source and provenance

- Source: a BASIC listing titled *Kingdom*, written for the D3-28 computer
  with a 15IE-00-013 display.
- Date in the listing: `4.09.1984` (4 September 1984).
- Copy: a PDF supplied by the project owner, containing the listing in
  Russian and a byte-table appendix.
- The PDF license and permission status have not been verified.

The Ada implementation is independent. No BASIC listing text, Russian
interface text, or byte-table content is copied into this repository. All
source code, documentation, tests, and user-facing text are original English.
See [`euforia-history.md`](euforia-history.md) and [`NOTICE.md`](../NOTICE.md)
for repository-level provenance.

## 2. Constants and state

| Item | Value |
| --- | --- |
| Initial population | 100 |
| Initial land | 1,500 acres |
| Initial grain | 5,000 bushels |
| Initial unrest | 0 |
| Initial year | 1 |
| Land price | 23..30 bushels per acre |
| Food consumption | 40 bushels per person per year |
| Seeding rate | 1 bushel per seeded acre |
| Maximum seeded area | 10 acres per person |
| Normal harvest yield | 5..8 bushels per acre |
| Locust harvest adjustment | `floor(yield / 2) - 1` bushels per acre |
| Rat event chance | 25% |
| War threat cap | 60% |
| Black death chance | 4% |
| Cholera chance | 20% |
| Deposition threshold | unrest >= 85 |
| Execution threshold | unrest >= 100 |
| Emigration threshold | population <= 1 |
| Resource cap | 100,000,000 for population, land, and grain |
| Mercenary input cap | 100,000,000 |

The player owns only population, land, and grain; there is no money, gold,
exchange market, temple, marriage, royal event, illness, caravan, or fixed
game term. Game years continue until an ending or end-of-input.

### 2.1. Arithmetic and deterministic random numbers

All game state and intermediate calculations use signed 64-bit integers.
All fractions use floor division toward zero (values are nonnegative unless
an explicit signed ledger field is stored); no floating-point values affect
game logic. Gains that would exceed `Max_Resource` are clamped to it.

Randomness uses the Park-Miller generator with modulus
`M = 2,147,483,647`, multiplier `A = 16,807`, and valid seeds
`1..M-1`.

- `Draw(Limit)` returns an unbiased integer in `0..Limit-1`; `Draw(0)`
  returns 0 without advancing the generator.
- `Unit_Roll` is `Draw(1,000,000)`, represented by an integer
  `roll` in `0..999,999` standing for the rational value `roll / 1,000,000`.
- One `Unit_Roll` replaces each reference `RND` call. Comparisons with a
  normalized probability use strict `<`; the reference `RND > p` skip test
  is therefore normalized to an event when `roll < threshold`.
- Random ranges such as `5 + INT(4*RND)` are computed as
  `5 + (4 * roll) / 1,000,000`.
- `Q` denotes `1,000,000` in the formulas below.

Every new game resets the generator. With `--seed N`, every new game uses
`N`; without it, a fresh seed from the system clock is chosen and printed so
the game can be replayed. Seeds must be in `1..2,147,483,646`.

## 3. Command-line interface and input

The executable is an English line-oriented CLI.

- Startup prints a banner identifying the 1984 variant, then a main menu:
  1. New game
  2. Help
  3. Exit
- Invalid menu choices repeat the menu prompt. Help prints concise English
  rules and returns to the menu. Exit ends successfully. An ending returns
  to the main menu.
- `--seed N` is optional; an invalid value prints an error to standard
  error and exits with non-zero status.
- At a new game, print the seed used (`Seed: N`) and initial state, then
  begin year 1.
- Integer prompts read whole lines, trim surrounding spaces, and accept
  decimal digits only (an optional leading `+` is allowed). Negative,
  empty, non-numeric, or out-of-range input prints an error and repeats the
  same prompt without changing state or consuming random numbers.
- Decision prompts accept `0`/`1` or `n`/`no`/`y`/`yes` case-insensitively;
  any other answer repeats the prompt.
- End-of-file at any prompt or menu prints `Goodbye.` and exits
  successfully without an exception.

All prompts use explicit English wording. Input ranges are shown or enforced
by validation; purchasing, selling, seeding, and feeding never leave
negative resources or invalid state.

## 4. State fields and annual ledger

In addition to the three resources and current year, the game tracks:

- `Unrest` (accumulated discontent, nonnegative integer), `Unrest_Delta`
  for the current year, and `Rating = 85 - Unrest`;
- `Locust_Timer` in thousandths of a year and `Seeded_Acres`;
- `Labor_Base`, the reference scalar derived after sowing;
- the number of mercenaries hired in the current year;
- current-year ledger values used by the annual report: births, old-age
  deaths, famine deaths, disease deaths, war deaths, robbery deaths, land
  bought, land sold, land war change, grain paid or received for land,
  harvest yield and amount, locust occurrence, grain used for food and seed,
  rats eaten, mercenary payment, grain war change, and grain looted.

At the end of each year the game prints the year summary and totals, then the
rating and any ending. If no ending occurred, year increments and the next
year starts. The first playable year is numbered 1 (normalizing the
reference display of year 0 before the first turn).

## 5. Initialization and year order

On new game:

1. Reset state: population 100, land 1,500, grain 5,000, unrest 0,
   year 1, delta 0, hired mercenaries 0.
2. Initialize `Locust_Timer = (9,000 * Unit_Roll) / Q`, giving a value in
   `0..8,999` thousandths (0..8.999 years).
3. Begin year 1.

Each year executes in this exact order, with random draws in this order:

1. Display current year and resources. Draw the land price with one
   `Unit_Roll`: `price = 23 + (8 * roll) / Q` (`23..30`).
2. Land purchase prompt, then land sale prompt only if no land was bought.
3. Sowing prompt, then food prompt.
4. Apply sowing, feeding, possible famine and unrest delta.
5. Update locust timer, compute harvest yield, apply locust if timed, add
   harvest.
6. Rat event check: one `Unit_Roll`; on event draw a second `Unit_Roll` for
   the loss divisor.
7. War phase if population before the war phase is at least 2 (see
   section 8). If population is below 2, skip war, epidemics, and births.
8. Epidemics and births (only if population was at least 2 at the war
   phase check).
9. Old-age deaths (always).
10. Accumulate unrest: `Unrest = max(0, Unrest + Unrest_Delta)`.
11. Print annual report, rating, and evaluate ending in the order
    emigration, deposition/execution, mercenary seizure. If continuing,
    increment year and repeat.

`Unrest_Delta` is zero at the start of each year.

## 6. Land market

The land price applies to both buying and selling in the current year.

### 6.1. Buying

The player enters an integer in `0..Max_Resource`.

- If `quantity * price > grain` or `land + quantity > Max_Resource`, print an
  error and repeat the same purchase prompt with the same price.
- If `quantity = 0`, no land is bought and the price is not changed
  (normalizing the reference accidental price decrement on a zero purchase);
  proceed to the sale prompt.
- If `quantity > 0`, deduct `quantity * price` grain, add `quantity` land,
  record land bought and grain paid, and skip the sale prompt.

### 6.2. Selling

The player enters an integer in `0..Max_Resource`.

- `quantity = 0` sells nothing at the unchanged price.
- `quantity > land` is rejected with a "not enough land" message and repeats
  the sale prompt.
- `quantity = land` is rejected with "A king without land is not a king!"
  and repeats the sale prompt; at least one acre must remain.
- For `0 < quantity < land`:
  - if `10 * quantity <= land`, price is unchanged;
  - otherwise reduce price by 1, and if `5 * quantity >= land`, reduce it by
    1 more (minimum resulting price is 21).
  - if the price was reduced, report that too much land was offered and show
    the adjusted price.
  - add `quantity * adjusted_price` grain, subtract `quantity` land, record
    land sold and grain received.

Buying and selling cannot both occur in one year.

## 7. Sowing, food, famine, and harvest

### 7.1. Sowing

Prompt for seeded acres in `0..Max_Resource`. The valid maximum is
`min(grain, land, 10 * population)`.

The reference listing used strict `quantity < grain` and
`quantity < land` checks that accidentally prevented using all grain or all
land for seed. Normalization accepts equality with grain and land and with
the 10-acre-per-person limit. Invalid values print an error and repeat the
prompt without changing state. On acceptance deduct seeded acres from grain
and record grain used for seed.

### 7.2. Labor scalar

After feeding has applied famine deaths (section 7.3), compute the normalized
reference helper using the post-famine population:

```text
Labor_Base = max(0, (10 * population - seeded_acres) / 20)
```

The reference harvest-area cap uses
`Labor_Cap = 10 * (population - 2 * Labor_Base)` and harvested area is
`min(seeded_acres, Labor_Cap)`. Before famine this equals `seeded_acres`, but
famine can reduce the population below the seeded-area labor limit and clamp
the harvested area; the formula is retained for behavioral fidelity and
`Labor_Base` is used in the war formulas.

### 7.3. Food and feeding

Prompt for food grain in `0..remaining_grain`. Invalid input repeats the
prompt. On acceptance deduct it from grain and record grain used for food.

Let `fed_people = food / 40` and `need = population - fed_people`.

- If `fed_people >= population`, no one starves (`famine_deaths = 0`).
- Otherwise `famine_deaths = population - fed_people`; subtract it from
  population.

Set the annual unrest delta from feeding:

- `raw = population_before_famine - fed_people`.
- If `raw < -5`, `Unrest_Delta = -5` (overfeeding reduces unrest by at most
  5).
- If `raw` is `-5..0`, `Unrest_Delta = raw` (negative overfeeding credit or
  zero).
- If `raw` is `1..4`, `Unrest_Delta = 5` (any small famine adds at least 5).
- If `raw >= 5`, `Unrest_Delta = raw` (unrest rises by the number of famine
  deaths when at least 5).

Record famine deaths.

### 7.4. Locust timer and harvest

Always perform, even if no acres were seeded or population is below 2:

1. Draw one `Unit_Roll` for base yield:
   `yield = 5 + (4 * roll) / Q` (`5..8` bushels per acre).
2. Draw one `Unit_Roll` for the timer:
   `Locust_Timer = Locust_Timer + 1000 + (1000 * roll) / Q`.
   If `Locust_Timer >= 10,500`, a locust invasion occurs:
   - report it;
   - set `yield = (yield / 2) - 1` (normalized range `1..3` from base
     `5..8`: 1, 2, 2, 3);
   - reset `Locust_Timer = 0`.
3. `harvest = yield * min(seeded_acres, Labor_Cap)`; add harvest to grain
   (clamped) and record yield, harvest, and whether locusts occurred.

The timer is approximately a multi-year countdown; random initialization and
annual increments preserve the listing's `9*RND`, `+1+RND`, and `10.5`
threshold in thousandths.

## 8. Rats and war

### 8.1. Rats

Draw one `Unit_Roll`. If `roll < 250,000` (25%):

- draw a second `Unit_Roll`;
- `divisor_scaled = 7,000,000 + 6 * roll` (represents divisor in
  `[7, 13)` millionths);
- `rats_loss = (grain * 1,000,000) / divisor_scaled` (floor);
- subtract from grain and record the loss.

If the first roll is at least 250,000, no second roll occurs and no loss is
recorded. A rat announcement is printed if and only if the recorded loss is
positive (the reference message check keys off nonzero recorded loss; a zero
loss prints nothing).

### 8.2. War threat

Only if population (before war) is at least 2. Otherwise skip this entire
section, including epidemics and births, and go to old-age deaths.

Represent weights in millionths (`Q = 1,000,000`).

```text
W2 = max(0, (land * Q) / (population * 15) - Q)
W1 = max(0, (grain * Q) / (population * 50) - Q)
threat_roll = Unit_Roll
W3 = min(0.6 * Q, 0.15 * (Q + W1 + W2))
```

A neighboring kingdom threatens war if `threat_roll < W3`. If not, skip war
and proceed to epidemics and births.

If threatened:

1. Draw one `Unit_Roll` and compute the annual demand per mercenary:
   `wage = 70 + (30 * roll + 15 * W1) / Q`.
   Clamp wage to `Max_Resource`.
2. Report the threat and wage.
3. If `population - Labor_Base >= 1`, ask whether to mobilize (yes/no).
   - Mobilizing adds 5 to `Unrest_Delta` and strengthens defense:
     `W = 0.25 + (825 * (population - Labor_Base) * Q) / (100 * land)`.
   - Not mobilizing keeps `W = 0.25`.
   If mobilization is not offered, `W = 0.25`.
4. Ask for the number of mercenaries to hire in `0..Max_Resource`.
   - Record `Mercenaries_Hired = quantity` (this is the normalized meaning
     of the reference `Y3`; the suspicious reference reset `Y3 = 3` for
     years without a threat is normalized to zero).
   - `N1 = 75 * (quantity + Labor_Base) / land`; in scaled form:
     `N1_scaled = (75 * (quantity + Labor_Base) * Q) / land`.
   - `W = min(Max_Weight, W * (N1 + 0.1))`, where all weights are scaled
     and `Max_Weight = 50 * Q + 1` saturates safely. Saturation preserves
     comparisons and floor `10/W`, `50/W` increments.
5. Draw one `Unit_Roll`:
   - if `roll > W` (peaceful settlement), report peace and skip battle;
   - otherwise war occurs.
6. For war, compute victory chance `R` scaled by `Q`:
   - if `N1 >= 0.5` (`N1_scaled >= Q/2`):
     `R = min(Q, W * (0.1 + N1))`;
   - otherwise:
     `R = min(Q, W * (0.1 + 2 * N1 * N1))`.
   Draw one `Unit_Roll`; victory occurs if `roll < R`.
7. Apply battle outcome using pre-battle values:
   - Victory:
     - deaths = `population / 4`; population -= deaths;
     - land gain = `land / 2`; land += gain;
     - grain gain = `grain / 4`; grain += gain;
     - `Unrest_Delta += (10 * Q) / W` (floor).
   - Defeat:
     - deaths = `population / 2`; population -= deaths;
     - land loss = `land / 2`; land -= land loss;
     - grain loss = `grain / 2`; grain -= grain loss;
     - `Unrest_Delta += (50 * Q) / W` (floor).
   Record war deaths, land war change (positive gain or negative loss), and
   grain war change.
8. Mercenary payment applies after both peace and battle:
   - Let `cost = Mercenaries_Hired * wage`.
   - If `cost <= grain`: subtract it, record mercenary payment.
   - Otherwise report insufficient grain; unpaid mercenaries loot:
     - robbery deaths = `(3 * population) / 4`; population -= them;
     - grain looted = `(3 * grain) / 4`; grain -= it;
     - record robbery deaths and grain looted.
   - If no mercenaries were hired, `cost = 0` and no payment message/loss
     occurs.

`Mercenaries_Hired` remains available to the end-of-year ending check and is
reset to zero at the start of the next year.

## 9. Epidemics, births, and old age

These steps run after the war phase only when population at the war-phase
check was at least 2. If that check saw population below 2, skip directly to
old-age deaths (no epidemic draws, no births, no war).

1. Draw one `Unit_Roll`. If `roll < 40,000` (4%), black death strikes:
   - deaths = `population / 2`; subtract from population;
   - `Unrest_Delta += deaths / 3`;
   - skip the cholera check.
2. Otherwise draw one `Unit_Roll`. If `roll < 200,000` (20%), cholera
   strikes:
   - deaths = `population / 10`; subtract from population;
   - `Unrest_Delta += deaths / 3`.
3. Births always occur when this phase is reached:
   - draw one `Unit_Roll`;
   - `births = (population * (1,800,000 + roll)) / 20,000,000 + 1`,
     implementing `INT((0.09 + 0.05 * RND) * population) + 1`;
   - record births (do not add yet).
4. Old-age deaths always occur in this phase:
   - draw one `Unit_Roll`;
   - `old_age_deaths = (population * (4,000,000 + 3 * roll)) /
     100,000,000`, implementing `INT((0.04 + 0.03 * RND) * population)`;
   - record deaths.

If the guard skipped the first three steps, only step 4 (the old-age draw
and calculation) runs. Then apply `population = population + births -
old_age_deaths`, clamped to `Max_Resource`. Old-age deaths are computed
before births are added, as in the reference order.

## 10. End-of-year report, unrest, rating, and endings

After population updates:

1. `Unrest = max(0, Unrest + Unrest_Delta)`.
2. Print the annual report with the year's event lines and current totals
   for population, land, and grain. Show nonzero event lines for births,
   old-age deaths, famine, disease, war deaths, robbery deaths, land
   bought/sold and war changes, harvest yield/amount, locusts, food and seed
   use, grain paid or received for land, mercenary payment, rats, war grain
   change, and grain looted. Always show final totals and
   `Rating: 85 - Unrest`.
3. Evaluate endings in this exact order:
   - If `population <= 1`: **emigrated** (you and the remaining people
     emigrate).
   - Else if `Unrest >= 100`: **executed** (deposed and executed).
   - Else if `Unrest >= 85`: **deposed**.
   - Else if `Mercenaries_Hired * grain >= 100 * population * population`:
     **mercenaries seized power** (the reference
     `Y3/population*grain/population/50 >= 2` condition normalized to
     overflow-safe multiplication). With zero hired mercenaries this can
     never trigger.
   - Otherwise no ending; print the new-year announcement if desired,
     increment year, reset per-year fields (including `Unrest_Delta` and
     `Mercenaries_Hired`), and start the next year.
4. When an ending occurs, report it and return to the main menu.

## 11. Normalized quirks and bug decisions

| Reference behavior | Normalized rule |
| --- | --- |
| Random seed entered manually and reduced by dividing by 10 until <= 234, then used for a warm-up loop | Park-Miller RNG with `--seed N` or clock seed; printed seed; no warm-up loop draws |
| Real BASIC arithmetic and `RND(.5)` | Integer/fixed-point millionths with one `Unit_Roll` per reference `RND`; floor division |
| Zero land purchase decremented the offering price by one before the sale prompt | Zero purchase leaves price unchanged |
| Seeding rejected `quantity >= grain` and `quantity >= land` | Equality allowed up to `min(grain, land, 10 * population)` |
| Selling all land was rejected with an explicit message | Preserved: at least one acre must remain |
| Sale price reduction thresholds used real division | Exact integer comparisons `10*q <= land` and `5*q >= land`; first reduction >10%, second at >=20% |
| Mercenary variable reset to `3` every new year even without a threat | Reset to `0`; only actually hired mercenaries can affect seizure |
| Reference seizure expression divided sequentially and could imply phantom mercenaries | Overflow-safe `hired * grain >= 100 * population^2` with actual hires |
| Rat message keyed on nonzero recorded loss | Preserved semantically: print only for positive loss; no message for zero |
| Unbounded mercenary count and unvalidated costs | Input bounded to `0..Max_Resource`; saturating weight math; resources bounded by `Max_Resource`; payment checked by multiplication and robbery preserves nonnegative resources |
| Unrest `50/W` and `10/W` real increments | Fixed-point weights; floor integer unrest increments |
| Population below 2 jumps past war, epidemics, and births | Preserved; old-age draw still occurs |
| Year 0 initial ledger display | First playable year displayed as year 1; mechanics and event order unchanged |
