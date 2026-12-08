(* The well-ocaml external library profile: which components may depend
   on which Well framework, resource and system libraries, and which
   library marks code generated from contracts. This is the only place
   that names external libraries. See docs/contracts/rule-catalog.md. *)

open Szaniec_model.Conformance

let name = "well-ocaml"

type category =
  | Framework (* service registry, dispatch by name, process wiring *)
  | Resource (* databases, network, mail, authentication stores *)
  | Publish (* event publication *)
  | Subscribe (* event subscription *)
  | Presentation (* HTTP, HTML and web rendering *)
  | System
  (* operating system, concurrency, browser and Well runtime: state and I/O
   that every component may use, but a plain library may not *)
  | Contract_runtime
(* runtime of the code the contract compiler generates; a library without
   a role that depends on it is a contract data library *)

let category_name = function
  | Framework -> "framework"
  | Resource -> "resource"
  | Publish -> "publish"
  | Subscribe -> "subscribe"
  | Presentation -> "presentation"
  | System -> "system"
  | Contract_runtime -> "contract-runtime"

let table =
  [ ("well", Framework)
  ; ("well.core", Framework)
  ; ("well.cap", Framework)
  ; ("well.service", Framework)
  ; ("well.cli", Framework)
  ; ("sqlite3", Resource)
  ; ("well.db", Resource)
  ; ("well.net", Resource)
  ; ("well.mail", Resource)
  ; ("well.auth", Resource)
  ; ("well.ppx", Resource)
  ; ("well.publish", Publish)
  ; ("well.subscribe", Subscribe)
  ; ("well.http", Presentation)
  ; ("well.html", Presentation)
  ; ("well.web", Presentation)
  ; ("unix", System)
  ; ("threads", System)
  ; ("threads.posix", System)
  ; ("eio", System)
  ; ("eio.unix", System)
  ; ("eio_main", System)
  ; ("eio_posix", System)
  ; ("eio_linux", System)
  ; ("mirage-crypto-rng.unix", System)
  ; ("mirage-crypto-rng-eio", System)
  ; ("js_of_ocaml", System)
  ; ("well.runtime", System)
  ; ("well.rpc", System)
  ; ("well.events", System)
  ; ("well.contract", System)
  ; ("well.test", System)
  ; ("well.web.bridge", System)
  ; ("well.web.component_access", System)
  ; ("well.web.effects_manager", System)
  ; ("well.web.loop_manager", System)
  ; ("well.web.message_bus", System)
  ; ("well.web.state_access", System)
  ; ("cyrograf", Contract_runtime) ]

(* None: allowed for every component and every plain library. *)
let category (library : string) : category option = List.assoc_opt library table

let rule = function
  | Framework -> "FRAMEWORK-BOUNDARY"
  | Resource -> "RESOURCE-BOUNDARY"
  | Publish -> "EVT-PUBLISH-ROLE"
  | Subscribe -> "EVT-SUBSCRIBE-ROLE"
  | Presentation -> "PRESENTATION-BOUNDARY"
  | System
   |Contract_runtime ->
      "PLAIN-IO"

(* Roles are those of components; roots and tests are allowed everything
   and are handled by the caller, plain libraries by [allowed_in_plain].
   [contract_family] marks _contract/_browser/_spec/_wire. *)
let allowed category ~(contract_family : bool) ~(role : role option) : bool =
  match (category, role) with
  | Framework, _ -> contract_family
  | (System | Contract_runtime), _ -> true
  | Resource, Some (Access | Utility) -> true
  | Publish, Some (Manager | Utility) -> true
  | Subscribe, Some (Manager | Client | Utility) -> true
  | Presentation, Some (Client | Utility) -> true
  | _ -> false

(* What a contract-family library may re-export besides its own family
   and contract data libraries: libraries that neither wire, store,
   publish nor present. *)
let reexportable = function
  | None
   |Some (System | Contract_runtime) ->
      true
  | Some (Framework | Resource | Publish | Subscribe | Presentation) -> false

(* What a plain or contract data library may use: no state, no I/O, no
   service knowledge. Presentation is allowed, but it makes every
   component that depends on the library a presentation user. *)
let allowed_in_plain = function
  | Presentation
   |Contract_runtime ->
      true
  | Framework
   |Resource
   |Publish
   |Subscribe
   |System ->
      false
