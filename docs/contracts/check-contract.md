# Contract: szaniec check

Report identifier: `szaniec-check/4`. Profile: `well-ocaml`.
Rules: [rule catalog](rule-catalog.md). Rationale:
[dune structural enforcement](../decisions/dune-structural-enforcement.md).

## Invocation

```text
szaniec check [<dir> | --project-root <dir>] [--json]
```

`<dir>` defaults to the current directory and must contain `dune-project`.
There is no configuration file and no build. Output goes to stdout; errors
go to stderr.

| Exit | Meaning |
|---|---|
| 0 | conforming: no findings |
| 1 | violations: at least one finding |
| 2 | usage error, unreadable file, unparseable dune file, unreadable source file, missing `dune-project` |

On exit 2 nothing is printed to stdout; stderr carries
`szaniec: path:line:col: message` when a location is known.

## Inputs

ProjectAccess walks the source tree like dune:

- directories starting with `.` or `_` are skipped by default (`:standard`);
  `_build` is never entered;
- `(dirs ...)` is evaluated with dune's predicate language (`:standard`,
  globs with `*`, `?`, `[...]`, `{a,b}`, `\` difference, `or`, `and`, `not`);
  `(ignored_subdirs (...))` is honoured;
- `(data_only_dirs ...)`: dune files inside are not read; `.cyrograf` files
  are still read;
- `(vendored_dirs ...)`: nothing inside is read;
- `(subdir <path> <stanzas>)` applies stanzas to that directory (which may
  not exist on disk), recursively; `(include <file>)` splices a file;
- every `dune-project` met (the root and nested projects) is read.

The S-expression parser supports atoms, quoted strings with escapes, `"\|`
and `"\>` block strings, `;` comments, `#| |#` block comments (nesting) and
`#;` datum comments. Positions are 1-based line and column. OCaml-syntax
dune files are rejected.

Stanzas: `library` (by `name`, also resolvable by `public_name`),
`executable`/`executables`, `test`/`tests` (one component per name),
`copy_files`/`copy_files#`. `(modules ...)` partitions are irrelevant: each
library stanza is its own component. Other stanzas are ignored.

Dependencies of a stanza: atoms of `(libraries ...)` including every
alternative of `(select ... from ...)` (negated `!lib` alternatives are not
dependencies) and `(re_export X)`; `(pps ...)` and `(staged_pps ...)` inside
`(preprocess ...)` up to `--`, skipping flags; `(ppx_runtime_libraries ...)`.
A `%{...}` variable in a dependency position is `DUNE-UNSUPPORTED`.

ArchitectureAccess reads `.cyrograf` files in the walked directories and
their `rpc name(Req) -> Res` lines. A file with at least one `rpc` is a
service named after its file stem; a file without `rpc` declares the library
whose key equals its stem's key an in-process component, and declares
nothing when no library matches (a data-only contract).

## Source files

SourceAccess reads the source files in the directories ProjectAccess walked
(so `_build`, `.`/`_` directories, directories excluded by `(dirs ...)` and
vendored directories are never read). Inside a git work tree it reads only
files git lists as tracked or untracked-and-not-ignored
(`git ls-files --cached --others --exclude-standard`), so generated files
covered by `.gitignore` are skipped; outside a git work tree it reads every
file of those directories.

| Language | Files | Comments recognised |
|---|---|---|
| OCaml | `.ml`, `.mli`, `.mlx` | `(* *)` nested, `(** *)` documentation; strings, quoted strings `{id\|…\|id}` / `{%ext\|…\|}` and character literals are skipped |
| TypeScript, JavaScript | `.ts`, `.tsx`, `.mts`, `.cts`, `.js`, `.jsx`, `.mjs`, `.cjs`; scripts run by `deno`, `bun`, `node` | `//`, `/* */`, `/** */`; strings, template literals with nested `${}` and regular expression literals are skipped |
| C | `.c`, `.h` | `//`, `/* */` |
| CSS | `.css` | `/* */` |
| shell | `.sh`, `.bash`; scripts run by `sh`, `bash`, `dash`, `zsh`, `ksh` | `#` at the start of a word; quotes, `$'…'`, `${…}`, `$((…))`, `$#` and here-documents are skipped |
| PowerShell | `.ps1`, `.psm1`, `.psd1`; scripts run by `pwsh` | `#` at the start of a token, `<# #>`; strings and here-strings are skipped |
| VBA | `.bas`, `.cls`, `.frm` | `'` and `Rem` statements |
| Power Query M | `.pq`, `.pqm` | `//`, `/* */`; strings and `#"…"` identifiers are skipped |
| batch | `.cmd`, `.bat` | `rem` and `::` lines |

An extensionless file starting with `#!` is read in the language of its
interpreter (`/usr/bin/env` and its options are skipped); any other
interpreter fails the check (exit 2). Other files (Markdown, JSON, TOML,
YAML, dune, Makefiles, `.cyrograf` contracts) are not source code for this
check. A shebang on line 1 is never a finding. An unterminated comment,
string or here-document fails the check (exit 2) at its opening position.
Code embedded in string literals (CSS in a template literal, a shell script
in a TypeScript string) is string content and is not read.

## Classification

See the [rule catalog](rule-catalog.md#components-and-roles) and the
decision records on [dune structural enforcement](../decisions/dune-structural-enforcement.md#naming-conventions-are-the-policy)
and [declared Utilities](../decisions/declared-utilities.md).
Precedence: `_root` suffix, service key, contract family
(`_contract`, `_browser`, `_spec`, `_wire`), facet (longest
`<service>_` prefix on underscore boundaries), local component declared by
an rpc-less `.cyrograf`, local component with a role suffix, contract data
library (a defined stanza depending on the contract runtime), plain library.
Roles come from the service name or, for local components, the library
name: its suffix, otherwise Utility when a `.cyrograf` declares it. Plain
and contract data libraries have no role.

A dependency name not defined by any scanned stanza is classified with the
same conventions (it cannot be a contract data library, because its
dependencies are unknown). If it is an exact name of the Well profile table,
contains a dot, or classifies as a plain library, it is an external library.
Otherwise it is evaluated like a project library, and its endpoint kind is
`undefined-library`.

## JSON report

```json
{
  "format": "szaniec-check/4",
  "status": "violations",
  "project": "/abs/path",
  "profile": "well-ocaml",
  "services": [
    {"name": "TaskAccess", "source": "contracts/TaskAccess.cyrograf",
     "methods": ["store"]}
  ],
  "components": [
    {"name": "task_access_api", "kind": "library", "class": "facet",
     "role": "access", "service": "TaskAccess",
     "declaration": "contracts/TaskAccess.cyrograf",
     "location": {"path": "lib/task_access/dune", "line": 12, "col": 8}},
    {"name": "icons", "kind": "library", "class": "plain",
     "role": null, "service": null, "declaration": null,
     "location": {"path": "lib/icons/dune", "line": 3, "col": 8}}
  ],
  "findings": [
    {"rule": "ID-CLIENT-ACCESS",
     "from": {"name": "admin_client", "kind": "library", "class": "local",
              "role": "client"},
     "to": {"name": "task_access_api", "kind": "library", "class": "facet",
            "role": "access"},
     "location": {"path": "lib/admin/dune", "line": 3, "col": 13},
     "end": null,
     "message": "Client admin_client depends on facet task_access_api of ResourceAccess TaskAccess",
     "coaching": "Clients enter the business layer only through a Manager. …"}
  ]
}
```

- `components[].kind`: `library`, `executable`, `test`.
- `components[].class`: `service`, `contract`, `browser-contract`, `spec`,
  `wire`, `facet`, `local`, `plain`, `contract-data`, `root`, `test`.
  `plain` and `contract-data` entries are libraries, not components: their
  `role` is null. `role` is `client`, `manager`, `engine`, `access`,
  `utility`, or null for roots, tests, plain and contract data libraries;
  `service` is the owning service or null; `declaration` is the `.cyrograf`
  that declares the component (the owning service's file, or the rpc-less
  contract of a declared local component) or null. `location` is the name
  atom.
- `from`/`to` endpoints: `kind` is a stanza kind, `undefined-library`,
  `external`, `dune-project`, `directory`, `construct`, `setting`,
  `source-file` or `comment`;
  `class` is a component class, `external`, `external:<category>`
  (`framework`, `resource`, `publish`, `subscribe`, `presentation`,
  `system`, `contract-runtime`), `project` or `dune`.
- For `SOURCE-COMMENT`, `from` is `{"name": <path>, "kind": "source-file",
  "class": <language>}`, `to` is `{"name": "line comment" | "block comment" |
  "documentation comment", "kind": "comment", "class": "source"}`, and `end`
  is the position just after the comment (it does not include the line
  break). `end` is null for every other rule.
- `location` is the first character of a comment, or the offending atom: the dependency name, the field name of
  an unsupported construct, the `copy_files` glob, or the
  `implicit_transitive_deps` / `lang` value in `dune-project` (1:1 when
  neither exists).
- Findings are sorted by path, line, column, rule and target; components by
  position. Identical inputs produce identical output.

The text report prints a summary line, then each rule with its findings as
`path:line:col: message` and the rule's coaching once, then a count per rule.
