# A graph-native, agent-friendly modelling grammar for SysteMirage desks

## 1. Status and scope

**Draft design note for issue #1. The choices marked decided or adopted default in section 14 are settled; items marked proposed there are not decided; the rest of the note remains a design description.**

A SysteMirage desk holds its model as a graph. This note proposes the desk's native way to read and write that graph, for people and for AI agents. Text in an outside standard (SysML v2 for system models) is produced when the model leaves the desk.

The note covers the abstract syntax, candidate concrete syntaxes, operation batches, reads, cross-desk links, the formal grammar, versioning and round trips. It is design only: there is no reference parser, validator or conformance suite yet. The line-form examples have had only an approximate syntax check, not with the ANTLR tool (section 12). The SysML v2 snippets are illustrative and still need checking with a conforming parser.

Words used here: **must** marks a rule the design depends on; **proposed** marks a detail that is not yet settled.

## 2. Goals and non-goals

### Goals

Three primary requirements come first, in priority order.

| Priority | Primary requirement | Definition |
|---|---|---|
| 1 | Token efficiency | The fewest tokens to read, and to write, a change. |
| 2 | Accuracy | Every text has one unambiguous parse; round trips are lossless; an edit cannot silently corrupt the graph (validation, stable ids, base revision). |
| 3 | Grammar standards | A formal, published specification (an ANTLR 4 grammar and JSON Schema), versioning, conformance tests, and alignment with existing standards (SysML v2/KerML, GQL, JSON Schema) where they fit. |

The eight requirements of issue #1 sit under them:

| # | Requirement (issue #1) | Primary | Also serves | What it means for the design | Sections |
|---|---|---|---|---|---|
| R1 | Graph-native | Accuracy | Token efficiency | Every construct is one node record, one edge record, or one field of a record. Stable ids survive rename and move. | 3, 7 |
| R2 | Agent-friendly | Accuracy | Token efficiency | Few line shapes, no nesting, local edits stay local, refusals say what to change. | 5, 9 |
| R3 | Op-based writes | Accuracy | Token efficiency | A change is a typed, atomic batch of ops against a known revision. | 9 |
| R4 | Lossless round trip | Accuracy | Grammar standards | Each profile maps to its desk's exchange format, with the gaps written down. | 13 |
| R5 | Token-efficient reads | Token efficiency | | Compact replies, limited by scope, depth and profile, with paging. | 10 |
| R6 | Versioned | Grammar standards | Accuracy | The core and each profile carry a version and follow one change policy. | 12 |
| R7 | One core, many desks | Grammar standards | Token efficiency | A small shared core plus per-desk profiles; the core is learned once. | 3, 8 |
| R8 | Cross-desk edges | Accuracy | Grammar standards | One way to write a link to another desk's element: written by name, stored by stable id. | 11 |

### Non-goals

- Replacing SysML v2 as the exchange format outside the desk.
- Being a query language. Reads here are scoped fetches; pattern matching belongs to a graph query language.
- Defining storage. How a graph engine lays out records, logs and indexes is its own business.
- Preserving the layout of imported text (whitespace, declaration order where it has no meaning).
- Defining the save and approval workflow. Saving stays gated by a person.

## 3. Core and profiles

### The core

The core is what an agent must know to read and edit any desk.

| Concept | Meaning |
|---|---|
| Element | A node. Has a stable id, a kind, an optional name, one owner, an optional type and properties. |
| Typed edge | A relationship between two references. Has its own stable id, a kind, two ends, one owner and properties. |
| Stable id | Identifies one element or edge for its whole life, across rename and move. It is the internal identity, shown only on request. |
| Property | A named, typed value on an element or edge. |
| Containment | Every record has exactly one owner, forming a tree under the desk root `/`. |
| Reference | A name path (the default), an edge address, a stable id written `~id`, a library name, or a desk-qualified form of these (section 7). |
| Op batch | A typed list of changes against a base revision, applied all or nothing. |
| Revision | A per-desk sequence number produced by a save. |
| Cross-desk link | An edge with one end on another desk, written by name and stored by stable id. |

The core also defines a few kinds that any desk may use, so that generic tools have common ground: element kinds `group` and `note`; edge kinds `relates`, `depends`, `satisfy`, `allocate` and `derive`. Profiles add domain-specific edge kinds.

### A profile

A profile adds vocabulary for a domain. It does not add line shapes, op verbs or reference forms. A profile declares:

- element kinds, and which kinds may own which;
- edge kinds, and the allowed kinds at each end;
- property names, value types and defaults;
- validation rules, each with a refusal message that says what to change;
- the mapping to and from the desk's exchange format;
- its own version;
- the other named profile it extends, if any.

The systems profile `sys` comes first and the circuits profile `ckt` second, as the test that the core is really shared.

A profile is itself readable as a short manifest, so an agent that knows only the core can ask for the profile and then edit the desk.

### Desks and profiles

The desk projects today mostly hold models of the products themselves rather than a stored domain graph of user content, so the vocabularies below are proposals inferred from those product models.

| Desk | Profile | Main element and edge vocabulary | Likely exchange format |
|---|---|---|---|
| Systems modelling (SysMLEdge) | `sys` | package, part def and usage, port, connection, requirement, satisfy, constraint, attribute | SysML v2 textual notation |
| Circuits (Copperleaf) | `ckt` | board, part, pin, footprint, net (with role) | KiCad files or netlist |
| Mechanisms (Solidleaf) | `mech` | part, assembly, occurrence, mate or joint, sketch | STEP (ISO 10303) for geometry; structure to be decided |
| Cited element data (Datumleaf) | `data` | category term, citation with locator into a source | JSON or CSV records |
| Documents (Endleaf) | `doc` | document, section, paragraph, bibliography item, citing and referring flows | Markdown or LaTeX |
| Shared agent working memory (Atelier) | `mem` | session, row, ticket, handover, personal and shared memory, topic, access list | not evident |
| Platform model | `plat`, a small extension of `sys` | platform context, people, agents, products, graph engine, deployment hosts, connections, requirements | SysML v2 textual notation, same mapping as `sys` |

## 4. Prior art

| Source | What it gives | What it lacks for this grammar |
|---|---|---|
| SysML v2 textual notation (OMG) | A rich, standard language for system models; short names `<id>` that can carry stable ids; qualified names; a large tool-facing semantics. | Nested text, so a small change needs surrounding context. References are mostly by name, so a rename touches many places. No edit operations or base revision. Large for non-systems desks. |
| KerML (the foundation under SysML v2) | A precise abstract syntax where relationships are first-class elements; useful discipline for what is an element and what is a relationship. | A metamodel for language builders, far larger than a shared desk core needs. Its textual form has the same locality limits as SysML v2. |
| GQL (ISO/IEC 39075) and Cypher | A standard (GQL) and a widely used language (Cypher) for property graphs; pattern matching; insert, set and delete statements. | Statements are programs over patterns, not a fixed list of typed ops that resolve to stable ids, so previewing and rebasing them is harder. No profile vocabulary rules, cross-desk reference form or exchange mapping. |
| JSON Patch (RFC 6902) | A small, ordered op list (`add`, `remove`, `replace`, `move`, `copy`, `test`), applied in order. | Addresses by JSON Pointer path, including array indexes, so concurrent edits shift targets. Knows nothing of ids, edges or types. |
| JSON Merge Patch (RFC 7396) | Very compact partial updates. | Arrays are replaced whole, `null` is overloaded as removal, and there is no move, link or precondition. |
| RDF with Turtle, and property-graph line formats | One fact or one record per line; easy to generate, diff and stream. | Triples split one element over many lines and make edge properties awkward. No ownership rule, op batch or revision. |

Ideas kept: short names as id carriers (SysML v2); relationships with identity (KerML); the property-graph data model (GQL); a short typed op list (JSON Patch), with targets resolved to stable ids instead of positions; one record per line (line formats).

## 5. Candidate concrete syntaxes

The same small model in three forms: a part def with two attributes, one part usage, one connection, one requirement and a satisfy. Each form also needs the same supporting records: a package, an enclosing part def `Station`, and a port at each end of the connection.

### A. Line-oriented node and edge form

Records are addressed by name (section 7). This is the default for reads and writes. Names are case-sensitive, so `Pump` and `pump` differ.

```text
package Plant in /
part-def Pump in Plant
attribute flowRate : ScalarValues::Real in Pump value=12.5
attribute mass : ScalarValues::Real in Pump value=4.2
port inlet in Pump
part-def Station in Plant
port supply in Station
part pump : Pump in Station
connect supply -> pump.inlet in Station
requirement minFlow in Plant text="The pump shall deliver at least 10 L/min."
satisfy pump -> minFlow in Station
```

The same records with their stable ids, the tool form shown with `ids=true`. The ids (`p1`, `d1`, `a1` and so on) are kept short for reading.

```text
p1 package Plant in /
d1 part-def Pump in p1
a1 attribute flowRate : ScalarValues::Real in d1 value=12.5
a2 attribute mass : ScalarValues::Real in d1 value=4.2
o1 port inlet in d1
d2 part-def Station in p1
o2 port supply in d2
u1 part pump : d1 in d2
c1 connect o2 -> u1.o1 in d2
r1 requirement minFlow in p1 text="The pump shall deliver at least 10 L/min."
s1 satisfy u1 -> r1 in d2
```

There are two line shapes, each with an id form:

```text
element = kind name [":" ref] "in" owner {key=value}          name form (default)
edge    = kind ref "->" ref "in" owner {key=value}
element = id kind name [":" ref] "in" owner {key=value}       id form (ids=true)
edge    = id kind ref "->" ref "in" owner {key=value}
```

### B. JSON record form

```json
[
 {"id":"p1","kind":"package","name":"Plant","owner":"/"},
 {"id":"d1","kind":"part-def","name":"Pump","owner":"p1"},
 {"id":"a1","kind":"attribute","name":"flowRate","type":"ScalarValues::Real","owner":"d1","props":{"value":12.5}},
 {"id":"a2","kind":"attribute","name":"mass","type":"ScalarValues::Real","owner":"d1","props":{"value":4.2}},
 {"id":"o1","kind":"port","name":"inlet","owner":"d1"},
 {"id":"d2","kind":"part-def","name":"Station","owner":"p1"},
 {"id":"o2","kind":"port","name":"supply","owner":"d2"},
 {"id":"u1","kind":"part","name":"pump","type":"d1","owner":"d2"},
 {"id":"c1","kind":"connect","from":"o2","to":"u1.o1","owner":"d2"},
 {"id":"r1","kind":"requirement","name":"minFlow","owner":"p1","props":{"text":"The pump shall deliver at least 10 L/min."}},
 {"id":"s1","kind":"satisfy","from":"u1","to":"r1","owner":"d2"}
]
```

### C. SysML-like keyword form

```sysml
package <p1> Plant {
  part def <d1> Pump {
    attribute <a1> flowRate : ScalarValues::Real = 12.5;
    attribute <a2> mass : ScalarValues::Real = 4.2;
    port <o1> inlet;
  }
  part def <d2> Station {
    port <o2> supply;
    part <u1> pump : Pump;
    connection <c1> connect supply to pump.inlet;
    satisfy requirement <s1> ::> minFlow by pump;
  }
  requirement <r1> minFlow {
    doc /* The pump shall deliver at least 10 L/min. */
  }
}
```

### Comparison

| Aspect | A lines | B JSON | C keyword |
|---|---|---|---|
| One record per graph item | yes | yes | no, ownership is nesting |
| Edit one thing without context | yes | yes, with a JSON-aware editor | no |
| References survive rename | yes, stored by id | yes, by id | no, by name |
| Repeated overhead | low | field names on every record | low, plus nesting |
| Easy for a person to read | good for small scopes | fair | best |
| Easy to parse strictly | very (line based) | very (off-the-shelf) | needs a full grammar |
| Familiar to modellers | partly: names | no | yes |

### Size measurement

Tokens are counted with tiktoken 0.14.0, using the `o200k_base` and `cl100k_base` encodings. Both gave the same numbers except where noted, so each is shown once. Other tokenizers may count differently. The blocks are counted as printed above, without code fences or a final newline.

| Reading the whole example | A lines, names (default) | A lines, ids | B JSON | C keyword |
|---|---|---|---|---|
| Tokens | 101 | 134 | 284 | 146 |
| Characters | 403 | 383 | 847 | 447 |

The write cost is for one change, the value of attribute `mass` from 4.2 to 4.5, in tokens (characters in brackets). Only text the writer must produce is counted; batch headers, tool-call wrappers and replies are left out.

| What the writer produces | A lines, names | A lines, ids | B JSON | C keyword |
|---|---|---|---|---|
| One-record op | 8 (23) | 8 (16) | 18 (44) | no op form |
| Text replacement: old line and new line | 28 (106) | 34 (108) | 68 (214) | 34 (94) |

The A ops are `set Pump.mass value=4.5` by name and `set a2 value=4.5` by id. The B op is `{"op":"set","id":"a2","props":{"value":4.5}}`. A replacement line is counted without its indentation or trailing comma.

**Id form against name form.** "Short" is the form shown above, with an owner written by its own name, even where a still shorter path would be unique. "Fully qualified" writes every path from the root, such as `Plant::Pump` and `Plant::Station.pump.inlet`, including each record's own path in place of its name. The line shape does not need that last part: with only the references written from the root, the read is 131 tokens in `o200k_base` (135 in `cl100k_base`).

| | Id form | Name form, short | Name form, fully qualified |
|---|---|---|---|
| Read the whole example | 134 | 101 | 155 |
| Write one value | 8, `set a2 value=4.5` | 8, `set Pump.mass value=4.5` | 10, `set Plant::Pump.mass value=4.5` |

Here `mass` alone is also unique, and `set mass value=4.5` costs 7 tokens. Against a target of at most 10 tokens for a single-value write, the short name meets it (8) and the fully qualified path is exactly at the limit (10). Reads are smaller than the id form with short names (101 against 134) and larger with fully qualified paths (155 against 134).

What the numbers do and do not show:

- A in name form reads smaller than C (101 against 146 tokens); the id view (134) is only a little smaller than C.
- B is about twice the size of the A id view to read (284 against 134 tokens).
- Writing the whole block again would cost about as much as reading it, far more than either small write.
- The small write comes from an op that addresses one record, not from shorter lines: replacing the text of a line costs 28 tokens or more in every form.
- One small example is not a benchmark. Counts on realistic desk reads and writes are still needed before the first release (section 14, items 12 and 17).

## 6. Recommendation

The candidates are scored against the three primary requirements: 3 is best, 1 is worst. The scores are judgements from this one example and the syntax properties in section 5.

| Primary requirement (priority) | A lines | B JSON | C keyword | Best |
|---|---|---|---|---|
| Token efficiency (1) | **3**: 101 tokens to read by name (134 with ids), 8 to write the change | **1**: 284 to read, 18 to write | **2**: 146 to read; no op form, so 34 to replace a line | A |
| Accuracy (2) | **3**: line based; names resolve to stable ids at a checked base revision, and an ambiguous name is refused | **3**: the same records and ops, read by any JSON parser | **1**: references by name with no stored id, ownership by nesting, text edits with no base revision | A and B |
| Grammar standards (3) | **1**: a new grammar, to be specified and tested from nothing | **3**: JSON (RFC 8259) with JSON Schema; only the record meanings are new | **2**: familiar SysML v2 keywords, but the subset would still need its own specification | B |

Form A wins on token efficiency, shares first place on accuracy and is last on grammar standards. The requirements are in priority order, so A is the native form, and its weak score is work to do: a published grammar and a conformance suite (section 12). B keeps the standards strength as an exact encoding of A. B writes the change in fewer tokens than C (18 against 34) but ranks below it on token efficiency, because it takes about twice as many to read. The choice between A and C rests mainly on writes and accuracy.

**Decided: form A, one element or one typed edge per line, is the native form for reads and writes. Agents address records by name; the graph keys them by stable id. Form B is its exact, mechanical JSON encoding of the same records and ops, for tool interfaces. Op batches are typed op lines (or the same ops in JSON) against a base revision. SysML v2 stays the exchange form and is not used as the edit form.**

Form A is adopted now. Before the first release, token counts on realistic reads and writes, edit success rate and refusal recovery are also measured on the systems and circuits profiles, comparing A with forms B and C. No numeric pass thresholds are set for that comparison.

JSON is justified only as an encoding: agent tool calls and service APIs already carry JSON and can validate it against a schema. It is the tool encoding, so it keeps stable ids. It adds no meaning of its own, and a conformance test must show that A to B to A is identical in the id form. An op in JSON is an object with `op` and the same field names as a record, as in the example in section 5 (draft).

How the recommendation meets each issue requirement:

| Requirement | How the recommendation meets it |
|---|---|
| R1 graph-native | A line is a record. Ownership and typing are fields; every other relationship is an edge line, with its own stable id in the graph. |
| R2 agent-friendly | Two record shapes and seven op verbs, no nesting or indentation, references by name. A wrong line can be named and replaced alone. |
| R3 op-based writes | An op is a verb followed by a record, or by a reference with any assignments or new owner it needs, so writing reuses the reading syntax. |
| R4 lossless round trip | Records hold what SysML v2 needs to print; ids go out as short names. Section 13 lists what is not yet lossless. |
| R5 token-efficient reads | Replies are slim lines; depth, scope and profile filters bound them. |
| R6 versioned | Each document, reply and batch declares core and profile versions in its header line. |
| R7 one core, many desks | Line shapes and verbs are core; kind words and property keys are profile vocabulary. |
| R8 cross-desk edges | `@desk/name` is written the same way in every edge, on every desk, and stored as the far stable id. |

Form C is rejected as the edit form because its ownership is by nesting and its text has no ops, base revision or binding of names to stable ids, which makes editing costly and unsafe. It remains the right output at the desk boundary.

The main cost of A is that it is new: people and models know SysML v2 and JSON, and nobody knows this yet. The grammar must stay small enough to state in full inside an agent's instructions.

## 7. Abstract syntax (core graph schema)

### Element record

| Field | Required | Notes |
|---|---|---|
| `id` | yes | Stable id, unique on the desk. |
| `kind` | yes | From the core or a declared profile; `profile.kind` when two profiles clash. |
| `name` | no | `_` in form A when unnamed. Quoted `'like this'` if it has spaces or punctuation. |
| `owner` | yes | One element id, or `/`. Ownership is a tree; cycles are refused. |
| `type` | no | A reference to the defining element or a library element. |
| `mult` | no | Multiplicity, such as `"4"` or `"0..*"`, where a profile allows it. |
| `props` | no | Map of name to typed value. Documentation is the property `doc`. |
| `ord` | no | Order among siblings, only where a profile says order has meaning. |
| `retired` | engine | Set by `retire` and `unlink`, cleared by `revive`. |
| `changedRev` | engine | Last revision that changed this record. |

### Edge record

| Field | Required | Notes |
|---|---|---|
| `id` | yes | Same id space as elements. |
| `kind` | yes | Edge kind from the core or a profile. |
| `from`, `to` | yes | References, stored as ids. Direction is defined by the edge kind. |
| `owner` | yes | The element the relationship is declared in. |
| `name`, `type`, `props` | no | Written as `name=`, `type=` and `key=value` in form A. |
| `retired`, `changedRev` | engine | As for elements. |
| `seenRev` | engine | Cross-desk edges only (section 11). |

Ownership and typing are stored as fields (`owner`, `type`, and profile fields such as `specializes` or `redefines`). They are graph edges in meaning, identified by the record and the field, and need no id of their own. The same holds for references written inside an expression: the engine derives them, so that they are traversed, checked and rebased like other references.

A relationship that joins more than two ends (a circuit net, an n-ary connection) is an element, with one edge per end.

### Values and text form

- Values are JSON literals: strings in double quotes, numbers, `true`, `false`, `null`, arrays. Line breaks inside a string are escaped, so a record is always one line.
- A quantity is written as a value plus a separate `unit` property, for example `value=4.2 unit="kg"`.
- An expression is a string in which model references are written in braces, for example `expr="{pump.flowRate} >= 10"` (`{u1.a1}` in the id form). The graph stores ids; current names are printed on reads and at export, so a rename does not break the expression.
- A line starting with `#` is a header or comment line. Model comments are `note` elements, not `#` lines.

### References

In the default name form a reference is written as follows.

| Form | Example | Meaning |
|---|---|---|
| name path | `minFlow`, `Plant::Pump.flowRate` | A record on this desk. |
| path through a usage | `pump.inlet` | Port `inlet` as seen through part `pump`. |
| ordinal | `mass~2` | The second of several siblings with the same name. |
| edge address | `satisfy(pump -> minFlow)` | An edge, by kind and ends. |
| stable id | `~u1`, `~u1.o1` | Tool form: a record, or an id path, by id. |
| library name | `ScalarValues::Real` | An element of a standard library, not stored on the desk. |
| desk-qualified | `@circuits/Q1`, `@circuits/~q1` | A record on another desk (section 11). |
| batch alias | `$pw` | A record added by this batch (section 9). |

Paths through a usage are needed because two usages of one definition share the definition's ports. A path is the graph's way to say which one is meant.

In an id-form document or batch (`ids=true` in its header) each line starts with the record's id and a bare word in a reference is an id, as in `u1.o1` or `@circuits/q1`.

### Name addressing

**Name form is the default for agent reads and writes, on every desk.** Stable ids stay in the graph as the internal identity: reserved for ever, used to store cross-desk links, to revive and to keep history, and shown only on request. This governs agent reads, writes and replies. Exchange files still carry ids (section 13).

**Paths.** A record's address is its name path: the names of its owners and its own, joined by the profile's separators. The core accepts `::`, `.` and `/` as separators, as the profile defines. A name that is not a plain or hyphenated word (or a number after the first segment) is quoted `'like this'`.

**Shortest unique path.** A path may be shortened to the shortest suffix that is unique on the desk at the base revision, or to any longer one, and output prints the shortest. A path equal to a record's whole path from the root names that record, even if it is also the end of a longer path. A path through a usage keeps the usage, and a profile may require a minimum suffix.

**Resolution.** A name resolves to a stable id at the batch's base revision (for a read, at the revision read), and the graph stores ids. In a batch, records added by the same batch are also addressable, by alias or path; a path that matches both an old and a new record is ambiguous. A rename inside a batch does not change what the other ops in that batch mean. A `::` path may also be a library name; if it matches both a library element and a desk record, it is ambiguous.

**Edges.** An edge is addressed by its own name if it has one, otherwise by kind and ends: `satisfy(Station.pump -> Plant.minFlow)`. If several edges share kind and ends, prefix the owner (`Station.satisfy(pump -> minFlow)`) or add an ordinal (`satisfy(pump -> minFlow)~2`). An edge address writes the kind without a profile prefix. An edge line in name form starts with the edge kind.

**Unnamed records and collisions.** A line shows `_` for an unnamed record. The record is addressed by the profile's fallback: a generated slug, an ordinal among siblings (`_~1`, `name~2`, counted from 1 in creation order), or the explicit id.

**Ids on request.** The read option `ids=true` leads each record line with its id; the batch header field `ids=true` does the same for the reply, refusals included. Default output has no ids.

**Tool form.** `~id` addresses a record by stable id, including a retired record for `revive`. Tools may send it; it is never printed unless ids are requested.

**Refusals.** Each names what to change:

- `ambiguous-name`: the reply lists the candidate paths, and their ids only if ids were requested.
- `name-not-found`: nothing matches the path.
- `name-renamed`: because of a rename since the base revision, the name does not mean the same record at the base and at the current revision. The reply gives the current name, and the id only on request.
- The other codes in section 9 still apply.

**Profile naming rules.** A profile declares which property is the name, the separators it accepts and prints, the scope in which names are unique, and the fallback. The rules below are proposed; *inferred* marks what was not directly observed in the product.

| Desk | Name and natural address | Where names can collide | Fallback |
|---|---|---|---|
| Systems (SysMLEdge) | SysML qualified name, `Plant::Pump.flowRate`: `::` between namespaces, `.` through usages (proposed: input accepts either between the names of one path) | names and short names are unique only within one namespace, so a short path may be ambiguous; some elements are unnamed | shortest unique qualified name, else the id form |
| Circuits (Copperleaf), profile mapping *inferred* | reference designator `Q1`, pin by number `Q1.3`, net name `MOTOR_LOW`; power and virtual symbols start with `#` and are quoted | generated net names (`Net-(...)`, `unconnected-(...)`) are not stable | for generated nets, a generated slug or the id |
| Mechanisms (Solidleaf) | assembly and occurrence path, then feature or joint, `pumpHead/shaft.sealSeat` (separators *inferred*) | occurrence and joint names may repeat across assemblies (*inferred*) | full occurrence path, ordinal among same-named siblings, or the id |
| Cited element data (Datumleaf) | element, property and, for a cited value, source, `example.part/vref.tempco`; typed references for part, parameter, source, spec, grade and orderable | a bare part id, manufacturer part number or family may match several; the product refuses `ambiguous_node` with candidates | typed or scoped path, else the id |
| Documents (Endleaf) | section title or label, `pumpReport/Method`; paragraph by section and position, `pumpReport/Method/p2` (*inferred*), always with its section | duplicate headings under one parent; paragraphs have no natural name | ordinal or label, or the id |
| Shared agent working memory (Atelier) | session name (by convention `project-<repo-slug>`), then the row, ticket or handover | rows have ids and handles and often a title or subject key, but no guaranteed unique name; tickets and handovers have no natural name (*inferred*) | slug from the title or subject, ordinal by kind within the session (`note~1`), or the id |
| Platform model | as systems (*inferred*) | as systems | as systems |

A batch that names records in several ways (syntax only: the lines do not all apply to the example model):

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 caller="design-agent" via="chat"
set Plant::Pump.mass value=4.5
set ~a1 value=14.0
set mass~2 value=1.5
unlink Station.satisfy(Station.pump -> Plant.minFlow)
unlink satisfy(pump -> minFlow)~2
link allocate Plant::driveCurrent -> @circuits/~q1 in Plant
```

### Id rules

- Characters: a letter or `_`, then letters, digits or `_`. This prints as an unquoted SysML v2 short name.
- A short name already written by a user is kept and **is** the id, even if it needs quoting (`'REQ 1.2'`).
- Otherwise the desk generates one at save, unique on the desk. Generated ids are short and carry no meaning; do not parse them.
- Uniqueness is per desk. Across desks an element is identified by desk plus id.
- An id survives rename, move and retype.
- An id stays reserved for ever after its record is retired. It is never given to a different record; `revive` (section 9) brings the same record back.
- Stored references always use the id. Input and output use names; ids are accepted as `~id` and shown only on request (see Name addressing).

## 8. Core and profiles: worked example

In every line the **shape** (kind, name, type, owner, ends) and the reference forms are core. The kind words and property keys marked with a profile name are that profile's vocabulary. The trailing `#` notes in these blocks are for the reader of this note and are not part of the grammar. All blocks are in name form.

### Systems desk

```text
#doc g=0.1 profiles=sys/0.1 desk=systems rev=42
package Plant in /                                          # sys: package
part-def Pump in Plant                                      # sys: part-def
attribute flowRate : ScalarValues::Real in Pump value=12.5  # sys: attribute, value
part-def Station in Plant                                   # sys: part-def
part pump : Pump in Station                                 # sys: part
requirement minFlow in Plant text="At least 10 L/min."      # sys: requirement, text
constraint flowOk in minFlow expr="{pump.flowRate} >= 10"   # sys: constraint, expr
satisfy pump -> minFlow in Station                          # core: satisfy
requirement driveCurrent in Plant text="Drive the motor."   # sys: requirement, text
requirement noLeak in Plant text="No leak at the shaft."    # sys: requirement, text
allocate driveCurrent -> @circuits/Q1 in Plant              # core: allocate, cross-desk
satisfy @mechanisms/shaftSeal -> noLeak in Plant            # core: satisfy, cross-desk
```

The `allocate` line says a systems requirement is allocated to a part on the circuits desk. The last line says a part on the mechanisms desk satisfies a systems requirement. Both edges are stored on the systems desk only.

### Circuits desk

```text
#doc g=0.1 profiles=ckt/0.1 desk=circuits rev=17
board driver in /                                                     # ckt: board
footprint SOT23 in /                                                  # ckt: footprint
part Q1 in driver value="NMOS" footprint=SOT23                        # ckt: part, value, footprint
pin 3 in Q1 label="drain"                                             # ckt: pin, named by number
part J1 in driver value="motor connector"                             # ckt: part
pin 1 in J1                                                           # ckt: pin
net MOTOR_LOW in driver role="switched" roleSource="declared"         # ckt: net, role
on-net Q1.3 -> MOTOR_LOW in MOTOR_LOW                                 # ckt: on-net
on-net J1.1 -> MOTOR_LOW in MOTOR_LOW                                 # ckt: on-net
group powerStage in driver                                            # core: group
relates powerStage -> Q1 in driver                                    # core: relates
```

A pin keeps its part in its address (`Q1.3`). The profile states that a net's role is stored on the net. A declared role outranks an inferred one, and an inferred role must name its evidence (`roleSource="inferred" evidence="..."`). A profile property whose value is a reference (`footprint=SOT23`) is declared as such in the profile, so that it is checked and rebased like any other reference.

### Mechanisms desk

```text
#doc g=0.1 profiles=mech/0.1 desk=mechanisms rev=9
assembly pumpHead in /                                         # mech: assembly
part shaft in pumpHead                                         # mech: part
part shaftSeal in pumpHead                                     # mech: part
face sealSeat in shaft                                         # mech: face
face sealBore in shaftSeal                                     # mech: face
mate sealBore -> sealSeat in pumpHead mateType="concentric"    # mech: mate, mateType
sketch sealProfile in shaftSeal                                # mech: sketch
note _ in shaftSeal doc="Seal material still to be chosen."    # core: note, doc
```

The full address of the seat is `pumpHead/shaft.sealSeat`; `sealSeat` is enough while it is unique. The unnamed note is `shaftSeal._`.

### Documents desk

```text
#doc g=0.1 profiles=doc/0.1 desk=documents rev=4
document pumpReport in /                                           # doc: document
section design in pumpReport title="Design" ord=1                  # doc: section, title
section Method in pumpReport ord=2                                 # doc: section
paragraph p1 in Method text="The pump is tested at rated speed."   # doc: paragraph, by position
paragraph p2 in Method text="The seal is checked for leaks."       # doc: paragraph, by position
bib-item iso10303 in pumpReport title="ISO 10303"                  # doc: bib-item
cites design -> iso10303 in design                                 # doc: cites
relates Method/p2 -> @systems/noLeak in Method                     # core: relates, cross-desk
```

The name of a paragraph here is its position in the section, not the part id the desk stores for it.

### Shared working memory desk

```text
#doc g=0.1 profiles=mem/0.1 desk=memory rev=8
session project-example-repo in /                                             # mem: session
task parser-plan in project-example-repo title="Parser plan"                  # mem: row, slug from its title
note _ in project-example-repo text="Examples still need a check."            # core: note, address note~1
ticket fix-revive-example in project-example-repo title="Fix revive example"  # mem: ticket, slug
handover _ in project-example-repo text="Next: check the grammar."            # mem: handover, address handover~1
relates project-example-repo/note~1 -> parser-plan in project-example-repo    # core: relates
```

An agent that knows only the core can read all five: it can walk ownership, follow edges, rename, move, set a property and link across desks. It needs the profile to know which kinds and properties are allowed and how records are named.

## 9. Operation batches

### Shape

A batch is a header line and 1 to 100 op lines.

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 key="7f3a" caller="design-agent" via="chat" intent="add pump power"
```

| Header field | Required | Meaning |
|---|---|---|
| `g`, `profiles` | yes | Core and profile versions the batch was written against. |
| `desk` | yes | Target desk. |
| `base` | yes | Revision the writer read. |
| `key` | no | Idempotency key. |
| `caller`, `via`, `intent` | `caller` and `via` yes | Who proposed it, how it was made, and why. Recorded with the proposal. |
| `onStale` | no | `refuse` (default) or `rebase`. |
| `ids` | no | `true` for an id-form batch with ids in the reply; default `false`. |

### Ops

| Op | Form | Effect |
|---|---|---|
| `add` | `add <element line>` | Create an element. |
| `set` | `set <ref> key=value ...` | Change `name`, `type`, `mult`, `from`, `to`, `ord` or properties. `key=null` removes an optional one. |
| `link` | `link <edge line>` | Create an edge. |
| `unlink` | `unlink <edge ref>` | Retire an edge. |
| `move` | `move <ref> in <owner>` | Change owner; the id is unchanged. |
| `retire` | `retire <element ref>` | Retire an element and everything it owns. |
| `revive` | `revive <ref>` | Restore a retired element or edge. |

Rename is `set <ref> name=...`. Retype is `set <ref> type=...`. There is no separate delete: a retired record leaves default reads and exports, and its history stays in the op log.

A new record may have a batch-local alias `$x`; in an id-form batch it may instead use an id the writer chooses (never used before on the desk). The reply maps each alias to its path, or to its assigned id if ids were requested. A name that is a reserved word in an exchange format is quoted automatically on output; the writer does not need to know.

### Revive

Any writer, including a client, may revive a retired element or edge. `revive <ref>` restores it under the same id with the content it had when it was retired. A name in `revive` is looked up among retired records, by the path each had when retired; `~id` also works.

- Reviving an element also restores the descendants and owned edges that were retired with it by the same `retire` op. Descendants retired earlier by a separate op stay retired.
- Edges that referred to it and were unlinked before it was retired are not restored; revive them separately if needed.
- The record must exist (`name-not-found`, or `unknown-id` for an id) and must be retired (`not-retired`).
- The end-of-batch checks apply, including dangling references and name clashes. An element whose owner is retired is refused unless the same batch also revives the owner, or moves the revived element to a live owner.
- `add` or `link` with a retired id is refused; use `revive` or choose another id.
- Incoming cross-desk links stop showing `retired` once their target is revived; they may then show as `suspect`.

For example, after a save that retired `pump` and unlinked its `satisfy` edge, this batch brings both back:

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=44 caller="design-agent" via="chat" intent="restore the pump usage"
revive pump
revive satisfy(pump -> minFlow)
```

### Application

- A batch is atomic: all ops apply or none.
- Ops apply in order, but references and profile rules are checked once, at the end of the batch. An op may refer to a record added later in the same batch.
- A batch may refer only to saved records or to records it creates itself, never to records staged in another unsaved batch.
- After the end-of-batch check no live record on the desk may refer to a retired or missing local record. To retire an element, the batch must also unlink or repoint what refers to it. Incoming links from other desks do not block it (section 11).
- Retrying an identical batch does not stage it twice; the first reply is returned, even if the desk has moved on, because this is answered before the stale check. The same `key` with different content is refused.
- A successful batch is **staged**, not saved. A person saves; the save commits the staged ops as one transaction and produces the next desk revision. A content hash of the graph is stored beside the revision for checks; it is not the revision id.
- The stale-base rule is applied again at save. If the desk revision changed since staging, the save refuses the batch as `stale-base`, or rebases it if it has `onStale=rebase`.
- A dry run checks the batch and returns the same reply without staging. The reply lists elements and relationships added, changed and removed, references updated and affected links, stays under 8 KB, and never contains whole files.

### Success

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 key="7f3a" caller="design-agent" via="chat" intent="add pump power"
add $pw attribute power : ScalarValues::Real in Pump value=150 unit="W"
set flowRate value=14.0
link $al allocate $pw -> @circuits/Q1 in Plant
```

```text
#staged desk=systems base=42 dryRun=false
alias $pw=power $al=allocate(power -> @circuits/Q1)
+ attribute power : ScalarValues::Real in Pump value=150 unit="W"
~ flowRate value: 12.5 -> 14.0
+ allocate power -> @circuits/Q1 in Plant
# affected: satisfy(pump -> minFlow), flowOk (reads pump.flowRate)
```

### Refusal

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 caller="design-agent" via="chat"
retire pump
set Pump name="Circulator"
```

```text
!refused desk=systems base=42 staged=nothing
op=1 ref=pump feature=retired code=dangling-ref fix="satisfy(pump -> minFlow) and flowOk still refer to pump: unlink the satisfy and retire or rewrite flowOk in this batch"
```

A name that matches more than one record is refused in the same way. Here a second attribute called `mass` exists, on a part def `Tank`:

```text
!refused desk=systems base=42 staged=nothing
op=1 ref=mass code=ambiguous-name fix="'mass' matches Pump.mass and Tank.mass: use one of these paths"
```

### Stale base and conflict

The writer read revision 42. Another save then changed the same value, so the desk is at 43. By default the batch is refused because its base is stale:

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 caller="design-agent" via="chat"
set flowRate value=14.0
```

```text
!refused desk=systems base=42 head=43 staged=nothing
code=stale-base fix="the desk is at rev 43: read again and resend with base=43, or set onStale=rebase"
```

A writer that asks for a rebase gets a conflict, because both changed the same feature:

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 onStale=rebase caller="design-agent" via="chat"
set flowRate value=14.0
```

```text
!refused desk=systems base=42 head=43 staged=nothing
op=1 ref=flowRate feature=value code=conflict fix="flowRate value is now 13.0 (rev 43): read flowRate again and resend with base=43"
```

### Rebase

When `base` is behind, the batch is refused with `stale-base` unless the writer set `onStale=rebase`. A rebase replays the batch on the current revision. Conflicts are judged per record id and feature (`name`, `owner`, `type`, each property, retirement). Edits to different features of one element rebase cleanly. The end-of-batch checks run again, so a clean rebase can still be refused, for example for a name clash or a reference to something retired since. A rebase refuses a name that a later rename has changed (`name-renamed`); `~id` references are not affected. Nothing is merged silently.

### Refusals

Every refusal names what to change, and the op index, the reference and the feature where it concerns one op. Ids appear only if the batch asked for them. A batch reports all the refusals the desk can find, not only the first.

| Code | When | The fix tells the writer to |
|---|---|---|
| `syntax` | A line does not parse. | correct that line (column given). |
| `version` | Unsupported core or profile version. | use a listed version or migrate. |
| `batch-size` | No ops, or more than 100. | split the batch. |
| `stale-base` | `base` is behind and `onStale` is not `rebase`. | read again and resend, or set `onStale=rebase`. |
| `conflict` | Rebase found the same record and feature changed. | read the named record and resend. |
| `unknown-id` | An id (`~id`, or any id in an id-form batch) or alias does not exist among saved records and this batch's own. | use an existing one, or add it in this batch. |
| `ambiguous-name` | A path or edge address matches more than one record. | use one of the listed paths, an ordinal or `~id`. |
| `name-not-found` | A path matches nothing at the base revision, nor among the batch's own records. | correct the path, or add the record in this batch. |
| `name-renamed` | A rename since the base revision means the name does not mean the same record at the base and now. | read again and use the current name. |
| `duplicate-id` | An added id is in use or was retired. | pick another id or use an alias; for a retired record, use `revive`. |
| `not-retired` | `revive` names a live record. | drop the op. |
| `dangling-ref` | A live record would refer to a retired or missing one. | unlink or repoint the named records. |
| `name-clash` | Two siblings would share a name or short name where the profile requires unique names. | choose another name. |
| `profile` | A profile rule is broken. | follow the rule named in the message. |
| `far-missing` | A new cross-desk edge points at nothing. | check the desk and name. |
| `far-retired` | A new cross-desk edge points at a retired record. | link to its replacement. |
| `far-denied` | The caller cannot see the far record. | obtain access or drop the link. |
| `key-reused` | An idempotency key was reused with different content. | use a new key. |

### History and undo

History is the op log. Undo commits the inverse batch of the latest save as a new revision; it does not erase anything. The inverse of `retire` or `unlink` is `revive`; the inverse of `revive` is `retire`, or `unlink` for an edge.

## 10. Reads

A read names a scope and gets back lines of form A, in name form, or the JSON encoding. JSON is the tool encoding and carries ids, so choosing it counts as asking for them.

| Parameter | Values | Default |
|---|---|---|
| `scope` | `element`, `subtree`, `neighbourhood` | `element` |
| `ref` | root record of the scope, as a name path or `~id` | `/` for `subtree` |
| `depth` | ownership levels for `subtree`, edge hops for `neighbourhood` | 1 |
| `profile` | keep only these profiles' kinds and properties, plus the core | all |
| `fields` | `slim` or `full` (`full` adds long text and engine fields) | `slim` |
| `limit`, `cursor` | paging | desk default |
| `ids` | `true` leads each record line with its stable id | `false` |
| `asOf` | revision | current |

```text
read scope=neighbourhood ref=pump depth=1
```

```text
#doc g=0.1 profiles=sys/0.1 desk=systems rev=42
part pump : Pump in Station
satisfy pump -> minFlow in Station
stub part-def Pump
stub requirement minFlow
```

The same read with `ids=true`:

```text
#doc g=0.1 profiles=sys/0.1 desk=systems rev=42 ids=true
u1 part pump : d1 in d2
s1 satisfy u1 -> r1 in d2
stub d1 part-def Pump
stub r1 requirement minFlow
```

Rules:

- A `stub` line gives only the kind and name (and the id, if requested) of a record that is referred to but outside the scope. A stub is not editable text and is ignored if sent back.
- A reply always states the revision it read, which is the `base` for the next batch.
- A cursor keeps reading the revision at which it was issued, after later writes, a restart or a restore.
- A truncated reply says so and gives a cursor. It never cuts a line.
- Reading `asOf` an earlier revision returns records and cross-desk edges as they were then.

## 11. Cross-desk links

A far record is written `@<desk>/<path>`, where `<desk>` is the desk's stable identifier, not its display name: `@circuits/Q1.3`. The path is resolved by name on the far desk, at its current revision when the batch is checked, and the source desk stores the far stable id. Tools may write `@<desk>/~<id>`. The form is the same on every desk.

- The edge is owned by, and stored only in, the desk where it was created (the **source desk**). Nothing is written into the far desk.
- At least one end is local. The far end may be `from` or `to`, so each edge kind keeps its direction.
- Reads can traverse the link. Renaming or moving the far record does not break it; reads print the far record's current name.
- The link resolves to the current version of the far record. The source desk records the far revision seen at save (`seenRev`).
- A new link to a missing or retired far record is refused. An existing link is never deleted by a cascade.

| State on read | Meaning |
|---|---|
| (none) | The far record resolves and has not changed since `seenRev`. |
| `suspect` | The far record changed after `seenRev`. Review it. Proposed: saving the reviewed link refreshes `seenRev`. |
| `retired` | The far record is retired. |
| `deleted` | The far record no longer exists at all, for example because the far desk's data was removed. No grammar op does this; `retire` keeps the record. |
| `expired` | The far desk's session expired but can be recalled. |
| `not-visible` | The caller lacks access: the far name is withheld. |

Proposed: where no far name can be printed (`not-visible`, `deleted`), the end reads `@<desk>/_`, and the stored id is given only on request.

States are computed when read and are not stored or written by clients. A link is **current** by default. In **pinned** mode (`pin=17`) it resolves to the far record as of that revision, for baselines:

```text
allocate driveCurrent -> @circuits/Q1 in Plant seenRev=17
satisfy @mechanisms/shaftSeal -> noLeak in Plant pin=9
```

## 12. Grammar specification and versioning

### Formal specification

The normative specification of form A and its op lines is an ANTLR 4 grammar file, `grammar/SysteMirageLine.g4`. The reference parser is generated from that file. ANTLR 4 is a published grammar notation and parser generator, not a standards-body specification. Form B and the JSON ops are specified normatively by JSON Schema. Both files are to be published in this repository under the same version number; neither exists yet. Where this note and those files differ, the files win.

### Draft ANTLR 4 sketch

This is a **draft** of the core line and op forms only. Read requests and replies to batches are not covered.

**Not checked with the ANTLR tool:** no parser has been generated from this version of the sketch. As a weaker check, a throwaway recognizer (not ANTLR) used the parser rules below, with the lexer rules re-typed as regular expressions. It accepted all 17 line-form example blocks in this note (92 record and op lines, with the trailing `#` notes stripped) and 8 further valid cases, and refused 16 invalid inputs. Replies, read requests and the line-shape summary were not parsed, and neither were the JSON and SysML blocks. Such a check says nothing about how ANTLR itself treats ambiguity, token conflicts or code generation.

```antlr
grammar SysteMirageLine;

// Entry rules: document, batch, and records (record lines with no header).
document : '#doc' (SP field)* NL (line NL)* EOF ;
batch    : '#batch' (SP field)* NL (comment NL)* (op NL (comment NL)*)* EOF ;
records  : (line NL)* EOF ;

line     : record | stub | comment ;
record   : element | edge ;
// The leading id or alias is the only difference between id form and name form.
element  : (local SP)? kind SP name (SP ':' SP ref)? SP 'in' SP owner (SP assign)* ;
edge     : (local SP)? kind SP ref SP '->' SP ref SP 'in' SP owner (SP assign)* ;

op       : 'add' SP element
         | 'set' SP ref (SP assign)+
         | 'link' SP edge
         | 'unlink' SP ref
         | 'move' SP ref SP 'in' SP owner
         | 'retire' SP ref
         | 'revive' SP ref
         ;

stub     : 'stub' SP (local SP)? kind SP name ;
comment  : COMMENT ;
field    : key '=' (STRING | bare+) ;
assign   : key '=' value ;
value    : scalar | array | ref ;

local    : ident | alias ;                 // the id or alias that leads a line
owner    : '/' | ref ;
ref      : ('@' desk '/')? target ;
target   : '~' ident ('.' ident)*          // stable id, or a path of ids
         | alias
         | path
         ;
path     : edgeRef                         // name path; may end in an edge
         | first (sep step)* (sep edgeRef)?
         ;
edgeRef  : kindPart '(' ref SP '->' SP ref ')' ordinal? ;
first    : word ordinal? ;
step     : (word | NUMBER) ordinal? ;
ordinal  : '~' NUMBER ;
sep      : '::' | '.' | '/' ;
word     : plainId | HYPHENATED | QUOTED ;
name     : word | NUMBER ;                 // as written on a line; _ means unnamed
alias    : '$' plainId ;
ident    : plainId | QUOTED ;              // a stable id
kind     : kindPart ('.' kindPart)? ;      // profile.kind

// true, false, null and stub are left out of plainId, so they are reserved.
plainId  : WORD | SNAKE | LOW | keyword ;
kindPart : WORD | HYPHENATED | keyword | reserved ;
key      : WORD | SNAKE | keyword | reserved ;
keyword  : 'in' | 'add' | 'set' | 'link' | 'unlink' | 'move' | 'retire' | 'revive' ;
reserved : 'true' | 'false' | 'null' | 'stub' ;

// Desk names and unquoted header values span several tokens.
desk     : namePart+ ;
bare     : namePart | '.' | '/' | ',' ;
namePart : WORD | SNAKE | LOW | HYPHENATED | NUMBER | '-' | keyword | reserved ;

scalar   : STRING | NUMBER | 'true' | 'false' | 'null' ;
json     : scalar | array | object ;                   // an item inside an array
array    : '[' ws (json ws (',' ws json ws)*)? ']' ;
object   : '{' ws (pair ws (',' ws pair ws)*)? '}' ;   // only inside an array
pair     : STRING ws ':' ws json ;
ws       : (SP | TAB)* ;

// Lexer. The longest match wins; on a tie, a quoted literal above wins.
WORD       : ALPHA ALNUM* ;
SNAKE      : ALPHA ALNUM* '_' (ALNUM | '_')* ;
LOW        : '_' (ALNUM | '_')* ;
HYPHENATED : ALPHA (ALNUM | '_')* ('-' (ALNUM | '_')*)+ ;
NUMBER     : '-'? ('0' | [1-9] [0-9]*) ('.' [0-9]+)? ([eE] [+\-]? [0-9]+)? ;
STRING     : '"' (ESCAPE | ~["\\\u0000-\u001F])* '"' ;
QUOTED     : '\'' ('\\' ['\\] | ~['\\\u0000-\u001F])+ '\'' ;

// A '#' line, except one that starts with the word #doc or #batch.
COMMENT
  : '#'
    ( ~[bd\u0000-\u001F] REST
    | 'd' ( ~[o\u0000-\u001F] REST
          | 'o' ( ~[c\u0000-\u001F] REST | 'c' ~[ \u0000-\u001F] REST )? )?
    | 'b' ( ~[a\u0000-\u001F] REST
          | 'a' ( ~[t\u0000-\u001F] REST
                | 't' ( ~[c\u0000-\u001F] REST
                      | 'c' ( ~[h\u0000-\u001F] REST
                            | 'h' ~[ \u0000-\u001F] REST )? )? )? )?
    )?
  ;

SP  : ' ' ;
TAB : '\t' ;
NL  : '\n' ;

fragment ALPHA  : [A-Za-z] ;
fragment ALNUM  : [A-Za-z0-9] ;
fragment HEX    : [0-9A-Fa-f] ;
fragment ESCAPE : '\\' (["\\/bfnrt] | 'u' HEX HEX HEX HEX) ;
fragment REST   : ~[\u0000-\u001F]* ;
```

Spaces and line ends are tokens, so the grammar itself requires exactly one space between the parts of a line (JSON arrays may hold more) and a line feed after every line. A line is read as an edge when `->` follows the first reference after its kind, and otherwise as an element. A line that starts with the word `#doc` or `#batch` is a header, never a comment, so it is refused anywhere but first.

Rules the grammar does not state by itself. The validator checks them unless noted:

- A batch has 1 to 100 ops. The grammar accepts any number, so that the refusal can be `batch-size` rather than `syntax`.
- Aliases are valid only inside a batch.
- Which header fields are required.
- Id form and name form do not mix: a line leads with an id only under `ids=true`, and there a bare reference is an id.
- A separator or segment that the profile does not allow, and a `NUMBER` segment with a decimal point or exponent (two numeric segments in a row, such as `1.2`, must be quoted).
- A desk name uses only letters, digits, `-` and `_`. An unquoted header value may also use `.`, `/` and `,`, and nothing else.
- Any lexer or parser error refuses the input. The reference parser must turn off or override ANTLR's default error recovery.
- A record can still vary in property order, optional quoting, path length and JSON value spelling, so a canonical form for these is still to be written.

### Conformance tests

The test cases are published with the grammar and versioned with it. They run against the parser generated from `grammar/SysteMirageLine.g4`. Each case is data, so any other implementation can run it too:

- valid text and the expected records as JSON;
- records as JSON and the expected canonical text, including A to B to A;
- invalid text and the expected refusal code, line and column;
- a starting graph and a batch, with the expected result graph or refusals (stale base, conflict, dangling reference and so on);
- per profile, export and import cases against its exchange format (section 13).

A parser or desk conforms to a version when it passes every case of that version. No cases exist yet.

### Alignment with existing standards

| Standard | Where the grammar aligns | Where it does not |
|---|---|---|
| SysML v2 and KerML (OMG) | Ids print as short names; quoted names and `::` library names follow its spelling; the `sys` profile maps construct by construct (section 13). | Form A is not SysML v2 text, and covers only part of it. |
| GQL (ISO/IEC 39075) | The same property-graph model: nodes, directed edges, a kind like a label, named properties. | Not its statement syntax. A mapping to GQL graph types is not written. |
| JSON Schema (2020-12) | Specifies form B, JSON ops and profile value types. | Cannot express graph rules such as dangling references; the validator checks those. |

### Versioning

The grammar version is the core version plus the version of each profile in use, each in `MAJOR.MINOR` form following semantic versioning (a patch level covers editorial fixes only). This draft is `0.x`: anything may change.

| Change | Level |
|---|---|
| Remove or rename a kind, property, op or refusal code; change a meaning; tighten a rule so that valid data becomes invalid; change the id or reference form | major |
| Add an optional kind, property, op or refusal code; relax a rule | minor |
| Wording and examples | patch |

- Every document, read reply and batch declares `g=` and `profiles=`.
- A desk accepts batches for its current major version, and for the previous major version for 6 months after the next one is released. A deprecated construct is reported in the reply together with its replacement. Older stored graphs and history remain readable through migration.
- A writer may use any minor version the desk supports. A reader must keep properties it does not know and must not drop them on write-back.
- A major change ships with migration ops: ordinary batches that convert the graph, previewed, staged and saved by a person like any other change.
- The op log records the versions of each batch, so history stays readable.

## 13. Round trip

### SysML v2 mapping

| Core or `sys` construct | SysML v2 text |
|---|---|
| id | short name `<id>` |
| `group`, `package` | `package <id> Name { ... }` |
| `part-def`, `part` | `part def <id> Name`, `part <id> name : Type` |
| `port` | `port <id> name` |
| `attribute` with `value`, `unit` | `attribute <id> name : Type = value [unit]` |
| `owner` | nesting inside the owner's body |
| `type` | `: Type`, printed as a name |
| `mult` | `[4]`, `[0..*]` |
| `specializes`, `redefines` | `:>`, `:>>` |
| `connect` edge | `connection <id> connect a to b;` |
| `bind`, `flow` edges | `binding <id> bind a = b;`, `flow <id> from a to b;` |
| `requirement` with `text` | `requirement <id> name { doc /* text */ }` |
| `constraint` with `expr` | `constraint <id> name { expression }` (`require constraint` in a requirement) |
| `satisfy` edge | `satisfy requirement <id> ::> req by x;` |
| `allocate` edge | `allocation <id> allocate a to b;` |
| `verify` edge | `verify` inside a verification case objective |
| `derive` edge | a connection with derivation metadata |
| `depends` edge | `dependency <id> from a to b;` |
| `note`, `doc` | `comment`, `doc` |
| cross-desk reference | a qualified reference into a generated external package (below) |

**Export** prints the graph at a stated revision, carries that revision, and writes ids as short names. Each save records the revision and the generated text together.

**Import** parses text into an op batch against a named base; it never overwrites the graph directly. Records are matched by short name. A dropped or duplicated short name is reported and, where possible, matched by qualified name and kind. Text without a short name gets a generated id at save. An import retires absent records only when the writer declares it complete for a named scope, and only within that scope; the preview lists every retirement. A partial import never retires. If the text contains the id of a retired record, the import proposes an explicit `revive` op and shows it in the preview; it never assigns the old id to a different record.

**Check:** the printed text must reparse to the same live graph: same ids, kinds, names, owners, types, properties and edges. Formatting is ignored.

### Cross-desk links in exchange text

- SysML v2 export prints a cross-desk link as a qualified reference into a generated external package, one package per far desk, with one stub declaration for each referenced far record. The stub carries the far id as its short name. Metadata on the package marks it as external and names the far desk.
- Import maps references to those stubs back to the stored far id and does not store the stubs.
- Other exchange formats carry `@desk/~id` in their own extension field where one exists; otherwise the export reports the links as not carried.

The SysML v2 form of the package, stubs and metadata still needs a parser check.

### Known gaps (SysML v2)

1. **Uniqueness scope.** SysML v2 requires names and short names to be distinct within a namespace; stable ids are unique across the desk. Outside text may repeat a short name in two namespaces, and one of them must be given a new id.
2. **Short names are names.** A short name can collide with a declared name in the same namespace, so the id generator and the checks must cover both.
3. **Unnamed and implied elements.** SysML v2 implies relationships (for example specialisation of library bases) and allows unnamed elements. Implied ones are not stored; unnamed ones written in imported text need generated ids, which then appear in the next export.
4. **Constructs that may not carry a short name.** Some syntax (for example `verify` and derivation forms) needs checking to confirm the edge id survives.
5. **Order.** Where order has meaning (action sequences) it must be carried in `ord`; the rules are not yet written.
6. **Formatting and comments.** Layout is lost. `//` notes in SysML v2 are not model elements and are lost.
7. **Expressions.** Turning names into id references and back needs full name resolution, including inherited features.
8. **Metadata.** User-defined keywords and metadata annotations need a general element mapping that is not yet defined.
9. **Textual variants.** Several spellings mean the same model; export chooses one.
10. **Coverage.** The `sys` profile above is a small part of SysML v2 (no actions, states, views, variations and more). Import must refuse or report what it cannot hold, never drop it.
11. **Cross-desk links.** The external package and stubs described above are not yet verified: a parser check must confirm that the references resolve for each edge kind and that the round trip restores `@desk/~id`.

### Exchange formats per desk

| Desk | Profile | Exchange format | How ids are carried | Known gaps and status |
|---|---|---|---|---|
| Systems modelling | `sys` | SysML v2 textual notation | short names | gaps above; mapping proposed |
| Circuits | `ckt` | KiCad files or netlist | proposed: a custom field on parts; nets by name | net ids and roles may not survive a netlist; to be verified |
| Mechanisms | `mech` | STEP (ISO 10303) for geometry | to be decided | mates, sketches and design history may not be carried; structure format undecided |
| Cited element data | `data` | JSON or CSV records | proposed: `termId` is the stable id; ids as a column or field | citation locators and tree paths need a record schema |
| Documents | `doc` | Markdown or LaTeX | heading anchors or `\label`; hidden comments elsewhere | free prose is a property, not graph structure; not every item has an anchor |
| Shared working memory | `mem` | not evident | not decided | profile and format both open |
| Platform model | `plat` | SysML v2 textual notation | short names | same mapping and gaps as systems |

"Lossless" (R4) can only be claimed per desk once its mapping passes the round-trip check. None does yet.

## 14. Decisions

**Decided** marks a choice that was made explicitly; **adopted default** marks a default taken so that work can proceed; **proposed (not decided)** marks an open proposal.

1. **Decided.** Form A, the line form, is native; form B (JSON) is its exact encoding.
2. **Decided.** An id stays reserved for ever after retire.
3. **Decided.** A retired element or edge can be revived under the same id, including by a client.
4. **Decided.** A stale base revision is refused by default; a rebase happens only when the writer asks.
5. **Adopted default.** A batch may refer only to saved records or to records created in the same batch, never to records staged in another unsaved batch.
6. **Adopted default.** The core edge kinds are `relates`, `depends`, `satisfy`, `allocate` and `derive`; profiles add domain-specific edge kinds.
7. **Adopted default.** A quantity is a value plus a separate `unit` property.
8. **Adopted default.** Cross-desk links print as qualified references into generated external packages with stub declarations (section 13); the SysML v2 details still need a parser check.
9. **Adopted default.** The previous major version is accepted for 6 months after the next major version is released; older stored graphs and history remain readable through migration.
10. **Adopted default.** An import retires absent records only within a named scope that the writer declares complete, and the preview lists every retirement.
11. **Adopted default.** The platform model uses profile `plat`, a small extension of `sys`, with the same SysML v2 mapping.
12. **Adopted default.** Form A is adopted now; realistic token counts, edit success rate and refusal recovery are measured against B and C before the first release, with no numeric thresholds (section 6).
13. **Decided.** Circuits (`ckt`) is the second profile, after systems (`sys`).
14. **Decided.** An ANTLR 4 grammar file (`grammar/SysteMirageLine.g4`) is the normative specification for form A and its ops, and the reference parser is generated from it; JSON Schema specifies the JSON encoding.
15. **Decided.** Agents address records by name by default; stable ids stay internal, reserved for ever, and are shown only on request.
16. **Proposed (not decided).** Input accepts lenient spacing; output is always canonical.
17. **Proposed (not decided).** An agent benchmark, with agents doing real read and write tasks in name form and id form, is run before release.
