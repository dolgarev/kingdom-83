# Provenance and Third-Party Notices

Unless stated otherwise, the source code, tests, fixtures, and documentation
in this repository are released under the MIT License; see [LICENSE](LICENSE).

## Hamurabi provenance and licensing

The `kingdom_83`, `kingdom_83_plus`, and `kingdom_modern` implementations are
independently written Ada versions of **Hamurabi** (also known as **Kingdom**).
The game originated as Doug Dyment's FOCAL program *King of Sumeria* / *The
Sumer Game* at Digital Equipment Corporation in 1968. David H. Ahl adapted it
to BASIC and published the expanded listing in *BASIC Computer Games:
Microcomputer Edition* (Creative Computing Press, 1978), with program
conversion credited to Steve North.

- Historical origin: Doug Dyment (DEC, 1968; listed by DECUS as FOCAL-5 in
  1969).
- Classic BASIC reference: `HAMURABI` in David H. Ahl (ed.), *BASIC Computer
  Games: Microcomputer Edition* (1978).
- Reference listing used for the normalized rules:
  <https://raw.githubusercontent.com/philspil66/Hamurabi/main/hammurabi.bas>.
- Normalized rules and transcription notes:
  [`docs/hamurabi-basic.md`](docs/hamurabi-basic.md).

### License resolution

The project treats the 1978 BASIC listing and the English interface texts
taken from it (banner, prompts, messages, instructions, and rating texts) as
public domain. On 15 June 2022 David H. Ahl stated publicly that he was
formally placing everything he had written or edited into the public domain.
This covers the *BASIC Computer Games* books and the Hamurabi material he
edited and adapted. The original 1978 edition carries a Creative Computing
copyright notice; this project relies on Ahl's subsequent public-domain
dedication for the material he wrote or edited.

The statement was made in a Facebook post and is documented here through
contemporaneous reports and public archives:

- Anne Barela, "David Ahl places all his classic computing publications into
  the Public Domain", Adafruit, 16 June 2022:
  <https://blog.adafruit.com/2022/06/16/david-ahl-places-all-his-classic-computing-publications-into-the-public-domain/>
- Jerry Stratton, "Creative Computing and BASIC Computer Games in public
  domain", Mimsy Were the Borogoves, 24 August 2022, quoting the statement
  and Ira Goldklang's report:
  <https://www.hoboes.com/Mimsy/Technology/david-ahl>
- Internet Archive, *BASIC Computer Games* (1978), marked Public Domain
  Mark 1.0:
  <https://archive.org/details/basiccomputergam0000unse>
- Jeff Atwood, "Updating The Single Most Influential Book of the BASIC Era",
  Coding Horror, 31 December 2021, recording Ahl's permission:
  <https://blog.codinghorror.com/updating-the-single-most-influential-book-of-the-basic-era/>.
  The `coding-horror/basic-computer-games` repository distributes the original
  BASIC listings under the Unlicense:
  <https://github.com/coding-horror/basic-computer-games>

The resolution is a documented provenance decision based on these public
sources, not a legal opinion. Older copies may record narrower permission
terms granted before the 2022 dedication; those terms apply to those copies
and are not relied on here.

No FOCAL source code or FOCAL-specific text is copied into this repository.
The original FOCAL program's license status has not been separately verified;
Doug Dyment is credited as its author and historical ancestor. The Ada source
code, tests, golden fixtures, and normalized documentation are original work
released under this repository's MIT License. The classic Hamurabi rules and
mechanics were used as the behavioral reference, and the English interface
strings that preserve the 1978 listing's wording are used under the
public-domain resolution above.

## Kingdom of Euphoria provenance

The `euforia/` implementation is an independent Ada 2022 implementation of the
game **Kingdom of Euphoria**.

- Upstream reference repository:
  <https://github.com/sergev/vak-opensource/tree/master/games/euforia>
- Upstream game and source attribution: Ponpa Dmitriy, 41PDM, 1998
  (version 1.2 C source and earlier FOCAL/BASIC versions).
- Upstream repository license: Apache License 2.0.

The Ada implementation, its tests, golden fixtures, and English user
interface were written independently from the normalized specification in
`docs/euforia.md`. No upstream C source code and no Russian user-interface
text were copied into this repository. The upstream game rules and mechanics
were used as the behavioral reference.

The MIT License in this repository covers the original Ada implementation and
documentation. The upstream project's Apache-2.0 license and attribution are
recorded here for provenance; nothing in this repository grants rights to
upstream material beyond what its own license provides.

Earlier historical variants of the game are described in
[`docs/euforia-history.md`](docs/euforia-history.md): the 1981 Tiny BASIC
version in Tom Pittman's *The First Book of Tiny BASIC Programs* (copyright
1981 Tom Pittman) and the 1984 D3-28 BASIC listing PDF (unverified license
status). Their listing text and interface text are not copied into this
repository; the historical note records provenance and copying restrictions.

## Kingdom 1984 variant provenance

The `euforia_1984/` implementation is an independent Ada 2022 implementation
of the 1984 BASIC variant of the game, normalized in
[`docs/euforia-1984.md`](docs/euforia-1984.md).

- Source: a BASIC listing for the D3-28 computer with a 15IE-00-013 display,
  dated 4 September 1984 (`1984-09-04`), in a PDF supplied by the project
  owner. The listing is in Russian and includes a byte-table appendix.
- The PDF license and permission status have not been verified.
- The Ada source code, English interface, tests, golden fixtures, and
  documentation were written independently from the normalized rules and
  observed behavior. No BASIC listing text, Russian interface text, or
  byte-table content was copied into this repository.

This provenance note is separate from the Hamurabi provenance and licensing
resolution above, and the MIT License in this repository does not grant
rights to the third-party 1984 listing PDF.

## GNAT runtime in statically linked binaries

All five statically linked executables built by this repository (`kingdom_83`,
`kingdom_83_plus`, `kingdom_modern`, `euforia`, and `euforia_1984`) include
the GNAT Ada runtime (`libgnat`) from the GNAT/Debian toolchain. The GNAT
runtime is distributed under the GNU General Public License version 3 with
the GCC Runtime Library Exception version 3.1.

The GCC Runtime Library Exception permits combining the runtime with
independent modules compiled by GCC and conveying the resulting target code
under terms of the developer's choice, consistent with the independent
module's license. The repository's MIT-licensed code therefore remains under
the MIT License; the runtime exception does not require the project's source
to be relicensed under the GPL. See the FSF rationale and FAQ:
<https://www.gnu.org/licenses/gcc-exception-3.1-faq.html>.

When distributing compiled statically linked binaries, include the applicable
runtime notices and license materials with the binaries. Verbatim copies of
the required license texts are included in this repository:

- [`LICENSES/GPL-3.0.txt`](LICENSES/GPL-3.0.txt) — GNU General Public License
  version 3;
- [`LICENSES/GCC-Runtime-Library-Exception-3.1.txt`](LICENSES/GCC-Runtime-Library-Exception-3.1.txt)
  — GCC Runtime Library Exception version 3.1.

The authoritative texts are also available from the GNU and GCC projects:

- <https://www.gnu.org/licenses/gpl-3.0.html>
- <https://www.gnu.org/licenses/gcc-exception-3.1.html>

The MIT License covers this repository's own source code, not the GNAT
runtime. This notice is a provenance record, not legal advice.
