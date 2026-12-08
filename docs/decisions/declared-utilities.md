# Decision: Utilities are declared; plain and contract data libraries are not components

Status: accepted (2026-12-08). Amends the naming table of
[dune structural enforcement](dune-structural-enforcement.md).

## Context

Szaniec gave the role Utility to every local library whose name carried no
role suffix. Utility is the most privileged role: it may use resource,
publish, subscribe and presentation libraries, and every layer may depend
on it. A library therefore became a cross-layer shortcut just by its name:
DG's `file_storage`, `request_replay` and `upload_staging` held state and
did I/O, and every Manager, Engine and ResourceAccess could use them,
without ever appearing in the architecture. Libraries generated from
contracts (`dg_types`, `contract_data`, …) were also called "Utility data
libraries", and contract families were allowed to depend on and re-export
any local Utility, so any hand-written helper could become part of every
caller's contract.

## Decision

The owner decided:

1. **The Utility role comes only from a `.cyrograf`.** A `.cyrograf`
   without `rpc` whose key equals a library's key declares that library an
   in-process component. Its role follows from its name as before (no
   suffix: Utility). A `.cyrograf` without `rpc` that matches no library
   (DG's data-only `Common.cyrograf`, `FileTransport.cyrograf`) declares
   nothing and is not a finding. Contracts with `rpc` are services as
   before. Local libraries with a role suffix and no `.cyrograf` (DG's
   Clients) keep their role.
2. **A library without a `.cyrograf` and without a role suffix is a plain
   library**, not a component. It has no role and must have no state, no
   I/O and no knowledge of services:
   - it may not use the framework, resource, publish, subscribe or system
     categories of the profile (`PLAIN-IO`); system names the operating
     system, concurrency, browser and Well runtime libraries (`unix`, `eio`,
     `well.runtime`, `well.rpc`, `js_of_ocaml`, …), which every component
     may use;
   - it may not depend on any component: a service implementation, a
     contract-family library, a facet or a local component, declared or
     suffixed (`PLAIN-COMPONENT`);
   - it may depend on plain libraries, contract data libraries and other
     external libraries;
   - it may use presentation libraries, so general presentation helpers
     (icon sets, asset URLs, an error page) stay plain. A component that
     depends on a plain library using presentation, directly or through
     other plain libraries, must itself be allowed presentation; otherwise
     the edge is `PRESENTATION-BOUNDARY`, with the chain in the message.
   - every component may depend on a plain library; the role matrix does
     not apply to that edge.
3. There is no separate client-layer library category.
4. **Libraries generated from contracts are contract data libraries**, a
   class of their own (below).
5. Coaching that used to steer readers into "a Utility" now asks, in
   order: is it business logic (then a Manager, Engine or ResourceAccess
   with a contract); otherwise does it need state, I/O or a place on the
   diagram (then a Utility that passes the cappuccino machine test and has
   a `.cyrograf`); otherwise it may stay a plain library. The sentence
   forbidding dune edits or moving code into a Utility to silence a finding
   stays.

Everything is judged from `dune` stanzas and `.cyrograf` file names and
`rpc` lines, as before; no source is parsed. The check on DG still takes
about 0.4 s, most of it in the comment scan.

## Recognising contract data libraries

A defined library without a `.cyrograf` and without a role suffix that
depends directly (`libraries`, `select` or `re_export`, not `pps`) on the
contract runtime is a contract data library. The contract runtime is the
profile category `contract-runtime`, today the single library `cyrograf`,
which the contract compiler's generated OCaml uses and hand-written code has
no reason to name. In DG exactly four stanzas match: `dg_types`,
`dg_browser_types`, `contract_data` and `contract_data_browser`; the
contract-family libraries generated next to them also use `cyrograf`, but
they are classified earlier by their `_contract`/`_browser`/`_spec`/`_wire`
suffix.

Alternatives rejected:

- **Directory layout** (`lib/contract_generated/…`): DG-specific, and
  `contract_data` and `dg_types` share no parent closer than the generated
  root, so a rule would have to name it.
- **Git-ignored stanzas**: "generated" is not "generated from contracts",
  ProjectAccess does not know git, and fixtures outside a work tree would
  change meaning.
- **"Whatever a contract family depends on"**: circular; it would turn any
  plain library a contract names into an allowed one and void
  `CONTRACT-LEAK`.

Consequences of the choice:

- A contract data library is held to the plain-library rules (`PLAIN-IO`,
  `PLAIN-COMPONENT`), so naming `cyrograf` gains a hand-written library
  only one privilege: contract families may depend on and re-export it. It
  still cannot carry state, I/O or knowledge of components into a contract.
- A dependency name whose stanza is absent (DG generates the contract
  directory, which is git-ignored and may be missing) cannot be recognised:
  its dependencies are unknown. It classifies as a plain library and is
  therefore treated as an external library, as plain Utilities were before.

## Contract-family permissions

A contract-family library may depend on its own family, contract data
libraries and external libraries (the framework included), and may
re-export its own family, contract data libraries and external libraries
of the system, contract-runtime and uncategorised kinds. It may **not**
depend on or re-export a plain library or a declared Utility
(`CONTRACT-LEAK`, `DUNE-REEXPORT`): a contract describes what a service
does, and a hand-written helper or a stateful Utility in it would leak into
every caller. Shared data types belong in a `.cyrograf` (data-only when
several services share them), so the contract compiler generates them into
a contract data library. Re-exporting `cyrograf` or a system library from a
contract stays allowed, as it was while those libraries were outside the
profile table.

## Report

`szaniec-check/4`: `components[].class` gains `plain` and `contract-data`
(role null), components gain `declaration` (the declaring `.cyrograf` or
null), external endpoints gain the classes `external:system` and
`external:contract-runtime`, and the rule set gains `PLAIN-IO` and
`PLAIN-COMPONENT`. The text summary counts local components, plain
libraries and contract data libraries separately.
