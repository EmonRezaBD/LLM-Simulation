# Research and reusable-library roadmap

Created: 25 October 2026.
Status: Working proposal for team review; not a claim that planned features exist.

## Goal

Build a reusable survey-simulation library, demonstrate it with the current IoT
research study, and verify that another study can reuse the engine with different
questionnaires, personas, and experimental conditions.

Here, “base model” means the reusable software foundation, not training a new
underlying language model. A provider's language model will be injected later.
Software correctness and research usefulness are separate goals: valid answers
and passing tests do not establish that simulated respondents resemble humans.

This document supplements [the original roadmap](../roadmap.md). It does not
replace it or approve every design choice below. See [the development log](dev_log.md)
for completed work and [the commands guide](testing_and_run_commands.md) for
currently available commands. Main project documentation remains pending team review.

## Current position

As inspected on 25 October 2026:

- Implemented: shared response base, text, binary, seven-point Likert, and a
  configurable integer-rating factory with optional complete label mappings.
- Existing seven-point meanings and binary encodings are preserved.
- The factory's integer inputs are strict; existing models retain their own
  validation behaviour.
- The offline suite has 48 cases: 46 response-model cases and 2 environment cases.
  The latest documentation-work run passed with 100% measured coverage.
- Ruff lint and Mypy pass. Ruff formatting still flags the two Python files
  containing the response models and tests; formatting fixes remain separate work.
- Not implemented: categorical models, survey loading, agent engine, reusable
  personas, scenarios, batch pipeline, live-provider tests, or simulation CLI.

The original roadmap's setup-only status note is behind the current code.
Keep proposed work distinct from observed implementation when updating this plan.

## Boundaries that support future studies

| Reusable foundation | Supplied by each study |
| --- | --- |
| Response validation and survey loading | Questions, scales, labels, and order |
| Sequential question execution | Persona attributes and prompt template |
| Respondent state and history isolation | Conditions, stimuli, and assignment design |
| Batch execution, retries, and resume | Human-data mappings and sampling inputs |
| Identifiers, results, and run records | Outcome definitions and comparison measures |

Retain the `synthetic_audiences` package name. Keep `survey_agent/` independent of
`iot_case_study/`, `pipeline/`, and `cli/`. A future shared `pipeline/` must not
depend on IoT-specific fields. Keep Pydantic at validated boundaries. Implement
only the interfaces needed by real scenarios instead of building unused abstractions.

Treat these as distinct concepts when their models are introduced:

- Persona: attributes supplied to represent a respondent.
- Condition: the experimental treatment or information presented.
- Source-person ID: link to a sampled human row, when applicable.
- Respondent/run IDs: identify a particular simulated execution and its outputs.
- Conversation state: that execution's questions and answers, never another
  respondent's history.

Two isolated respondents may give identical answers. Independence means no
unintended sharing of answers or state; it does not mean forcing different answers.

## Possible paths

| Path | Benefit | Trade-off |
| --- | --- | --- |
| Research-first | Implement only what the first study needs; reach a pilot sooner | Reuse is demonstrated later and may require refactoring |
| Framework-first | Design broad customization before a study pilot | Delays research feedback and risks unnecessary complexity |
| Balanced — recommended | Build reusable parts as the first study needs them; check a small second scenario early | Requires deliberate boundary and compatibility tests |

The balanced path is the proposed direction. The team should confirm the first
research deliverable before choosing extra question types or orchestration features.

## Proposed phases and completion evidence

| Phase | Work | Completion evidence | Original roadmap |
| --- | --- | --- | --- |
| 1. Research target | Identify first questionnaire, conditions, dataset, outputs, and comparison plan | Team agrees what the first research run must produce | Clarifies steps 7 and 12 early |
| 2. Response types | Preserve current models; add single-choice, multiple-choice, and response-type selection | Invalid choices fail; duplicate and selection-count rules are explicit | Complete step 3 |
| 3. Survey models | IDs, JSON loading, response settings, rating-factory integration, and answer placeholders | A small mixed-question survey loads and renders; invalid configuration fails clearly | Step 4 |
| 4. Offline respondent | Adapt sequential reference engine and fake model; validate predetermined answers | Ordered answers, inspectable state, and no provider calls | Step 5 |
| 5. Personas and conditions | Separate identity, persona, assignment, and history | Isolation holds across respondents and fresh invocations | Step 6 plus condition design |
| 6. IoT scenario | Adapt questionnaire, prompts, demographic mappings, and treatment variants | Complete offline IoT run with correct encodings and question meanings | Step 7 |
| 7. Small live pilot | Inject one provider; record settings, outputs, and failures | Explicitly enabled pilot succeeds; ordinary tests stay offline | Step 8 |
| 8. Research-scale execution | Sampling, source links, concurrency, exports, checkpoints, and resume | Interrupted runs resume without duplicate completed records; concurrency isolation passes | Steps 9–10 |
| 9. Research evaluation | Compare human and synthetic outcomes using the agreed plan | Report agreement, disagreement, variability, and limitations | Research part of step 12 |
| 10. Reuse and CLI | Demonstrate another scenario and add a thin configuration-driven CLI | New scenario runs without rewriting the engine | Steps 11–12 |

Introduce a tiny second-scenario fixture during phases 5–6, not only at the end.
Its purpose is to expose accidental IoT dependencies. It does not prove support
for every survey protocol. Evaluation design starts in phase 1 even though the
full evaluation happens after enough results are available. A pilot can use the
Python API before a CLI exists.

## Immediate next increment

1. Resolve the existing formatting findings as a separate, reviewed change.
2. Confirm which categorical questions the first study requires.
3. Read and explain the reference's categorical response models and schema selection.
4. Propose the smallest single-choice model and tests before implementing it.
5. Add multiple-choice rules and response-type selection in subsequent increments.
6. Build the small survey model once the needed answer types are ready.

For each increment: inspect the reference, explain the design, review proposed
changes, implement when authorized, test, and update the development log.
Record documentation-only changes too. Commits, publishing, and team approval
are separate from local implementation. Follow the user's editing-authorization
rule; acceptance of this roadmap is not blanket permission to implement it.

## Questions for the research team

| Decision | Questions to resolve before the relevant phase |
| --- | --- |
| First research deliverable | Reproduce the reference IoT study or modify it? Which questions and human dataset are authoritative? |
| Experimental conditions | What changes: stimuli, persona attributes, instructions, or multiple factors? Does each persona receive one condition or separate runs under several conditions? |
| Memory | Should a respondent see its own earlier answers? If conditions are paired, are they independent sessions or an intentional repeated-measures sequence? |
| Known versus generated answers | Which demographic answers come from source data? Validate them with the same question schema; exclude supplied answers from claims of predictive accuracy. |
| Response semantics | Preserve choice text and case? Allow empty multiple selections or duplicates? What are the minimum and maximum selections? |
| Survey references | Require stable question IDs? Reject missing or forward answer references, or leave them unresolved? Decide before model calls. |
| Generated rationales | Collect them or omit them? Treat them as generated explanations, not access to internal reasoning; record the setting because it can affect answers. |
| Provider and budget | Which model/provider, respondent count, repetitions, deadline, token limits, and maximum API cost are acceptable? |
| Evaluation | Which outcomes matter: distributions, paired agreement, condition differences, or qualitative answers? What comparison and uncertainty reporting would support the intended claim? |
| Validation data | Which data may inform prompts and which should be held aside for evaluation? How will leakage and repeated tuning on evaluation data be avoided? |
| Reproducibility | What must be saved: survey/prompt versions, condition, model settings, source IDs, seeds, attempts, and failures? Sampling seeds do not guarantee identical live LLM outputs. |
| Future reuse | What small second study has different personas or conditions and can test the proposed boundaries? |

Answers remain open until the team records a decision. This roadmap does not
establish a research protocol or promise human-level fidelity.

## Reference findings that affect the design

The separate reference checkout is `../synthetic-audiences-master/` relative to
the LLM-Simulation project root. It remains comparison material, not the rebuild's
active package or test suite. Both projects use the same import package name;
avoid mixing their environments.

| Reference source | Reuse or adaptation to consider |
| --- | --- |
| `survey_agent/response_schema.py` | Existing categorical and multi-category models and registry. Preserve encodings deliberately; the generic choice factory lowercases values through `StrEnum.auto()`. Review empty and duplicate selections. |
| `survey_agent/survey_schema.py` | Question IDs, JSON loading, schema dispatch, and placeholder rendering. The reference leaves unresolved placeholders unchanged. |
| `survey_agent/agent.py` | Sequential graph, optional history, and dynamic recursion limit. Predetermined answers currently become free-text strings; the rebuild should validate against each question's schema. |
| `tests/conftest.py` | Adapt `FakeChatModel`, whose schema and response position are mutable. Use isolated instances or safe schema bindings for concurrent test respondents. |
| `iot_case_study/agent.py` | Persona injection and condition-specific survey selection belong in the scenario, not the generic engine. |
| `iot_case_study/human_responses.py` | Random and twin sampling are IoT-specific. Preserve stable source-person links when adapting them, including paired conditions and repeated samples. |
| `iot_case_study/pipeline.py` | Batch execution, exports, and Langfuse tracing exist. Shared orchestration and persistent checkpoint/resume need additional design. Keep tracing optional in a reusable design. |

Source paths in this table are under the reference's `synthetic_audiences/`,
except `tests/conftest.py`. Record intentional departures in
`docs/reference-review.md` when their implementation is reviewed; maintain the
original response encodings unless a change is explicitly agreed.

## Testing gates

- Response/survey tests: boundaries, invalid settings, encodings, IDs, and rendering.
- Engine tests: order, deterministic-answer validation, history settings, and failures.
- Isolation tests: distinctive answers never enter another respondent's prompt;
  test fresh runs, changed execution order, and concurrent batches.
- Scenario tests: correct treatment text, persona mapping, and output columns.
- Pipeline tests: stable identifiers, failure records, serialization, and resume.
- Live tests: explicitly enabled, small, and excluded from normal offline CI.
- Research evaluation: separate from code coverage and provider connectivity.

Maintain the project's 90% coverage gate as implementation grows, but choose
tests for meaningful behaviours rather than coverage numbers alone.
