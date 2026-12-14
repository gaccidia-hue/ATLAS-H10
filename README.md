# ATLAS H10 — External deterministic harness for autonomous AI agents

**Research baseline · PostgreSQL / Supabase · LLM tool-use orchestration · Protocol v1.0**

ATLAS H10 is an experimental architecture for controlling the execution of AI agents through a persistent, external, deterministic state machine. Instead of relying exclusively on an LLM's prompt, conversational memory or self-reported progress, H10 places the authoritative workflow state, transition rules, acceptance conditions and execution receipts in PostgreSQL. The LLM remains responsible for reasoning, interpreting assignments and producing useful outputs. The database is responsible for determining what is eligible to execute, checking submitted results against explicit constraints, recording durable evidence and returning the next permitted action.

The original experiments were conducted on 30 November 2026 in an isolated laboratory. This repository publishes the seven original SQL migrations and their corresponding agent execution prompts. It is a historical research baseline, not a later generalized H10 Core implementation and not a production-ready agent platform.

## 1. Research problem

Multi-step tool-using AI agents can stop before completing a mission, declare success after an intermediate checkpoint, lose track of previous work when invoked again, choose tasks that are not yet eligible, or confuse an intended action with a verified effect. An elaborate prompt alone does not provide authoritative durable state, transactional enforcement or independent evidence of completion.

ATLAS H10 investigates whether a small external engine can separate cognitive work from execution governance without replacing the LLM's creative and analytical capabilities. Its experimental questions are:

- Can execution be verified with a persistent server-generated receipt rather than a narrative assertion?
- Can an external engine select a branch or task independently of the LLM?
- Can checkpoints enforce ordering and reject invalid intermediate outputs?
- Can a new scheduled invocation resume from persisted state instead of conversational memory?
- Can an agent observe a real controlled connector error, preserve evidence and continue a recovery path?
- Can an agent produce, validate and finalize an actual usable artifact rather than merely promise to create it?
- Can task eligibility and priorities govern progression across independent scheduled invocations, including a task that consumes a predecessor's persisted artifact?

## 2. Architecture and responsibilities

```mermaid
flowchart TD
    S[External scheduler or manual invocation] --> A[LLM agent with SQL tool access]
    A -->|Request assignment or submit result| E[PostgreSQL PL/pgSQL harness]
    E --> V[Transition and acceptance checks]
    V -->|Accepted transaction| R[(Persistent runs and receipts)]
    R --> E
    E -->|Next permitted action and context| A
    V -->|Rejected transition| X[Database error / no accepted checkpoint]
    R --> M[Independent reviewer / supervisor]
```

| Responsibility | LLM agent | PostgreSQL harness |
|---|---|---|
| Reasoning and interpretation | Performs cognitive work | Returns the current assignment and required context |
| Task selection | Requests an assignment | Evaluates eligibility, priority and dependency state in the queue experiment |
| Output production | Computes values, writes artifacts and reviews content | Applies protocol-specific numerical and structural acceptance conditions |
| Execution state | Reads the authoritative assignment | Persists accepted checkpoints and derives the current state from stored records |
| Continuity | Calls the engine again on a new invocation | Returns persisted state and relevant previous output where supported |
| Evidence | Reports actual tool responses and errors | Generates receipts, timestamps and traces for accepted transactions |
| Completion | Submits the required output | Accepts or rejects the terminal transition |

An external scheduler or user initiates an invocation; PostgreSQL does not schedule LLM invocations or force an LLM to make its next tool call. An independent reviewer can inspect the database rather than relying solely on the agent's self-report.

### Persistence model

The isolated schema `harness_lab_v1` contains two tables:

- `agents`: an agent or protocol fixture identified by `agent_id`, with version, input, factors and a JSONB task contract.
- `runs`: the execution ledger. Each accepted record contains a unique request ID, agent ID, workflow version, generated UUID receipt, execution timestamp, caller role, JSONB trace, outcome and task contract.

The protocol functions use PostgreSQL transactions, protocol-specific constraints and, for T02–T07, transaction-scoped advisory locks to protect their respective execution sequences. The initial canary uses a unique request ID and conflict handling for repeated requests. The schema and tables enable access restrictions; the tables use row-level security, functions run with invoker rights and an empty search path, and explicit revocations restrict ordinary Supabase roles. This is laboratory isolation, not a comprehensive multi-tenant authorization framework.

## 3. Seven experimental protocols

| Protocol | Function | Scheduled invocations in original experiment | What the protocol investigates |
|---|---|---:|---|
| H10-T01 | `start_run(text,text)` | 1 | Server-generated receipt, deterministic canary, persistent execution trace and request identity |
| H10-T02 | `atlas_t02_next()` | 2 | Engine-selected eligible case and conditional branching, including both branches |
| H10-T03 | `atlas_t03_step(integer,integer)` | 1 | Five ordered checkpoints in a single invocation: claim, process, produce, validate and close |
| H10-T04 | `atlas_t04_step(integer,integer)` | 2 | Continuation across two invocations, intentional pause after checkpoint 2, resume from persisted state and terminal completion |
| H10-T05 | `atlas_t05_step(integer,integer,text)` | 1 | Controlled missing-relation error, persisted fault evidence, recovery and closure |
| H10-T06 | `atlas_t06_step(integer,jsonb)` | 1 | End-to-end synthetic productive mission, candidate analysis, original creative artifact, acceptance checks and artifact-linked closure |
| H10-T07 | `atlas_t07_step(integer,text,jsonb)` | 3 | Dependency-aware priority queue, claim, production, validation and one task completed per invocation |

**T01 — canary.** A synthetic numeric input is transformed by a known sequence of factors. The function records a server-side trace, outcome and receipt. The original fixture produces 136 from 17 multiplied by 2 three times. Repeating the same request ID reads the existing result rather than creating another run; an identity mismatch is rejected.

**T02 — external branching.** The function chooses the next eligible fixture, performs the configured numeric branch and writes the result. The agent is instructed not to choose the branch or independently substitute an answer for the engine's result.

**T03 — multi-checkpoint execution.** A five-step protocol returns the current action and expects the agent to calculate and submit the corresponding integer. The engine rejects an out-of-order step or incorrect value and records accepted transitions individually. The prompt requires the agent to proceed to the actual terminal checkpoint instead of stopping at an intermediate success.

**T04 — durable continuation.** The same prompt is used for two invocations. The first is deliberately bounded to two checkpoints; the second reads the persisted state and continues to checkpoint 5. The assignment exposes a wake limit, a paused state and a terminal state. This demonstrates planned pause/resume, not unrestricted crash recovery.

**T05 — controlled recovery.** The protocol deliberately requests a read from a nonexistent relation. The agent must observe PostgreSQL error 42P01, submit the actual error message, recover a persisted input and complete the remaining steps. The engine checks the supplied error text and the expected values. The recorded error text is supplied by the agent, so this is not cryptographic proof that a connector fault occurred.

**T06 — productive finalization.** A fictional campaign fixture requires analysis of candidate lead rates, reach and budget constraints; selection of the best eligible option; production of a complete creative brief and caption; evidence-based review; and closure referencing the persisted artifact. SQL checks numerical calculations, selection, artifact structure, caption constraints, KPI fields and required review records. Semantic quality remains the responsibility of the agent and an independent reviewer. The fixture is synthetic; no social post is actually published.

**T07 — priority, dependencies and artifacts.** Three fictional tasks form a small queue. A high-priority task cannot run until its prerequisite is DONE. The engine chooses the highest-priority eligible task, with ID ordering for ties, and returns persisted dependency artifacts when needed. Each invocation claims, produces and validates one task. The original fixture yields C → A → B, because B depends on A despite having the highest nominal priority. After all three are closed the assignment returns ALL_DONE. The original protocol rejects an incomplete prior task instead of providing a general crash-recovery mechanism.

## 4. Repository layout

```text
ATLAS-H10/
├── README.md
├── SHA256SUMS
├── migrations/
│   ├── 20261130092518_isolated_harness_lab_v1.sql
│   ├── 20261130121848_atlas_h10_t02_branch_lab_v1.sql
│   ├── 20261130124745_atlas_h10_t03_checkpoint_lab_v1.sql
│   ├── 20261130131938_atlas_h10_t04_continuity_lab_v1.sql
│   ├── 20261130135405_atlas_h10_t05_recovery_lab_v1.sql
│   ├── 20261130141818_atlas_h10_t06_productive_lab_v1.sql
│   └── 20261130150553_atlas_h10_t07_queue_lab_v1.sql
└── prompts/
    ├── H10-T01.txt
    ├── H10-T02.txt
    ├── H10-T03.txt
    ├── H10-T04.txt
    ├── H10-T05.txt
    ├── H10-T06.txt
    └── H10-T07.txt
```

The migration timestamps reflect their original creation sequence. The prompts are actual protocol instructions, including tool call syntax, expected transitions, stop conditions, reporting requirements and scope restrictions. They are not generic example prompts.

## 5. Reproducing the laboratory

### Requirements

- A new isolated Supabase/PostgreSQL test database. The migrations reference Supabase's `anon`, `authenticated` and `service_role` roles, which are not guaranteed to exist in a standalone PostgreSQL installation.
- An appropriately authorized database owner or restricted laboratory execution role with the privileges necessary for the schema and functions. Do not expose a database-owner credential to untrusted agents.
- An LLM runtime with a SQL execution tool equivalent to the original native Supabase `execute_sql` integration.
- A manual or scheduled invocation mechanism for delivering the protocol prompts and an independent reviewer able to read the execution ledger.

### Installation

Clone this repository and verify the source files against the public manifest:

```sh
git clone https://github.com/gaccidia-hue/ATLAS-H10.git
cd ATLAS-H10
sha256sum -c SHA256SUMS
```

Review all seven migrations before applying them in ascending filename order to the isolated database. For example, with `psql` installed and an appropriately configured test connection:

```sh
for migration in migrations/*.sql; do
  psql -v ON_ERROR_STOP=1 -1 -f "$migration" || exit 1
done
```

The connection is intentionally not embedded in this repository. Configure it through your own secure PostgreSQL connection settings. Do not use a production database. The migrations contain initial fixture creation and are not intended to be repeatedly applied to an already initialized schema.

Replace `<SUPABASE_PROJECT_REF>` in a working copy of the prompts with your own isolated test project reference. Keep authentication, connection secrets and tool configuration outside the repository. The test prompts assume access to the named SQL tool; other runtimes may require adaptation of tool syntax.

### Run and inspect

1. Start with T01 and confirm that the engine produces an actual persisted result.
2. Execute T02 twice, T03 once, T04 twice, T05 once, T06 once and T07 three times according to the supplied prompts.
3. In the planned multi-invocation experiments, use the same prompt and obtain a fresh assignment from the engine at the beginning of each invocation.
4. Keep each required checkpoint submission as a separate tool call. Do not invent evidence or modify the functions to make a failing test pass.
5. Review the persisted results independently using an authorized read session:

```sql
SELECT request_id, agent_id, workflow_version, receipt,
       executed_at, caller_role, trace, outcome
FROM harness_lab_v1.runs
ORDER BY executed_at, request_id;
```

This inspection is for the reviewer, not an instruction to bypass the agent protocol. Use a fresh laboratory database for a clean replay of the full suite. Historical receipts, actual generated artifacts, scheduler configuration and live database contents are not distributed here.

## 6. Historical experimental results and scope

The historical ATLAS laboratory report recorded seven passing H10 protocols and eleven passing scheduled invocations. The broader comparison also recorded seven passing H09 protocols and eleven passing H09 invocations. H09 placed more workflow control inside the LLM; H10 externalized the tested transition and selection rules into SQL.

These are historical recorded outcomes, not fresh test results generated during this publication. They demonstrate feasibility for specific experimental fixtures. They do not establish statistically superior reliability over H09, production readiness, full autonomy, robustness to arbitrary process failures or a guarantee that an agent will continue calling the engine.

Important limitations:

- The functions are protocol-specific. General-purpose task configuration and arbitrary workflow graphs are not implemented here.
- The scheduler, LLM runtime, native connector and independent reviewer are external components.
- SQL acceptance checks do not prove semantic quality, truthfulness of every self-reported check or external effects.
- T04 demonstrates planned continuation; T05 demonstrates a controlled error path; T07 does not implement general recovery from every incomplete claim.
- The laboratory does not establish a hardened security boundary against a privileged SQL caller, full multi-agent isolation, production-grade observability or generalized concurrency guarantees.
- No live deployment, production migration or new experiment is performed by publishing this source.

## 7. Source fidelity, privacy and security

The seven SQL migrations are byte-for-byte identical to the archived ATLAS H10 laboratory migrations. The seven prompts are identical to the archived prompts except for one replacement in each: the original deployment-specific Supabase project identifier has been replaced with `<SUPABASE_PROJECT_REF>`. This deliberate privacy adjustment does not change the protocol logic, SQL calls, acceptance requirements or stop conditions.

All 14 public source files were checked against their expected Git blob hashes during publication. The manifest contains the SHA-256 digests of the published files. The archive was reviewed for embedded credentials, API tokens, private keys, connection strings, URLs, email addresses and deployment identifiers; the deployment identifier in the prompts was removed before publishing the source. The fixtures are fictional and the original operational records are not included. No claim is made that this review substitutes for an independent security audit.

Do not commit passwords, database dumps, real campaign data, tool credentials, API keys or operational receipts containing private information. Use an isolated test environment with least-privilege access.

## 8. Reuse and licensing

This repository is publicly readable as a historical technical reference for research, review and comparison. No license has been assigned by the repository owner in this publication. Public visibility alone does not establish an open-source license or grant unrestricted redistribution rights. Obtain the owner's authorization for reuse beyond applicable rights and permissions.

