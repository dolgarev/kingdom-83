# Kingdom of Euphoria: historical variants and provenance

Status: **historical note**.

The Ada `euforia` implementation in this repository follows the normalized
rules of the 1998 C version of **Kingdom of Euphoria**. The game also has
earlier historical variants that are useful for understanding its lineage and
for provenance records. They are documented here for reference only; their
listing text, source code, and user-interface strings are not copied into this
repository.

## 1981 Tiny BASIC version

- Title: **The KINGDOM of EUPHORIA**.
- Source: Tom Pittman, *The First Book of Tiny BASIC Programs* (1981),
  Chapter 3, "The KINGDOM of EUPHORIA".
- Online copy:
  <https://www.retrotechnology.com/memship/Son_of_TFBOTBAS.HTM#chapter3>
  (scanned and OCRed by Lee Hart, Richard Peters, Chuck Yakym, and others;
  edited by Herb Johnson, 2020).
- Implementation: pure Tiny BASIC with integer-only variables and arithmetic,
  no arrays, English prompts, and yes/no or integer input.
- Author's note: Tom Pittman states that he translated the program from an
  earlier **Extended BASIC** version that he had kept for about eight years
  and obtained from a friend for a minicomputer. He did not know its original
  author, and the earlier version carried no copyright notice. The 1981 book
  itself carries a copyright notice for Tom Pittman and restricts copying.

Mechanics are an early, compact form of the game: population, acres, bushels,
food and seed grain, a seven-year locust cycle, rats, neighboring wars with
mercenaries and an optional pre-emptive strike, epidemics, births and natural
deaths, accumulated discontent, and endings by deposition or retirement. It
has no money, gold, exchange market, caravans, temple, marriage, royal
events, or fixed game term.

## 1984 BASIC version for the D3-28

- Listed as **Kingdom** (BASIC text for the D3-28 computer with a
  15IE-00-013 display), dated **4 September 1984** (`1984-09-04`).
- Source: a PDF copy of a BASIC listing supplied by the project owner; the
  listing is in Russian and includes a byte-table appendix.
- The PDF is an independent historical artifact. Its license and permission
  status have not been verified.

This version belongs to the same early family as the 1981 Tiny BASIC game:
it uses the same basic starting resources (100 peasants, 1500 acres, 5000
bushels), grain-based land trading, 40 bushels of food per person, 1 bushel
of seed per acre, a 10-acre-per-person limit, 5-8 bushels per acre before
locust damage, similar war and epidemic events, and deposition or emigration
endings. Its details differ, however: locust timing is randomized, war threat
probability depends on prosperity, rats eat a random fraction of grain,
discontent has separate deposition and execution thresholds, and a yearly
numeric rating is printed. The normalized rules are in
[`euforia-1984.md`](euforia-1984.md) and are implemented independently by the
separate `euforia_1984/` Ada project. No Russian listing text, interface text,
or byte-table content is copied into that implementation.

## 1998 C version

- Upstream repository:
  <https://github.com/sergev/vak-opensource/tree/master/games/euforia>
- Source attribution: Ponpa Dmitriy, 41PDM, 1998; C source version 1.2.
- Upstream repository license: Apache License 2.0.
- The upstream README also describes earlier FOCAL and BASIC versions from
  1986-1990.

The 1998 C version is the expanded game implemented by `euforia/` and
specified in [`euforia.md`](euforia.md): rubles, gold, a five-commodity
exchange, caravans, temple donations, inheritance, marriage and royal events,
war and diplomacy, illness and the shaman, vizier theft, a 50-year term, a
composite score, and nine rating bands.

## Lineage and copyright notes

The 1981 Tiny BASIC listing and the 1984 D3-28 BASIC listing share many
constants and rules and both state that they are adaptations of earlier
versions. They are best treated as close relatives that likely descend from
an earlier Extended BASIC or Hamurabi-like original; a direct relationship
between the two listings is not established by the available texts. The 1998
C version is a later, much larger expansion.

For any future implementation or documentation work based on the historical
variants:

- Write new Ada code, tests, fixtures, and English UI text independently from
  the rules and observed behavior; do not copy BASIC or C listing text.
- Keep the 1981 book's copyright notice and the 1984 PDF's unverified license
  status visible in provenance records.
- Do not imply that the project's MIT license covers third-party listing text
  or book content.
- See [NOTICE.md](../NOTICE.md) for the repository-level provenance and
  runtime licensing notice.
