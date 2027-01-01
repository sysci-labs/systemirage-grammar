package SysteMirageGrammarStructure {
    private import ScalarValues::*;

    enum def OnStale { enum refuse; enum rebase; }

    part def StableId {
        attribute value : String;
        attribute reserved : Boolean = true;
    }
    part def Revision {
        attribute number : Integer;
        attribute graphHash : String;
    }
    part def GraphRecord {
        part id : StableId;
        attribute kind : String;
        attribute displayName : String[0..1];
        attribute retired : Boolean = false;
        ref changedRev : Revision[0..1];
    }
    part def Element :> GraphRecord {
        ref owner : Element[0..1];
        attribute typeRef : String[0..1];
        attribute multiplicity : String[0..1];
        attribute ordering : Integer[0..1];
    }
    part def TypedEdge :> GraphRecord {
        attribute source : String;
        attribute target : String;
        ref owner : Element;
        attribute seenRev : Integer[0..1];
        attribute pin : Integer[0..1];
    }
    part def Property {
        attribute propertyName : String;
        attribute valueText : String;
        attribute unit : String[0..1];
    }
    abstract part def Op;
    part def AddOp :> Op { part record : Element; }
    part def SetOp :> Op { ref targetId : StableId; part assignments : Property[*]; }
    part def LinkOp :> Op { part record : TypedEdge; }
    part def UnlinkOp :> Op { ref targetId : StableId; }
    part def MoveOp :> Op { ref targetId : StableId; attribute newOwner : String; }
    part def RetireOp :> Op { ref targetId : StableId; }
    part def ReviveOp :> Op { ref targetId : StableId; }

    abstract part def ExchangeCodec {
        attribute exchangeFormat : String;
        attribute version : String;
    }
    part def SysmlV2Codec :> ExchangeCodec {
        attribute :>> exchangeFormat = "SysML v2 text";
    }
    part def CircuitsCodec :> ExchangeCodec {
        attribute :>> exchangeFormat = "KiCad files or netlist";
    }
    abstract part def Profile {
        attribute profileName : String;
        attribute version : String;
        attribute elementKinds : String[*];
        attribute edgeKinds : String[*];
        attribute propertyRules : String[*];
        attribute validationRules : String[*];
        part codec : ExchangeCodec;
    }
    part def SystemsProfile :> Profile {
        attribute :>> profileName = "sys";
        part :>> codec : SysmlV2Codec;
    }
    part def CircuitsProfile :> Profile {
        attribute :>> profileName = "ckt";
        part :>> codec : CircuitsCodec;
    }
    part def OpBatch {
        attribute desk : String;
        attribute coreVersion : String;
        ref base : Revision;
        part ops : Op[1..100] ordered;
        attribute onStale : OnStale = OnStale::refuse;
        attribute idempotencyKey : String[0..1];
        attribute caller : String;
        attribute channel : String;
        attribute intent : String[0..1];
    }
    part def LineForm {
        attribute coreVersion : String;
        attribute notation = "ANTLR 4";
        part elements : Element[*];
        part edges : TypedEdge[*];
    }
    part def JsonEncoding {
        attribute coreVersion : String;
        attribute notation = "JSON Schema 2020-12";
        ref lineForm : LineForm;
    }
    part def GrammarSystem {
        part elements : Element[*];
        part edges : TypedEdge[*];
        part issuedIds : StableId[*];
        part currentRevision : Revision;
        part profiles : Profile[*];
        part lineForm : LineForm;
        part jsonEncoding : JsonEncoding;
        part exchangeCodecs : ExchangeCodec[*];
    }
    part lineForm : LineForm {
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::nativeLineForm;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::readTokenTarget;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::writeTokenTarget;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::easyToGenerate;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::uniqueParse;
        satisfy SysteMirageGrammarRequirements::grammar::grammarStandards::normativeAntlr;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing::qualifiedNames;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::idsOnRequest;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::idFormAccepted;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing::edgeAddressing;
    }
    part jsonEncoding : JsonEncoding {
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::jsonEncoding;
        satisfy SysteMirageGrammarRequirements::grammar::grammarStandards::jsonSchema;
    }
    part opBatch : OpBatch {
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::localEdits;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::validation;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::actionableErrors;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::typedOpBatches;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::revisions;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::revisions::rebaseConflicts;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::nameResolution;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::nameResolution::nameRefusals;
    }
    part systemsProfile : SystemsProfile {
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles::profileExtension;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing::profileNaming;
    }
    part circuitsProfile : CircuitsProfile {
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles::profileOrder;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing::profileNaming;
    }
    part exchangeCodec : ExchangeCodec {
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::roundTrip;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::roundTrip::sysmlFirst;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::roundTrip::scopedImportRetire;
    }
    part grammarSystem : GrammarSystem {
        satisfy SysteMirageGrammarRequirements::grammar;
        satisfy SysteMirageGrammarRequirements::grammar::tokenEfficiency::scopedReads;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::stableIds;
        satisfy SysteMirageGrammarRequirements::grammar::accuracy::stableIds::idLifecycle;
        satisfy SysteMirageGrammarRequirements::grammar::grammarStandards;
        satisfy SysteMirageGrammarRequirements::grammar::grammarStandards::conformance;
        satisfy SysteMirageGrammarRequirements::grammar::grammarStandards::versioning;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::coreGraph;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::coreEdgeKinds;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::quantities;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::crossDeskLinks;
        satisfy SysteMirageGrammarRequirements::grammar::sharedCore::crossDeskLinks::crossDeskNameResolution;
    }
}

package SysteMirageGrammarRequirements {
    requirement <'SG-R-0'> grammar {
        attribute requirementId = "SG-R-0";
        doc /* The grammar shall let AI agents, and the people working with them, read and write every SysteMirage desk model as one shared graph-native core with per-desk profiles, prioritizing token efficiency, then accuracy, then grammar standards. */
        subject grammarSubject : SysteMirageGrammarStructure::GrammarSystem;
        requirement <'SG-R-1'> tokenEfficiency {
            attribute requirementId = "SG-R-1";
            doc /* The grammar shall minimize the tokens an AI agent needs to read a model and to write a change. */
            requirement <'SG-R-4'> nativeLineForm {
                attribute requirementId = "SG-R-4";
                doc /* The grammar shall use the line form as its native syntax, with one element or one typed edge per line, addressed by name by default and by stable id on request. */
            }
            requirement <'SG-R-5'> readTokenTarget {
                attribute requirementId = "SG-R-5";
                doc /* The line form shall use no more than 134 tokens and at most half of the JSON encoding to read the shared design example, counted with o200k_base or cl100k_base. This target applies to the default shortest-name output. */
            }
            requirement <'SG-R-6'> writeTokenTarget {
                attribute requirementId = "SG-R-6";
                doc /* The line form shall write the shared example's single-value change in at most 10 tokens, excluding the batch header, counted with o200k_base or cl100k_base. */
            }
            requirement <'SG-R-7'> localEdits {
                attribute requirementId = "SG-R-7";
                doc /* The grammar shall let an agent change one element or edge by its name or id without reading or re-emitting unrelated parts of the model. */
            }
            requirement <'SG-R-8'> scopedReads {
                attribute requirementId = "SG-R-8";
                doc /* The desk shall give an agent a compact read of a chosen scope and depth, with a paging cursor when the reply is capped. */
            }
        requirement <'SG-R-34'> nameAddressing {
            attribute requirementId = "SG-R-34";
            doc /* The grammar shall let agents address every record of every desk by name by default, using the naming rules of that desk's profile. */
        requirement <'SG-R-35'> qualifiedNames {
            attribute requirementId = "SG-R-35";
            doc /* The grammar shall accept a qualified name path and any suffix of it that is unique on the desk, and shall print the shortest unique path. */
        }
        requirement <'SG-R-36'> profileNaming {
            attribute requirementId = "SG-R-36";
            doc /* Each desk profile shall define its name paths, separators, uniqueness scope and fallback for records without a name or with colliding names: a generated slug, an ordinal among siblings, or the explicit id form. */
        }
        requirement <'SG-R-42'> edgeAddressing {
            attribute requirementId = "SG-R-42";
            doc /* The grammar shall address an edge by its own name when it has one, and otherwise by its kind and its two ends, adding the owner or an ordinal when several edges share them. */
        }
        }
        }
        requirement <'SG-R-2'> accuracy {
            attribute requirementId = "SG-R-2";
            doc /* The grammar shall preserve the meaning and identity of every model across reading, writing and exchange. */
            requirement <'SG-R-9'> easyToGenerate {
                attribute requirementId = "SG-R-9";
                doc /* The grammar shall have a small, regular set of line shapes that an AI agent can generate correctly without a parser. */
            }
            requirement <'SG-R-10'> uniqueParse {
                attribute requirementId = "SG-R-10";
                doc /* The grammar shall give every valid text exactly one parse and refuse any text that does not parse. */
            }
            requirement <'SG-R-11'> validation {
                attribute requirementId = "SG-R-11";
                doc /* The desk shall validate an entire batch against the core and its profiles before staging it, staging nothing when any check fails. */
            }
            requirement <'SG-R-12'> actionableErrors {
                attribute requirementId = "SG-R-12";
                doc /* The desk shall answer every refused text or batch with the line, the name or id addressed and the rule broken, and say what to change. */
            }
            requirement <'SG-R-13'> typedOpBatches {
                attribute requirementId = "SG-R-13";
                doc /* The desk shall accept writes as atomic batches of 1 to 100 typed operations: add, set, link, unlink, move, retire and revive. */
            }
            requirement <'SG-R-14'> revisions {
                attribute requirementId = "SG-R-14";
                doc /* The desk shall record each save as the next revision and refuse a batch whose base revision is stale unless the writer explicitly asks to rebase. */
                requirement <'SG-R-15'> rebaseConflicts {
                    attribute requirementId = "SG-R-15";
                    doc /* The desk shall refuse an explicitly requested rebase when the same feature of the same record changed after the base revision. */
                }
            }
            requirement <'SG-R-16'> stableIds {
                attribute requirementId = "SG-R-16";
                doc /* The desk shall keep each element's and edge's id unchanged across rename, move and retype. */
                requirement <'SG-R-17'> idLifecycle {
                    attribute requirementId = "SG-R-17";
                    doc /* The desk shall reserve every issued id forever and revive a retired element only under its original id. */
                }
            }
            requirement <'SG-R-18'> jsonEncoding {
                attribute requirementId = "SG-R-18";
                doc /* The grammar shall provide JSON as an exact encoding that converts to and from the line form without adding, losing or reinterpreting data. */
            }
            requirement <'SG-R-19'> roundTrip {
                attribute requirementId = "SG-R-19";
                doc /* The grammar shall produce exchange text only when a model leaves a desk and round-trip each desk through its own exchange format, preserving ids and supported model content. */
                requirement <'SG-R-20'> sysmlFirst {
                    attribute requirementId = "SG-R-20";
                    doc /* The grammar shall define SysML v2 text as its first exchange format, carrying stable ids as short names. */
                }
                requirement <'SG-R-21'> scopedImportRetire {
                    attribute requirementId = "SG-R-21";
                    doc /* An import shall retire records absent from the incoming text only within a named scope declared complete, and list every retirement in its preview. */
                }
            }
        requirement <'SG-R-37'> nameResolution {
            attribute requirementId = "SG-R-37";
            doc /* The desk shall resolve each name to the stable id of the record it names at the batch's base revision, and at the revision read for a read. */
        requirement <'SG-R-38'> nameRefusals {
            attribute requirementId = "SG-R-38";
            doc /* The desk shall refuse an ambiguous name with its candidate paths, refuse a name that is not found, and when a name no longer matches because of a rename after the base revision, reply with the current name. */
        }
        }
        requirement <'SG-R-39'> idsOnRequest {
            attribute requirementId = "SG-R-39";
            doc /* The desk shall omit stable ids from default output and include them only when the reader asks for ids. */
        }
        requirement <'SG-R-40'> idFormAccepted {
            attribute requirementId = "SG-R-40";
            doc /* The grammar shall accept an explicit stable-id form wherever a name is accepted, for tools. */
        }
        }
        requirement <'SG-R-3'> grammarStandards {
            attribute requirementId = "SG-R-3";
            doc /* The grammar shall be defined by a formal, versioned and testable specification aligned with existing standards. */
            requirement <'SG-R-22'> normativeAntlr {
                attribute requirementId = "SG-R-22";
                doc /* The grammar shall specify the normative syntax of the line form and its operations as an ANTLR 4 grammar, from which the reference parser is generated. */
            }
            requirement <'SG-R-23'> jsonSchema {
                attribute requirementId = "SG-R-23";
                doc /* The grammar shall specify the JSON encoding and JSON operations with JSON Schema. */
            }
            requirement <'SG-R-24'> conformance {
                attribute requirementId = "SG-R-24";
                doc /* The grammar shall publish versioned conformance tests for parsing, canonical encoding, refusals, operations and each profile's round trip. */
            }
            requirement <'SG-R-25'> versioning {
                attribute requirementId = "SG-R-25";
                doc /* The grammar shall version its core and each profile under one semantic versioning policy and declare those versions in every document, read reply and batch. */
            }
        }
        requirement <'SG-R-26'> sharedCore {
            attribute requirementId = "SG-R-26";
            doc /* The grammar shall serve every desk through one shared core and a profile per desk. */
            requirement <'SG-R-27'> coreGraph {
                attribute requirementId = "SG-R-27";
                doc /* The grammar shall represent every desk model as a graph of elements, typed edges with their own stable ids, and ownership and typing fields. */
            }
            requirement <'SG-R-28'> coreEdgeKinds {
                attribute requirementId = "SG-R-28";
                doc /* The core shall define the edge kinds relates, depends, satisfy, allocate and derive, and a profile may add domain edge kinds. */
            }
            requirement <'SG-R-29'> quantities {
                attribute requirementId = "SG-R-29";
                doc /* The grammar shall store a quantity as a value property plus a separate unit property. */
            }
            requirement <'SG-R-30'> crossDeskLinks {
                attribute requirementId = "SG-R-30";
                doc /* The grammar shall let agents write cross-desk links by stable desk identifier and far element name, resolve the name to the far stable id, store the link by that id only on the desk where it was created. */
            requirement <'SG-R-41'> crossDeskNameResolution {
                attribute requirementId = "SG-R-41";
                doc /* The desk shall resolve a cross-desk reference written with a far name to the far stable id, and keep the stored link unchanged when the far record is renamed. */
            }
            }
            requirement <'SG-R-31'> deskProfiles {
                attribute requirementId = "SG-R-31";
                doc /* The grammar shall let each desk declare a versioned profile that adds domain vocabulary and validation rules without changing core line shapes, operations or reference forms. */
                requirement <'SG-R-32'> profileOrder {
                    attribute requirementId = "SG-R-32";
                    doc /* The grammar shall define the systems profile first and the circuits profile second. */
                }
                requirement <'SG-R-33'> profileExtension {
                    attribute requirementId = "SG-R-33";
                    doc /* A profile may extend another profile, and the platform model shall use a platform profile that extends the systems profile. */
                }
            }
        }
    }
}

package SysteMirageGrammarTraces {
    abstract connection def RequirementDerivation {
        doc /* Connects a derived requirement to the parent requirement it derives from. */
    }
    private import Requirements::*;
    #derivation connection tokenEfficiencyDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency to SysteMirageGrammarRequirements::grammar;
    #derivation connection nativeLineFormDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::nativeLineForm to SysteMirageGrammarRequirements::grammar::tokenEfficiency;
    #derivation connection readTokenTargetDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::readTokenTarget to SysteMirageGrammarRequirements::grammar::tokenEfficiency;
    #derivation connection writeTokenTargetDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::writeTokenTarget to SysteMirageGrammarRequirements::grammar::tokenEfficiency;
    #derivation connection localEditsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::localEdits to SysteMirageGrammarRequirements::grammar::tokenEfficiency;
    #derivation connection scopedReadsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::scopedReads to SysteMirageGrammarRequirements::grammar::tokenEfficiency;
    #derivation connection accuracyDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy to SysteMirageGrammarRequirements::grammar;
    #derivation connection easyToGenerateDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::easyToGenerate to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection uniqueParseDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::uniqueParse to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection validationDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::validation to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection actionableErrorsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::actionableErrors to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection typedOpBatchesDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::typedOpBatches to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection revisionsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::revisions to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection rebaseConflictsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::revisions::rebaseConflicts to SysteMirageGrammarRequirements::grammar::accuracy::revisions;
    #derivation connection stableIdsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::stableIds to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection idLifecycleDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::stableIds::idLifecycle to SysteMirageGrammarRequirements::grammar::accuracy::stableIds;
    #derivation connection jsonEncodingDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::jsonEncoding to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection roundTripDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::roundTrip to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection sysmlFirstDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::roundTrip::sysmlFirst to SysteMirageGrammarRequirements::grammar::accuracy::roundTrip;
    #derivation connection scopedImportRetireDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::roundTrip::scopedImportRetire to SysteMirageGrammarRequirements::grammar::accuracy::roundTrip;
    #derivation connection grammarStandardsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::grammarStandards to SysteMirageGrammarRequirements::grammar;
    #derivation connection normativeAntlrDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::grammarStandards::normativeAntlr to SysteMirageGrammarRequirements::grammar::grammarStandards;
    #derivation connection jsonSchemaDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::grammarStandards::jsonSchema to SysteMirageGrammarRequirements::grammar::grammarStandards;
    #derivation connection conformanceDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::grammarStandards::conformance to SysteMirageGrammarRequirements::grammar::grammarStandards;
    #derivation connection versioningDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::grammarStandards::versioning to SysteMirageGrammarRequirements::grammar::grammarStandards;
    #derivation connection sharedCoreDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore to SysteMirageGrammarRequirements::grammar;
    #derivation connection coreGraphDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::coreGraph to SysteMirageGrammarRequirements::grammar::sharedCore;
    #derivation connection coreEdgeKindsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::coreEdgeKinds to SysteMirageGrammarRequirements::grammar::sharedCore;
    #derivation connection quantitiesDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::quantities to SysteMirageGrammarRequirements::grammar::sharedCore;
    #derivation connection crossDeskLinksDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::crossDeskLinks to SysteMirageGrammarRequirements::grammar::sharedCore;
    #derivation connection deskProfilesDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles to SysteMirageGrammarRequirements::grammar::sharedCore;
    #derivation connection profileOrderDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles::profileOrder to SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles;
    #derivation connection profileExtensionDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles::profileExtension to SysteMirageGrammarRequirements::grammar::sharedCore::deskProfiles;
    #derivation connection nameAddressingDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing to SysteMirageGrammarRequirements::grammar::tokenEfficiency;
    #derivation connection qualifiedNamesDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing::qualifiedNames to SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing;
    #derivation connection profileNamingDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing::profileNaming to SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing;
    #derivation connection nameResolutionDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::nameResolution to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection nameRefusalsDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::nameResolution::nameRefusals to SysteMirageGrammarRequirements::grammar::accuracy::nameResolution;
    #derivation connection idsOnRequestDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::idsOnRequest to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection idFormAcceptedDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::accuracy::idFormAccepted to SysteMirageGrammarRequirements::grammar::accuracy;
    #derivation connection crossDeskNameResolutionDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::sharedCore::crossDeskLinks::crossDeskNameResolution to SysteMirageGrammarRequirements::grammar::sharedCore::crossDeskLinks;
    #derivation connection edgeAddressingDerivation : SysteMirageGrammarTraces::RequirementDerivation connect SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing::edgeAddressing to SysteMirageGrammarRequirements::grammar::tokenEfficiency::nameAddressing;
}
