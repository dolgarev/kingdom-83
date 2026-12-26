# Provenance and Third-Party Notices

Unless stated otherwise, the source code, tests, fixtures, and documentation
in this repository are released under the MIT License; see [LICENSE](LICENSE).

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

## GNAT runtime in statically linked binaries

The `kingdom_modern` and `euforia` projects, and the other statically linked
executables built by this repository, include the GNAT Ada runtime
(`libgnat`) from the GNAT/Debian toolchain. The GNAT runtime is distributed
under the GNU General Public License version 3 with the GCC Runtime Library
Exception (version 3.1).

The MIT License covers this repository's own source code, not the GNAT
runtime. When distributing compiled statically linked binaries, include the
applicable runtime notices and license materials, including the GNU GPL
version 3 and the GCC Runtime Library Exception, and comply with their terms.
The runtime license texts and exception are available from the GNU and GCC
projects:

- <https://www.gnu.org/licenses/gpl-3.0.html>
- <https://www.gnu.org/licenses/gcc-exception-3.1.html>

This notice is a provenance record, not legal advice. The licensing status of
material derived from the classic Hamurabi sources is tracked separately and
is not changed by this notice.
