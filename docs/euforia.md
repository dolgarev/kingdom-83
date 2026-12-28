# Kingdom of Euphoria: normalized specification

Status: **approved specification** (task `kingdom-jnn.1`).

This document is the authoritative English specification for the new
`euforia` Ada 2022 implementation of the game **Kingdom of Euphoria**
(*Euforia*). It is a normalized specification: the mechanics of the original
game are preserved, while ambiguities, crash-prone edges, and unintentional
source defects are resolved explicitly.

The existing Hamurabi implementations (`kingdom_83`, `kingdom_83_plus`,
`kingdom_modern`) and their documentation are separate and are not changed by
this specification.

## 1. Reference source and provenance

Reference repository:

- <https://github.com/sergev/vak-opensource/tree/master/games/euforia>
- source file `euforia.c` and `README.txt` in that directory.

The upstream repository is distributed under the **Apache License 2.0**.
The game was created by Ponpa Dmitriy (41PDM); the C source banner credits
`Copyright (c) Ponpa Dmitriy, 41PDM. 1998.` and identifies version 1.2.
The upstream README describes earlier versions for the BK-010 (FOCAL, 1986),
BASIC version 2 (1989), and version 3 (1990).

This Ada implementation is written independently from the rules and observed
behavior. It does not copy the upstream C source or Russian UI text; all
repository content and UI text are original English. Attribution and licensing
details for binaries are recorded separately (task `kingdom-jnn.10`).

Earlier historical variants of the game (the 1981 Tiny BASIC version and the
1984 D3-28 BASIC listing) are recorded in
[`euforia-history.md`](euforia-history.md). They are not the reference for
this specification.

## 2. Notation

- All resource values are nonnegative integers; all fractions use integer
  floor division unless stated otherwise.
- `Draw(N)` means a uniform random integer in `0..N-1`. `Draw(0)` is `0` and
  does not advance the generator; the event descriptions below explicitly
  state when a zero-range call is skipped.
- `Range(Low, High) = Low + Draw(High - Low + 1)`.
- `Chance(P) = Draw(100) < P`, for an integer percentage `P`. The draw occurs
  whenever the probability check is reached, even when `P` is `0` or `100`.
- `Y` is the current year number, `1..50`.
- "Clamp" means `min(Max_Resource, value)`; see section 3.1.
- All displayed percentages are derived from exact integer arithmetic; no
  floating-point comparisons affect game logic.

## 3. State, constants, and numeric bounds

### 3.1. Starting state and resource cap

| State item | Initial value |
| --- | --- |
| Money | 10,000 rubles |
| Gold | 0 kg |
| Land | 100 ha |
| Grain | 1,000 t |
| Peasants | 100 |
| Guards | 100 |
| Year | 1 |
| Married | false |
| Temples built | 0 |
| Temple fund | 0 rubles |
| Caravan counter | 0 (no caravan) |
| Caravan investment | 0 rubles |
| Pending marriage-refusal war | false |
| Pending vizier theft | false |
| Pending vizier theft total | 0 rubles |
| Last year's theft report | 0 rubles |

`Max_Resource = 100_000_000` applies to each of the six resources (money,
gold, land, grain, peasants, guards).

- **Gains** from harvest, births, inheritance, dowries, war loot, caravan
  payouts, recovered theft, and other additions are clamped to
  `Max_Resource`.
- **Purchases** that would make a resource exceed `Max_Resource` are rejected
  without changing state and re-prompt for a valid quantity.
- **Losses and expenses** are computed as percentages of current values or
  validated against affordable quantities, so no resource ever becomes
  negative.
- All state, intermediate products, and score calculations use a signed 64-bit
  integer range (`Long_Long_Integer` or a wider safe type). Products such as
  `100 * quantity` and `price * quantity` are evaluated before any narrowing.
- User-entered numbers are accepted only in `0..100_000_000`, further limited
  by the prompt's context (for example, money on hand, grain on hand, or the
  maximum number of mercenaries affordable). Negative, non-numeric, or
  out-of-range values are rejected with a message and the prompt is repeated.

### 3.2. Prices, salary, consumption, and yields

Base prices (rubles per unit):

| Good | Unit | Base price |
| --- | --- | --- |
| Gold | kg | 1,000 |
| Land | ha | 200 |
| Grain | t | 10 |
| Peasants | person | 50 |
| Guards | person | 100 |

At each exchange visit, five prices are generated once, in the order
**gold, land, grain, peasants, guards**:

```text
Price(Base) = (Base * 75) / 100 + (Draw(50) * Base) / 100
```

Both divisions are integer floor divisions. The resulting ranges are:

| Good | Price range (rubles) |
| --- | --- |
| Gold | 750..1,240 |
| Land | 150..248 |
| Grain | 7..11 |
| Peasants | 37..61 |
| Guards | 75..124 |

Other constants:

| Item | Value |
| --- | --- |
| Annual food consumption | 3 t per person (peasants + guards) |
| Seeding requirement | 1 t per cultivated hectare |
| Harvest yield | one of 3, 5, 7, 9, 11 t per seeded hectare |
| Guard salary | 10 rubles per guard per year, plus 10 for the guard chief, always `(guards + 1) * 10` |
| Game term | at most 50 years |
| Temple construction threshold | 100,000 rubles of accumulated donations per temple |
| Temple score value | 200 points per built temple |

`year` is counted as an actual year played (1..50), including a year that ends
in revolution or the king's death.

### 3.3. Deterministic random number generator

All randomness uses a Park-Miller generator with modulus
`M = 2_147_483_647` and multiplier `A = 16_807`.

- Valid seeds are `1..M-1` (`1..2_147_483_646`).
- Step: `Seed := (16_807 * Seed) mod M`, computed with a 64-bit product.
- A new game resets the generator to its selected game seed.
- Tests always use `--seed 12345` (seed 12,345).
- The normal CLI uses a fresh seed from the system clock or equivalent entropy
  for each new game when `--seed` is not supplied, and prints the chosen seed.
- `Draw(Limit)` for `Limit >= 1` uses unbiased rejection sampling:

```text
Bucket = M / Limit                 (integer floor)
Cutoff = Bucket * Limit
loop
   Seed = (16_807 * Seed) mod M
   if Seed <= Cutoff then
      return (Seed - 1) / Bucket
   end if
end loop
```

For `Limit = 0`, `Draw(0)` returns 0 and does not advance the seed. All game
limits are below `M` because the resource cap bounds every range. The rejection
loop makes every outcome exactly equally likely, avoiding modulo bias.

## 4. Player interface, input, and output

The implementation is an English, line-oriented CLI. It does not attempt
terminal graphics or single-key input.

### 4.1. Startup and main menu

The program prints a short English banner identifying **Kingdom of Euphoria**,
version 1.2, and its attribution to Ponpa Dmitriy (1998). It then displays a
main menu:

1. New game
2. Help
3. Exit

Menu entries are selected by line-based numeric input. Invalid choices repeat
the menu prompt. Help prints concise English rules (feeding, salaries,
cultivation and seeding, exchange, caravans, temples, New Year gifts, war and
intelligence, and royal family events) and then returns to the menu without
waiting for a keypress. Exit ends the program successfully. After a final
report, the game returns to the main menu.

`--seed N` is an optional command-line option. `N` must be an integer in
`1..2_147_483_646`; otherwise the program prints an error and exits with a
non-zero status. When `--seed` is supplied, every New Game starts from `N` so
the same input transcript is reproducible. When it is absent, each New Game
chooses and displays a fresh seed in the valid range.

At the start of a New Game, display the seed, for example `Seed: 12345`, so a
default-seed game can be replayed with `--seed`.

### 4.2. Line input, validation, and EOF

- Input is read as whole lines. Leading and trailing spaces are ignored.
- Integer prompts accept decimal digits only (an optional leading `+` is
  allowed). A negative sign is rejected. The value must be within the prompt's
  context range and `0..Max_Resource`; `0` is accepted wherever the range
  starts at 0.
- An empty line, non-numeric text, negative value, or out-of-range number
  prints a clear message and repeats the same prompt without changing state.
- Yes/no prompts accept `y`, `yes`, `n`, `no` case-insensitively. Any other
  answer repeats the prompt.
- If end-of-file occurs at any menu or prompt, print a clean goodbye message
  and exit successfully without an exception.
- No raw keypress, timed animation, beep, or "press any key" wait is used.

### 4.3. English output

All messages and rules are original English text covering the same events and
state changes as the reference game. Immediate events (war outcomes, royal
events, illness, construction, revolution) are reported when they occur. At
the start of years 2..50 a vizier report summarizes the previous year's
salary paid, harvest category and amount, and any rats, births, peasant
flight, guard desertion, gold theft, or vizier theft that occurred.

The final report shows the ending reason, final resources, the score
breakdown, total score, and rating band (section 8).

## 5. Annual cycle

Each New Game initializes the state in section 3.1, resets the RNG to the game
seed, and starts at year `Y = 1`. Years run up to 50.

### 5.1. Start-of-year report

1. Display the current year and all six resources.
2. If `Y > 1`, print the vizier report for year `Y-1`: salary paid, harvest
   category and amount, and any positive rats, births, peasant flight, guard
   desertion branch, gold theft, or vizier theft.
3. If `caravan_counter = 5`, the caravan returns now:
   - `payout = 6 * caravan_investment`; add `payout` to money (clamped);
   - print the return;
   - set `caravan_counter = 0` and `caravan_investment = 0`.

### 5.2. Trade phase

1. Draw `Chance(25)` (one `Draw(100)`).
   - If true: print an international crisis/blockade message. There is no
     trade prompt and no exchange price generation this year. Continue to
     section 5.3.
   - If false: ask whether to trade (yes/no). If no, continue to section 5.3.
2. If trading is accepted, enter one exchange visit:
   - Generate the five current prices once, in the order gold, land, grain,
     peasants, guards, using one `Draw(50)` per good.
   - Display the exchange menu and current money, owned quantities, and prices.
     Repeat transactions until the player chooses exit:
     - Commodity choices: 1 = gold, 2 = land, 3 = grain, 4 = peasants,
       5 = guards, 6 = exit.
     - For a commodity, choose 1 = buy, 2 = sell, 3 = return to the exchange
       menu.
     - For buy, prompt for a quantity in `0..Max_Resource`. It is valid only
       if `quantity * price <= money` and the resulting owned quantity does
       not exceed `Max_Resource`. Otherwise print the reason and repeat the
       quantity prompt. On success, deduct the cost and add the quantity.
     - For sell, prompt for a quantity in `0..owned`. Otherwise print the
       reason and repeat the quantity prompt. On success, deduct the quantity
       and add `quantity * price` to money (clamped).
     - Selling all owned units is allowed; quantity 0 is a valid no-op.
   - Prices stay fixed for the entire exchange visit. Exiting returns to the
     annual cycle.

### 5.3. Caravan dispatch and bandit attack

1. If `caravan_counter = 0`, draw `Chance(25)`. If true, a merchant offers a
   caravan:
   - Ask whether to send one (yes/no). If no, nothing happens.
   - If yes, prompt for an investment in `0..money` (0 allowed), deduct it
     from money, set `caravan_investment = amount`, and set
     `caravan_counter = 1`.
2. If `caravan_counter > 1`, draw `Chance(20)`. If true, bandits attack:
   - Draw `Chance(5)` (one `Draw(100)`).
   - If true, the whole caravan is lost: set `caravan_investment = 0` and
     `caravan_counter = 0`.
   - Otherwise draw `Draw(40)` (`0..39`), compute
     `stolen = (caravan_investment * roll) / 100`, subtract it from
     `caravan_investment`, and report the attack.
3. If `caravan_counter > 0`, increment `caravan_counter` by 1.

Timeline: a caravan dispatched in year `Y` gets counter 1 and becomes 2 at
the end of that year. Bandit checks occur in years `Y+1`, `Y+2`, and `Y+3`
(while the counter is 2, 3, and 4). At the start of `Y+4` the counter is 5,
so 6 times the remaining investment is paid (the original investment was
already deducted when dispatched; the net gain is therefore 5 times the
remaining investment), and the counter resets. If the count is reset by a full
loss, no payout occurs.

### 5.4. Temple donation

Draw `Chance(20)`. If true, the metropolitan asks for a donation:

1. Prompt for an amount in `0..money` (0 allowed); deduct it and add it to
   `temple_fund`.
2. The feedback category is determined from the exact fraction
   `donation / money_before` (0 when `money_before = 0`):
   - `100 * donation <= 1 * money_before`: up to 1%;
   - `100 * donation <= 10 * money_before`: above 1% up to 10%;
   - `100 * donation <= 20 * money_before`: above 10% up to 20%;
   - `100 * donation <= 30 * money_before`: above 20% up to 30%;
   - `100 * donation <= 50 * money_before`: above 30% up to 50%;
   - otherwise above 50%.
3. Compute `new_temples = temple_fund / 100_000`. If positive, subtract
   `new_temples * 100_000` from `temple_fund`, add `new_temples` to
   `temples_built`, and report the finished temple(s). Leftover fund is kept
   for a later donation event; temples are not built at game end.

### 5.5. Pending marriage-refusal war

If `pending_marriage_war` is true, a neighboring ruler attacks now. Run the
war procedure (section 6) and then set `pending_marriage_war = false`.

A refusal chosen later in the same year therefore takes effect at this point
in the next year, and only if the game is still running then.

### 5.6. Guard-based war

1. If `guards < 100`: draw `Draw(100)`. If `roll > guards`, the kingdom is
   attacked and the war procedure runs. This preserves the reference
   formula: for example 0 guards gives 99%, 50 guards gives 49%, and 99 guards
   gives 0% (roll 0..99).
2. Otherwise (`guards >= 100`): draw `Draw(100)`. If `roll < 30`, offer the
   player an optional war (yes/no); if accepted, run the war procedure.

Both this step and the pending-refusal war in section 5.5 can occur in the
same year.

### 5.7. Vizier theft recovery

If `pending_vizier_theft` is true:

1. Draw `Chance(15)`. If false, the theft remains pending.
2. If true, draw `Range(50, 99)`. The recovered amount is
   `(pending_vizier_theft_total * percentage) / 100`, added to money (clamped).
   Report the recovery. Clear `pending_vizier_theft` and the pending total;
   any unrecovered part is lost.

### 5.8. Inheritance

Draw `Chance(10)`. If true, for the six resources in order **money, gold,
land, grain, peasants, guards**:

- draw `Range(10, 99)`;
- gain `(current * percentage) / 100`, added to that resource (clamped).

This consumes six draws in total. Report the inheritance.

### 5.9. Son born

If `married` is true, draw `Chance(10)`. If true:

- draw `Range(20, 59)`;
- `cost = (money * percentage) / 100`;
- deduct `cost` from money and report the banquet.

### 5.10. Marriage proposal

If `married` is false, draw `Chance(15)`. If true, a neighboring ruler proposes
marriage:

1. Compute the dowry for **money, gold, land, grain, peasants, guards** in
   that order: each draw `Range(10, 99)`, dowry value
   `(current * percentage) / 100` (using values before any wedding expense).
   Display the dowry.
2. Ask whether to accept (yes/no).
   - Accept: draw `Range(20, 59)`; `wedding = (money * percentage) / 100`;
     deduct `wedding` from money; add each dowry component (clamped); set
     `married = true`; report the wedding.
   - Refuse: set `pending_marriage_war = true` and report the threat. No
     expense or RNG draw for a wedding occurs.

A marriage accepted here participates in the married checks later in the same
year (sections 5.11 and 5.12).

### 5.11. Queen's death

If `married` is true, draw `Chance(10)`. If true:

- ask whether to admit a messenger (yes/no; the answer has no effect);
- draw `Range(20, 59)`;
- `funeral = (money * percentage) / 100`; deduct it;
- set `married = false` and report the queen's death and funeral.

### 5.12. Queen's request

This step runs only if `married` is still true after sections 5.10 and 5.11.

1. Draw `Draw(100)`.
   - If `< 15`, choose the dress request branch.
   - Otherwise draw another `Draw(100)`; if `< 15`, choose the ball request
     branch; otherwise no request occurs.
2. In a chosen branch (dress or ball):
   - Ask whether to admit the messenger (yes/no). If no, the request ends
     with no cost and no further draw.
   - If yes, draw `Range(1, 30)`; `cost = (money * percentage) / 100`;
     ask whether to pay (yes/no). If yes, deduct `cost` and report the queen's
     thanks; if no, deduct nothing and report the refusal.

### 5.13. King's illness, healer, and shaman

Draw `Draw(100)`. If `roll < Y * 2`, the king is ill (at year 50 this is
certain). Otherwise the king remains healthy and play continues at section
5.14.

1. **Healer.** Draw `Range(1, 30)`;
   `healer_cost = (money * percentage) / 100`. Display the cost and ask
   whether to pay the healer (yes/no).
   - Yes: deduct `healer_cost`; draw `Draw(100)`. If `< 5`, the king is near
     death and the shaman procedure below runs. Otherwise the king is cured.
   - No: draw `Draw(100)`. If `< Y * 2`, the king worsens and the shaman
     procedure runs; otherwise the king recovers without treatment.
2. **Shaman.** Draw `Range(1, 40)`;
   `shaman_money = (money * percentage) / 100`;
   `shaman_gold = gold / 2` (tribute of half the gold, rounded down). Display
   both costs and ask whether to accept treatment (yes/no).
   - Accept: deduct `shaman_money` from money and `shaman_gold` from gold;
     draw `Draw(100)`. If `< 20`, the treatment succeeds; otherwise the king
     dies.
   - Refuse: draw `Draw(100)`. If `< 5`, a miracle cures the king; otherwise
     the king dies.

If the king dies, the game ends immediately during this year with ending
reason `king died`; sections 5.14 through 5.17 and the harvest/economy phase
do not run. The final report still uses the current year number `Y`.

### 5.14. Grain allocation

Ask whether to distribute grain manually (yes/no). "Manual" is yes; "auto" is
no.

1. **Auto** (if chosen):
   - `eat_need = 3 * (peasants + guards)`;
   - `seed_need = min(land, peasants)` (1 t per cultivated hectare);
   - if `eat_need + seed_need <= grain`, deduct both, set
     `food_allocated = eat_need`, `seed_allocated = seed_need`, and report the
     allocation;
   - otherwise report that automatic allocation is impossible and fall through
     to manual allocation.
2. **Manual** (chosen directly or forced after failed auto):
   - prompt for food grain in `0..grain` (0 allowed), deduct it, set
     `food_allocated`;
   - prompt for seed grain in `0..remaining grain` (0 allowed), deduct it, set
     `seed_allocated`.
   - Allocating more food than needed or more seed than cultivated land is
     allowed; the excess is consumed or wasted.

### 5.15. Feeding, possible revolution, and harvest

Let `need = 3 * (peasants + guards)` and `allocated = food_allocated`.
Already allocated grain stays deducted regardless of the outcome.

1. **Feeding assessment**:
   - If `need = 0`: satisfied (100%); no revolution roll.
   - Else if `allocated >= need`: satisfied (at least 100%); no roll.
   - Else if `10 * allocated >= 7 * need`: warning (70% to below 100%); no
     revolution roll.
   - Else if `10 * allocated >= 4 * need`: uncertain (40% to below 70%).
     Draw `Draw(100)`. A revolution occurs exactly when
     `roll * need < 100 * (need - allocated)`.
     - If revolution occurs: report it, end the game immediately with ending
       reason `revolution`, and skip the rest of the year (no harvest, rats,
       flight, births, pay, or theft). The final report uses year `Y`.
     - Otherwise report the warning and continue to harvest.
   - Else (`allocated < 40%` of need): a revolution is guaranteed. Report it,
     end the game immediately with reason `revolution`, and skip all later
     year events. No revolution roll is made.
2. **Harvest**:
   - draw `category = Draw(5)` (`0..4`);
   - `yield = category * 2 + 3` (3, 5, 7, 9, or 11 t/ha);
   - `area = min(peasants, land, seed_allocated)`;
   - add `yield * area` to grain (clamped); record the harvest category,
     yield, and amount for next year's report.
3. **Rats**:
   - draw `Draw(100)`; if `< 20`, draw `Draw(20)` (`0..19`);
     `rats = (grain * percentage) / 100`; subtract from grain; record rats
     (report next year only if positive);
   - otherwise no rat event and no second draw.
4. **Peasant flight**:
   - if `peasants > land`, draw `Draw(peasants - land)` (range
     `0..excess-1`); that many peasants flee and are subtracted; record the
     flight event;
   - otherwise no draw and no flight.
5. **Births**:
   - always draw `Range(6, 15)`;
   - `born = (peasants * percentage) / 100` (using post-flight peasants); add
     to peasants (clamped); record births.
6. **Guard salary and desertion**:
   - `salary = (guards + 1) * 10`;
   - if `salary > money`:
     - draw `Range(6, 15)`; `deserted = (guards * percentage) / 100`; subtract
       from guards; recompute `salary = (guards + 1) * 10`;
     - if `salary > money` still, cap `salary = money` (there is no second
       desertion roll);
     - record that a desertion branch occurred, with the number deserted;
   - deduct `salary` from money; record the actual salary paid.
7. **Gold theft**:
   - if `gold > 0`: draw `Draw(100)`; if `< 20`, draw `Draw(25)` (`0..24`);
     `stolen = (gold * percentage) / 100`; subtract from gold; record stolen
     gold (report next year if positive);
   - if `gold = 0`, no draw and no event.
8. **Vizier theft**:
   - if `money > 0`: draw `Draw(100)`; if `< 10`, draw `Draw(25)` (`0..24`);
     `stolen = (money * percentage) / 100`; subtract from money;
     - if `stolen > 0`: add it to `pending_vizier_theft_total`, set
       `pending_vizier_theft = true`, and record `stolen` as last year's
       theft amount;
     - if `stolen = 0`: no pending record is created and no positive theft is
       reported;
   - if `money = 0`, no draw and no event.

Normalized vizier rule: at most one pending theft record exists, holding the
running total of all positive thefts that have not yet been recovered.
Additional thefts accumulate into that total instead of overwriting it (the
reference source overwrote its recovery amount). Recovery in section 5.7
clears the entire record, even though only 50..99% is returned.

### 5.16. End of year

After sections 5.15 complete without revolution:

1. If `Y = 50`: end the game with reason `50-year term completed` and years
   played 50. No continuation or New Year prompt is shown.
2. Otherwise ask whether to continue to the next year (yes/no).
   - If no: end the game with reason `retired` and years played `Y`.
   - If yes: ask whether to hold a New Year ball (yes/no).
     - If yes: prompt for an amount in `0..money` (0 allowed); deduct it from
       money. If the amount is 0, print a sarcastic zero-ball remark; if
       positive, report thanks from the queen if married, otherwise from the
       courtiers.
     - If no: no cost and no ball.
3. Increment `Y` and continue with section 5.1.

## 6. War procedure

The war procedure is called by sections 5.5 and 5.6. It uses current resources
and guards/peasants; temporary forces never persist after the battle.

1. **Enemy strength**:
   - let `pool = 2 * (guards + peasants)`;
   - if `pool = 0`, `enemy = 0` without a draw;
   - otherwise `enemy = Draw(pool)` (`0..pool-1`).
2. **Intelligence estimate** (normalized to +/-25%):
   - if `enemy = 0`, `estimate = 0` without a draw;
   - otherwise
     `low = (3 * enemy + 3) / 4` (ceil of 0.75 * enemy),
     `high = (5 * enemy) / 4` (floor of 1.25 * enemy), and
     `estimate = Range(low, high)`.
3. Display the approximate enemy estimate and ask whether to mobilize peasants
   (yes/no).
   - If yes: draw `Range(50, 99)`; `mobilized = (peasants * percentage) / 100`;
     add `mobilized` to `your_men` (peasants themselves are not reduced).
4. Start with `your_men = guards + mobilized`. Ask whether to hire mercenaries
   (yes/no).
   - If yes: prompt for a count in `0..(money / 100)` (0 allowed); deduct
     `count * 100` from money and add `count` to `your_men`.
5. Display exact enemy strength and your total strength.
6. **Battle**:
   - `total = enemy + 2 * your_men`;
   - if `total = 0`, victory is true without a draw;
   - otherwise draw `Draw(total)`; victory is true when
     `roll <= 2 * your_men`.
7. **Victory**:
   - for resources **money, gold, land, grain, peasants** in that order:
     draw `Range(10, 99)`; gain `(current * percentage) / 100` (clamped);
   - guards receive no loot;
   - report the victory and gains.
8. **Defeat**:
   - for resources **money, gold, land, grain, peasants, guards** in that
     order: draw `Range(10, 99)`; lose `(current * percentage) / 100`;
     subtract from the resource;
   - report the defeat and losses.

## 7. Scoring and rating

When the game ends, let `years` be the actual number of years played (1..50).
Compute each score component with integer division:

| Component | Score |
| --- | --- |
| Money | `money / 1000` |
| Gold | `gold * 2` |
| Land | `land / 5` |
| Grain | `grain / 100` |
| Peasants | `peasants / 20` |
| Guards | `guards / 10` |
| Temples | `temples_built * 200` |
| Years | `years * 10` |

`total_score` is the sum. The rating band is:

| Band | Score range | Description |
| --- | --- | --- |
| 1 | 0..100 | Better suited to herding geese than ruling peasants. |
| 2 | 101..300 | A beginner's result; at least you survived. |
| 3 | 301..500 | Something, but not much. |
| 4 | 501..1,000 | Now something is working. |
| 5 | 1,001..3,000 | Not bad, quite good. |
| 6 | 3,001..5,000 | You seem to know how to play. |
| 7 | 5,001..10,000 | Impressive; a professional performance. |
| 8 | 10,001..100,000 | Forgive them, Lord; you certainly delivered. |
| 9 | above 100,000 | No pity, no mercy, no regret! |

The final report displays the ending reason (`revolution`, `king died`,
`retired`, or `50-year term completed`), the six final resources, each score
component, total score, and the rating band description. A revolution reports
its own ending message; other endings report that the reign has ended. The
temple fund itself is not scored; only completed temples are.

## 8. Normalization deviations from the reference source

| # | Reference behavior | Normalized rule |
| --- | --- | --- |
| 1 | Intel formula produces roughly 50%..149% of enemy strength despite help text saying +/-25% | Uniform integer estimate inside the true +/-25% interval, section 6 step 2 |
| 2 | Shaman prints a yes/no prompt but never reads input; a random 20% draw decides whether payment is made | The player really answers yes/no; the bogus random decision draw is removed; costs are drawn before the prompt as specified |
| 3 | Potential negative balances and unchecked arithmetic | Every expense is a validated fraction of current resources; mercenary/purchase limits are enforced; resources never go negative |
| 4 | `urandom(0)`, division by zero, and empty-population edges | Zero population is fed automatically; zero-range draws return 0 without advancing; zero-enemy intel is 0; battle with total strength 0 is a victory without a draw; guard/chief edge cases follow exact formulas |
| 5 | A later vizier theft overwrites the earlier pending recovery amount | One pending record accumulates positive thefts; one recovery clears it, losing the unrecovered remainder; zero theft does not activate it |
| 6 | Unbounded growth and narrow integer risks | Resource cap 100,000,000; clamped additions; rejected over-cap purchases; 64-bit intermediates |
| 7 | Raw single-key terminal input, no EOF handling, poor validation | Line-based numeric and yes/no prompts; context validation with re-prompt; clean EOF exit; no animations or keypress waits |
| 8 | Platform-dependent `random()` with modulo bias | Fixed Park-Miller generator with unbiased rejection sampling; fixed seed in tests, optional `--seed`, random default seed |
| 9 | Continuation and New Year prompts are shown even after year 50 | Year 50 ends automatically after the year's successful turn; no continuation or ball prompt |
| 10 | Only a generic non-revolution ending message | Explicit ending reasons: revolution, king died, retired, 50-year term completed |
| 11 | Refusal-of-marriage war flag is resolved in the next year's war phase, after the temple step | Preserved exactly; multiple wars in one year remain possible in the documented order |
| 12 | Russian UI, conio graphics, and animation | Original English line-oriented UI with menu, help, reports, and deterministic output |
| 13 | Guard pay shortfall could still leave salary above money | One desertion roll, then salary is capped at available money if still unaffordable |
| 14 | Vizier report prints events with zero counts in some branches | Report positive theft/rats/births/flight/gold; guard desertion is reported when the shortfall branch occurred; salary and harvest are always reported |

## 9. Test and determinism contract

- The implementation separates pure game rules from CLI I/O so unit tests can
  invoke state transitions and the war procedure directly.
- All conformance tests pass `--seed 12345`; the same seed and input lines must
  produce byte-identical deterministic output on every run.
- Unit tests assert fixed expected values from this document for RNG, prices,
  exchange, grain/feeding thresholds, revolution probabilities, harvest,
  rats, flight, births, salary, desertion, theft, recovery, caravan timeline,
  temple construction, inheritance, marriage/queen, illness/shaman, war,
  scoring, and rating boundaries.
- Conformance scenarios cover the menu/help/exit flow, invalid input and EOF,
  trade, auto/manual grain, revolution thresholds, caravan return and robbery,
  temple donations, royal and war branches, retirement, year-50 completion,
  deterministic replay, and large boundary values.

## 10. Task references

- Epic `kingdom-jnn`: Implement the Kingdom of Euphoria in modern Ada.
- `kingdom-jnn.1`: this specification.
- `kingdom-jnn.2`..`kingdom-jnn.10`: core logic, economy, special events, CLI,
  unit tests, static build integration, conformance tests, documentation, and
  licensing/provenance notices.
