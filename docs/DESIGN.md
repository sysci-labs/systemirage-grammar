# A graph-native, agent-friendly modelling grammar for SysteMirage desks

## 1. Status and scope

**Draft design note for issue #1. The choices recorded in section 14 are settled; the rest of the note remains a design description.**

A SysteMirage desk holds its model as a graph. This note proposes the desk's native way to read and write that graph, for people and for AI agents. Text in an outside standard (SysML v2 for system models) is produced when the model leaves the desk.

The note covers the abstract syntax, candidate concrete syntaxes, operation batches, reads, cross-desk links, the formal grammar, versioning and round trips. It is design only: there is no parser, validator or conformance suite yet, and none of the examples has been run through a parser. The SysML v2 snippets are illustrative and still need checking with a conforming parser.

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
| R8 | Cross-desk edges | Accuracy | Grammar standards | One way to write a link to another desk's element, by stable id. | 11 |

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
| Stable id | Identifies one element or edge for its whole life, across rename and move. |
| Property | A named, typed value on an element or edge. |
| Containment | Every record has exactly one owner, forming a tree under the desk root `/`. |
| Reference | A stable id, a path of ids, a library name, or a desk-qualified id. |
| Op batch | A typed list of changes against a base revision, applied all or nothing. |
| Revision | A per-desk sequence number produced by a save. |
| Cross-desk link | An edge with one end on another desk, addressed by stable id. |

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
| Mechanisms (Solidleaf) | `mech` | part, assembly, mate or joint, sketch | STEP (ISO 10303) for geometry; structure to be decided |
| Cited element data (Datumleaf) | `data` | category term, citation with locator into a source | JSON or CSV records |
| Documents (Endleaf) | `doc` | document, section, bibliography item, citing and referring flows | Markdown or LaTeX |
| Shared agent working memory (Atelier) | `mem` | personal and shared memory, topic, access list | not evident |
| Platform model | `plat`, a small extension of `sys` | platform context, people, agents, products, graph engine, deployment hosts, connections, requirements | SysML v2 textual notation, same mapping as `sys` |

## 4. Prior art

| Source | What it gives | What it lacks for this grammar |
|---|---|---|
| SysML v2 textual notation (OMG) | A rich, standard language for system models; short names `<id>` that can carry stable ids; qualified names; a large tool-facing semantics. | Nested text, so a small change needs surrounding context. References are mostly by name, so a rename touches many places. No edit operations or base revision. Large for non-systems desks. |
| KerML (the foundation under SysML v2) | A precise abstract syntax where relationships are first-class elements; useful discipline for what is an element and what is a relationship. | A metamodel for language builders, far larger than a shared desk core needs. Its textual form has the same locality limits as SysML v2. |
| GQL (ISO/IEC 39075) and Cypher | A standard (GQL) and a widely used language (Cypher) for property graphs; pattern matching; insert, set and delete statements. | Statements are programs over patterns, not a fixed list of typed ops keyed by id, so previewing and rebasing them is harder. No profile vocabulary rules, cross-desk reference form or exchange mapping. |
| JSON Patch (RFC 6902) | A small, ordered op list (`add`, `remove`, `replace`, `move`, `copy`, `test`), applied in order. | Addresses by JSON Pointer path, including array indexes, so concurrent edits shift targets. Knows nothing of ids, edges or types. |
| JSON Merge Patch (RFC 7396) | Very compact partial updates. | Arrays are replaced whole, `null` is overloaded as removal, and there is no move, link or precondition. |
| RDF with Turtle, and property-graph line formats | One fact or one record per line; easy to generate, diff and stream. | Triples split one element over many lines and make edge properties awkward. No ownership rule, op batch or revision. |

Ideas kept: short names as id carriers (SysML v2); relationships with identity (KerML); the property-graph data model (GQL); a short typed op list (JSON Patch), addressed by id instead of by path; one record per line (line formats).

## 5. Candidate concrete syntaxes

The same small model in three forms: a part def with two attributes, one part usage, one connection, one requirement and a satisfy. The ids (`p1`, `d1`, `a1` and so on) are kept short for reading. Each form also needs the same supporting records: a package, an enclosing part def `Station`, and a port at each end of the connection.

### A. Line-oriented node and edge form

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

There are two line shapes:

```text
element = id kind name [":" ref] "in" owner {key=value}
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
| References survive rename | yes, by id | yes, by id | no, by name |
| Repeated overhead | low | field names on every record | low, plus nesting |
| Easy for a person to read | good for small scopes | fair | best |
| Easy to parse strictly | very (line based) | very (off-the-shelf) | needs a full grammar |
| Familiar to modellers | no | no | yes |

### Size measurement

Tokens are counted with tiktoken 0.14.0, using the `o200k_base` and `cl100k_base` encodings. Both gave the same numbers here, so each is shown once. Other tokenizers may count differently. The blocks are counted as printed above, without code fences or a final newline.

| Reading the whole example | A lines | B JSON | C keyword |
|---|---|---|---|
| Tokens | 134 | 284 | 146 |
| Characters | 383 | 847 | 447 |

The write cost is for one change, the value of attribute `mass` from 4.2 to 4.5, in tokens (characters in brackets). Only text the writer must produce is counted; batch headers, tool-call wrappers and replies are left out.

| What the writer produces | A lines | B JSON | C keyword |
|---|---|---|---|
| Id-addressed op | 8 (16) | 18 (44) | no op form |
| Text replacement: old line and new line | 34 (108) | 68 (214) | 34 (94) |

The A op is `set a2 value=4.5`. The B op is `{"op":"set","id":"a2","props":{"value":4.5}}`. A replacement line is counted without its indentation or trailing comma.

What the numbers do and do not show:

- A reads a little smaller than C (134 against 146 tokens). On one example this is a small gap.
- B is about twice the size of A to read (284 against 134 tokens).
- Writing the whole block again would cost about as much as reading it, far more than either small write.
- The small write comes from addressing a record by id, not from shorter lines: a text replacement costs the same in A and C.
- One small example is not a benchmark. Counts on realistic desk reads and writes are still needed before the first release (section 14, item 12).

## 6. Recommendation

The candidates are scored against the three primary requirements: 3 is best, 1 is worst. The scores are judgements from this one example and the syntax properties in section 5.

| Primary requirement (priority) | A lines | B JSON | C keyword | Best |
|---|---|---|---|---|
| Token efficiency (1) | **3**: 134 tokens to read, 8 to write the change | **1**: 284 to read, 18 to write | **2**: 146 to read; no op form, so 34 to replace a line | A |
| Accuracy (2) | **3**: line based; references and edits by id, checked against a base revision | **3**: the same records and ops, read by any JSON parser | **1**: references by name, ownership by nesting, text edits with no base revision | A and B |
| Grammar standards (3) | **1**: a new grammar, to be specified and tested from nothing | **3**: JSON (RFC 8259) with JSON Schema; only the record meanings are new | **2**: familiar SysML v2 keywords, but the subset would still need its own specification | B |

Form A wins on token efficiency, shares first place on accuracy and is last on grammar standards. The requirements are in priority order, so A is the native form, and its weak score is work to do: a published grammar and a conformance suite (section 12). B keeps the standards strength as an exact encoding of A. B writes the change in fewer tokens than C (18 against 34) but ranks below it on token efficiency, because it takes about twice as many to read. A reads only a little smaller than C, so the choice between those two rests mainly on writes and accuracy.

**Decided: form A, one element or one typed edge per line, keyed by stable id, is the native form for reads and writes. Form B is its exact, mechanical JSON encoding of the same records and ops, for tool interfaces. Op batches are typed op lines (or the same ops in JSON) against a base revision. SysML v2 stays the exchange form and is not used as the edit form.**

Form A is adopted now. Before the first release, token counts on realistic reads and writes, edit success rate and refusal recovery are also measured on the systems and circuits profiles, comparing A with forms B and C. No numeric thresholds are set.

JSON is justified only as an encoding: agent tool calls and service APIs already carry JSON and can validate it against a schema. It adds no meaning of its own, and a conformance test must show that A to B to A is identical. An op in JSON is an object with `op` and the same field names as a record, as in the example in section 5 (draft).

How the recommendation meets each issue requirement:

| Requirement | How the recommendation meets it |
|---|---|
| R1 graph-native | A line is a record. Ownership and typing are fields; every other relationship is an edge line with its own id. |
| R2 agent-friendly | Two record shapes and seven op verbs, no nesting or indentation, references by id. A wrong line can be named and replaced alone. |
| R3 op-based writes | An op is a verb followed by a record, or by an id with any assignments or new owner it needs, so writing reuses the reading syntax. |
| R4 lossless round trip | Records hold what SysML v2 needs to print; ids go out as short names. Section 13 lists what is not yet lossless. |
| R5 token-efficient reads | Replies are slim lines; depth, scope and profile filters bound them. |
| R6 versioned | Each document, reply and batch declares core and profile versions in its header line. |
| R7 one core, many desks | Line shapes and verbs are core; kind words and property keys are profile vocabulary. |
| R8 cross-desk edges | `@desk/id` is written the same way in every edge, on every desk. |

Form C is rejected as the edit form because its references are by name and its ownership is by nesting, which is what makes whole-file editing costly. It remains the right output at the desk boundary.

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
| `from`, `to` | yes | References. Direction is defined by the edge kind. |
| `owner` | yes | The element the relationship is declared in. |
| `name`, `type`, `props` | no | Written as `name=`, `type=` and `key=value` in form A. |
| `retired`, `changedRev` | engine | As for elements. |
| `seenRev` | engine | Cross-desk edges only (section 11). |

Ownership and typing are stored as fields (`owner`, `type`, and profile fields such as `specializes` or `redefines`). They are graph edges in meaning, identified by the record and the field, and need no id of their own. The same holds for references written inside an expression: the engine derives them, so that they are traversed, checked and rebased like other references.

A relationship that joins more than two ends (a circuit net, an n-ary connection) is an element, with one edge per end.

### Values and text form

- Values are JSON literals: strings in double quotes, numbers, `true`, `false`, `null`, arrays. Line breaks inside a string are escaped, so a record is always one line.
- A quantity is written as a value plus a separate `unit` property, for example `value=4.2 unit="kg"`.
- An expression is a string in which model references are written as ids in braces, for example `expr="{u1.a1} >= 10"`. Names are substituted at export, so a rename does not break the expression.
- A line starting with `#` is a header or comment line. Model comments are `note` elements, not `#` lines.

### References

| Form | Example | Meaning |
|---|---|---|
| id | `u1` | A record on this desk. |
| id path | `u1.o1` | A feature reached through a usage: port `o1` as seen through part `u1`. |
| library name | `ScalarValues::Real` | An element of a standard library, not stored on the desk. |
| desk-qualified id | `@circuits/q1` | A record on another desk (section 11). |
| batch alias | `$pw` | A record added by this batch (section 9). |

Paths are needed because two usages of one definition share the definition's ports. A path is the graph's way to say which one is meant.

### Id rules

- Characters: a letter or `_`, then letters, digits or `_`. This prints as an unquoted SysML v2 short name.
- A short name already written by a user is kept and **is** the id, even if it needs quoting (`'REQ 1.2'`).
- Otherwise the desk generates one at save, unique on the desk. Generated ids are short and carry no meaning; do not parse them.
- Uniqueness is per desk. Across desks an element is identified by desk plus id.
- An id survives rename, move and retype.
- An id stays reserved for ever after its record is retired. It is never given to a different record; `revive` (section 9) brings the same record back.
- Tools accept the id or a qualified name as input; stored references and output always use the id.

## 8. Core and profiles: worked example

In every line the **shape** (id, kind, name, type, owner, ends) and the reference forms are core. The kind words and property keys marked with a profile name are that profile's vocabulary. The trailing `#` notes in these blocks are for the reader of this note and are not part of the grammar.

### Systems desk

```text
#doc g=0.1 profiles=sys/0.1 desk=systems rev=42
p1 package Plant in /                                          # sys: package
d1 part-def Pump in p1                                         # sys: part-def
a1 attribute flowRate : ScalarValues::Real in d1 value=12.5    # sys: attribute, value
d2 part-def Station in p1                                      # sys: part-def
u1 part pump : d1 in d2                                        # sys: part
r1 requirement minFlow in p1 text="At least 10 L/min."         # sys: requirement, text
k1 constraint flowOk in r1 expr="{u1.a1} >= 10"                # sys: constraint, expr
s1 satisfy u1 -> r1 in d2                                      # core: satisfy
r2 requirement driveCurrent in p1 text="Drive the motor."      # sys: requirement, text
r3 requirement noLeak in p1 text="No leak at the shaft."       # sys: requirement, text
x1 allocate r2 -> @circuits/q1 in p1                           # core: allocate, cross-desk
x2 satisfy @mechanisms/m3 -> r3 in p1                          # core: satisfy, cross-desk
```

`x1` says a systems requirement is allocated to a part on the circuits desk. `x2` says a part on the mechanisms desk satisfies a systems requirement. Both edges are stored on the systems desk only.

### Circuits desk

```text
#doc g=0.1 profiles=ckt/0.1 desk=circuits rev=17
b1 board driver in /                                                  # ckt: board
f1 footprint SOT23 in /                                               # ckt: footprint
q1 part Q1 in b1 value="NMOS" footprint=f1                            # ckt: part, value, footprint
q1d pin drain in q1 number="3"                                        # ckt: pin, number
j1 part J1 in b1 value="motor connector"                              # ckt: part
j1a pin p1 in j1 number="1"                                           # ckt: pin
n1 net MOTOR_LOW in b1 role="switched" roleSource="declared"          # ckt: net, role
e1 on-net q1d -> n1 in n1                                             # ckt: on-net
e2 on-net j1a -> n1 in n1                                             # ckt: on-net
g1 group powerStage in b1                                             # core: group
y1 relates g1 -> q1 in b1                                             # core: relates
```

The profile states that a net's role is stored on the net. A declared role outranks an inferred one, and an inferred role must name its evidence (`roleSource="inferred" evidence="..."`). A profile property whose value is a reference (`footprint=f1`) is declared as such in the profile, so that it is checked and rebased like any other reference.

### Mechanisms desk

```text
#doc g=0.1 profiles=mech/0.1 desk=mechanisms rev=9
m1 assembly pumpHead in /                                      # mech: assembly
m2 part shaft in m1                                            # mech: part
m3 part shaftSeal in m1                                        # mech: part
h1 face sealSeat in m2                                         # mech: face
h2 face sealBore in m3                                         # mech: face
t1 mate h2 -> h1 in m1 mateType="concentric"                   # mech: mate, mateType
w1 sketch sealProfile in m3                                    # mech: sketch
n9 note _ in m3 doc="Seal material still to be chosen."        # core: note, doc
```

### Documents desk

```text
#doc g=0.1 profiles=doc/0.1 desk=documents rev=4
z1 document pumpReport in /                                    # doc: document
z2 section design in z1 title="Design" ord=1                   # doc: section, title
z3 bib-item iso10303 in z1 title="ISO 10303"                   # doc: bib-item
z4 cites z2 -> z3 in z2                                        # doc: cites
z5 relates z2 -> @systems/r3 in z2                             # core: relates, cross-desk
```

An agent that knows only the core can read all four: it can walk ownership, follow edges, rename, move, set a property and link across desks. It needs the profile to know which kinds and properties are allowed.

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

### Ops

| Op | Form | Effect |
|---|---|---|
| `add` | `add <element line>` | Create an element. |
| `set` | `set <id> key=value ...` | Change `name`, `type`, `mult`, `from`, `to`, `ord` or properties. `key=null` removes an optional one. |
| `link` | `link <edge line>` | Create an edge. |
| `unlink` | `unlink <edge id>` | Retire an edge. |
| `move` | `move <id> in <owner>` | Change owner; the id is unchanged. |
| `retire` | `retire <element id>` | Retire an element and everything it owns. |
| `revive` | `revive <id>` | Restore a retired element or edge. |

Rename is `set <id> name=...`. Retype is `set <id> type=...`. There is no separate delete: a retired record leaves default reads and exports, and its history stays in the op log.

A new record may use an id the writer chooses (never used before on the desk) or a batch-local alias `$x`. The reply maps each alias to its assigned id. A name that is a reserved word in an exchange format is quoted automatically on output; the writer does not need to know.

### Revive

Any writer, including a client, may revive a retired element or edge. `revive <id>` restores it under the same id with the content it had when it was retired.

- Reviving an element also restores the descendants and owned edges that were retired with it by the same `retire` op. Descendants retired earlier by a separate op stay retired.
- Edges that referred to it and were unlinked before it was retired are not restored; revive them separately if needed.
- The id must exist (`unknown-id`) and the record must be retired (`not-retired`).
- The end-of-batch checks apply, including dangling references and name clashes. An element whose owner is retired is refused unless the same batch also revives the owner, or moves the revived element to a live owner.
- `add` or `link` with a retired id is refused; use `revive` or choose another id.
- Incoming cross-desk links stop showing `retired` once their target is revived; they may then show as `suspect`.

For example, after a save that retired `u1` and unlinked `s1`, this batch brings both back:

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=44 caller="design-agent" via="chat" intent="restore the pump usage"
revive u1
revive s1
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
add $pw attribute power : ScalarValues::Real in d1 value=150 unit="W"
set a1 value=14.0
link $al allocate $pw -> @circuits/q1 in p1
```

```text
#staged desk=systems base=42 dryRun=false
alias $pw=g7k2 $al=g7k3
+ g7k2 attribute power : ScalarValues::Real in d1 value=150 unit="W"
~ a1 value: 12.5 -> 14.0
+ g7k3 allocate g7k2 -> @circuits/q1 in p1
# affected: s1 (satisfy r1), k1 (reads a1)
```

### Refusal

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 caller="design-agent" via="chat"
retire u1
set d1 name="Circulator"
```

```text
!refused desk=systems base=42 staged=nothing
op=1 id=u1 feature=retired code=dangling-ref fix="s1.from and k1.expr still refer to u1: unlink s1 and retire or rewrite k1 in this batch"
```

### Stale base and conflict

The writer read revision 42. Another save then changed the same value, so the desk is at 43. By default the batch is refused because its base is stale:

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 caller="design-agent" via="chat"
set a1 value=14.0
```

```text
!refused desk=systems base=42 head=43 staged=nothing
code=stale-base fix="the desk is at rev 43: read again and resend with base=43, or set onStale=rebase"
```

A writer that asks for a rebase gets a conflict, because both changed the same feature:

```text
#batch g=0.1 profiles=sys/0.1 desk=systems base=42 onStale=rebase caller="design-agent" via="chat"
set a1 value=14.0
```

```text
!refused desk=systems base=42 head=43 staged=nothing
op=1 id=a1 feature=value code=conflict fix="a1.value is now 13.0 (rev 43): read a1 again and resend with base=43"
```

### Rebase

When `base` is behind, the batch is refused with `stale-base` unless the writer set `onStale=rebase`. A rebase replays the batch on the current revision. Conflicts are judged per record id and feature (`name`, `owner`, `type`, each property, retirement). Edits to different features of one element rebase cleanly. The end-of-batch checks run again, so a clean rebase can still be refused, for example for a name clash or a reference to something retired since. Nothing is merged silently.

### Refusals

Every refusal names what to change, and the op index, record id and feature where it concerns one op. A batch reports all the refusals the desk can find, not only the first.

| Code | When | The fix tells the writer to |
|---|---|---|
| `syntax` | A line does not parse. | correct that line (column given). |
| `version` | Unsupported core or profile version. | use a listed version or migrate. |
| `batch-size` | No ops, or more than 100. | split the batch. |
| `stale-base` | `base` is behind and `onStale` is not `rebase`. | read again and resend, or set `onStale=rebase`. |
| `conflict` | Rebase found the same id and feature changed. | read the named record and resend. |
| `unknown-id` | An id or alias does not exist among saved records and this batch's own. | use an existing id, or add it in this batch. |
| `duplicate-id` | An added id is in use or was retired. | pick another id or use an alias; for a retired record, use `revive`. |
| `not-retired` | `revive` names a live record. | drop the op. |
| `dangling-ref` | A live record would refer to a retired or missing one. | unlink or repoint the named records. |
| `name-clash` | Two siblings would share a name or short name. | choose another name. |
| `profile` | A profile rule is broken. | follow the rule named in the message. |
| `far-missing` | A new cross-desk edge points at nothing. | check the desk and id. |
| `far-retired` | A new cross-desk edge points at a retired record. | link to its replacement. |
| `far-denied` | The caller cannot see the far record. | obtain access or drop the link. |
| `key-reused` | An idempotency key was reused with different content. | use a new key. |

### History and undo

History is the op log. Undo commits the inverse batch of the latest save as a new revision; it does not erase anything. The inverse of `retire` or `unlink` is `revive`; the inverse of `revive` is `retire`, or `unlink` for an edge.

## 10. Reads

A read names a scope and gets back lines of form A (or the JSON encoding).

| Parameter | Values | Default |
|---|---|---|
| `scope` | `element`, `subtree`, `neighbourhood` | `element` |
| `id` | root record of the scope | `/` for `subtree` |
| `depth` | ownership levels for `subtree`, edge hops for `neighbourhood` | 1 |
| `profile` | keep only these profiles' kinds and properties, plus the core | all |
| `fields` | `slim` or `full` (`full` adds long text and engine fields) | `slim` |
| `limit`, `cursor` | paging | desk default |
| `asOf` | revision | current |

```text
read scope=neighbourhood id=u1 depth=1
```

```text
#doc g=0.1 profiles=sys/0.1 desk=systems rev=42
u1 part pump : d1 in d2
s1 satisfy u1 -> r1 in d2
stub d1 part-def Pump
stub r1 requirement minFlow
```

Rules:

- A `stub` line gives only the id, kind and name of a record that is referred to but outside the scope. A stub is not editable text and is ignored if sent back.
- A reply always states the revision it read, which is the `base` for the next batch.
- A cursor keeps reading the revision at which it was issued, after later writes, a restart or a restore.
- A truncated reply says so and gives a cursor. It never cuts a line.
- Reading `asOf` an earlier revision returns records and cross-desk edges as they were then.

## 11. Cross-desk links

A far record is written `@<desk>/<id>`, where `<desk>` is the desk's stable identifier, not its display name. A path may follow: `@circuits/q1.q1d`. The form is the same on every desk.

- The edge is owned by, and stored only in, the desk where it was created (the **source desk**). Nothing is written into the far desk.
- At least one end is local. The far end may be `from` or `to`, so each edge kind keeps its direction.
- Reads can traverse the link. Renaming or moving the far record does not affect it.
- The link resolves to the current version of the far record. The source desk records the far revision seen at save (`seenRev`).
- A new link to a missing or retired far record is refused. An existing link is never deleted by a cascade.

| State on read | Meaning |
|---|---|
| (none) | The far record resolves and has not changed since `seenRev`. |
| `suspect` | The far record changed after `seenRev`. Review it. Proposed: saving the reviewed link refreshes `seenRev`. |
| `retired` | The far record is retired. |
| `deleted` | The far record no longer exists at all, for example because the far desk's data was removed. No grammar op does this; `retire` keeps the record. |
| `expired` | The far desk's session expired but can be recalled. |
| `not-visible` | The caller lacks access: only the id is shown. |

States are computed when read and are not stored or written by clients. A link is **current** by default. In **pinned** mode (`pin=17`) it resolves to the far record as of that revision, for baselines:

```text
x1 allocate r2 -> @circuits/q1 in p1 seenRev=17
x3 satisfy @mechanisms/m3 -> r3 in p1 pin=9
```

## 12. Grammar specification and versioning

### Formal specification

The normative specification of form A and its op lines is an ANTLR 4 grammar file, `grammar/SysteMirageLine.g4`. The reference parser is generated from that file. ANTLR 4 is a published grammar notation and parser generator, not a standards-body specification. Form B and the JSON ops are specified normatively by JSON Schema. Both files are to be published in this repository under the same version number; neither exists yet. Where this note and those files differ, the files win.

### Draft ANTLR 4 sketch

This is a **draft** of the core line and op forms only. It has not been checked with the ANTLR tool: no parser has been generated from it and no example has been parsed with it. Read requests and replies to batches are not covered.

```antlr
grammar SysteMirageLine;

// Entry rules: document, batch, and records (record lines with no header).
document : '#doc' (SP field)* NL (line NL)* EOF ;
batch    : '#batch' (SP field)* NL (comment NL)* (op NL (comment NL)*)* EOF ;
records  : (line NL)* EOF ;

line     : record | stub | comment ;
record   : element | edge ;
element  : local SP kind SP ident (SP ':' SP ref)? SP 'in' SP owner (SP assign)* ;
edge     : local SP kind SP ref SP '->' SP ref SP 'in' SP owner (SP assign)* ;

op       : 'add' SP element
         | 'set' SP local (SP assign)+
         | 'link' SP edge
         | 'unlink' SP local
         | 'move' SP local SP 'in' SP owner
         | 'retire' SP local
         | 'revive' SP ident
         ;

stub     : 'stub' SP ident SP kind SP ident ;
comment  : COMMENT ;
field    : key '=' (STRING | bare+) ;
assign   : key '=' value ;
value    : scalar | array | ref ;

local    : ident | alias ;                 // a record on this desk
owner    : '/' | local ;
ref      : ('@' desk '/')? ident ('.' ident)*
         | alias
         | library
         ;
library  : plainId ('::' plainId)+ ;
alias    : '$' plainId ;
ident    : plainId | QUOTED ;              // an id or a name; _ means unnamed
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
HYPHENATED : ALPHA ALNUM* ('-' ALNUM*)+ ;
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

Spaces and line ends are tokens, so the grammar itself requires exactly one space between the parts of a line (JSON arrays may hold more) and a line feed after every line. A line is read as an edge when `->` follows its first reference, and otherwise as an element. A line that starts with the word `#doc` or `#batch` is a header, never a comment, so it is refused anywhere but first.

Rules the grammar does not state by itself. The validator checks them unless noted:

- A batch has 1 to 100 ops. The grammar accepts any number, so that the refusal can be `batch-size` rather than `syntax`.
- Aliases are valid only inside a batch.
- Which header fields are required.
- A desk name uses only letters, digits, `-` and `_`. An unquoted header value may also use `.`, `/` and `,`, and nothing else.
- Any lexer or parser error refuses the input. The reference parser must turn off or override ANTLR's default error recovery.
- A record can still vary in property order, optional quoting and JSON value spelling, so a canonical form for these is still to be written.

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
- Import maps references to those stubs back to `@desk/id` and does not store the stubs.
- Other exchange formats carry `@desk/id` in their own extension field where one exists; otherwise the export reports the links as not carried.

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
11. **Cross-desk links.** The external package and stubs described above are not yet verified: a parser check must confirm that the references resolve for each edge kind and that the round trip restores `@desk/id`.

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

**Decided** marks a choice that was made explicitly; **adopted default** marks a default taken so that work can proceed.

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
