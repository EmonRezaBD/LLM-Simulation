# Reference review

Reference: user-uploaded `synthetic-audiences-master(1).zip`, reviewed 2026-10-03.
Its README identifies the upstream project as
[billyvinning/synthetic-audiences](https://github.com/billyvinning/synthetic-audiences).
The uploaded snapshot, rather than a changing upstream branch, is the reference.
The original archive remains separate and unchanged.

Archive SHA-256:
`0ce4ee1b2967cfaaa225d338d9b6f594fb8ece03575d054f8687e4b7f672750f`.

## Confirmed from source

- Generic `survey_agent/`, IoT-specific `iot_case_study/`, thin `cli/`.
- Python 3.13 documented; the original metadata does not enforce `requires-python`.
- Pydantic schemas, LangGraph sequencing, injected LangChain model.
- `tests/conftest.py` defines a round-robin `FakeChatModel` with schema validation.
- The original agent test suite uses fake responses, not live providers.
- CI targets Linux and macOS and enforces at least 90% coverage.

## Intentional setup changes

| Reference | This first increment | Reason |
| --- | --- | --- |
| Full runtime and Google provider installed with dev extras | Only package marker and development tools | Learn setup before introducing the engine or providers |
| Python 3.13 README target only | Python 3.11 metadata, version file, tooling, tests, and CI | Use the learner's available macOS interpreter consistently |
| Pre-commit and commit-message hooks | Pre-commit and pytest pre-push hooks | Detect failures before publishing |
| Independently provisioned remote hook environments | Local hooks using the pinned project environment | Same tool versions for local checks and CI |
| Ruff ALL rules with exclusions | E/F/I/UP/B checks initially | Small initial rule set; preserve typing and formatting checks |

The scaffold initially matched the reference's Python 3.13 target. At the user's
request, it now targets Python 3.11 because that is the interpreter available on
their Mac. Check compatibility as each reference module and runtime dependency is
introduced; this setup change does not validate the unported reference code.

## Issues to address at their roadmap steps

1. The generic Likert type is fixed at seven points. Make rating bounds configurable.
2. Predetermined answers are converted to strings and wrapped as free-form text,
   bypassing the question's response schema. Validate them against that schema.
3. Multi-category responses already exist. Rebuild/adapt them rather than claiming
   they are missing; review selection-count and duplicate-selection constraints.
4. IoT sampling and orchestration remain domain-specific. Extract reusable
   operations while keeping dataset column mappings in the scenario.
5. The reference's optional `thought` output is a generated rationale, not direct
   access to a model's internal reasoning. Use accurate terminology when this
   feature is revisited; decide its defaults explicitly.
6. Some architecture descriptions drift from code: the actual factory returns
   graph state mappings, and its response model is named `LikertScaleResponse`.
   Treat executable code/tests as the behavioural reference and record corrections.

## Response-model implementation update — 17 November 2026

Text, binary, seven-point Likert, configurable rating, single-choice, and
multiple-choice response models are now implemented and tested offline.
The survey engine and IoT pipeline have not yet been ported.

The multiple-choice increment adapts the reference's `MultiCategoricalResponse`
and preserves its semicolon-separated `answer_as_str()` format. Its factory is
`create_multi_categorical_response`.

Intentional differences from the reference's generic choice factories:

- Both choice factories preserve explicit choice text and capitalization instead
  of using lowercased `StrEnum.auto()` values. Matching is case-sensitive.
- Both reject empty choice configurations, blank/non-string choices, and identical
  duplicate choices. A shared helper keeps their configuration rules consistent.
- Multiple-choice answers reject duplicate selections instead of accepting them.
- The new factory defaults to at least one selection and at most all available
  choices. Inclusive limits are configurable, including zero for an empty list.
- Limits must be actual non-negative integers satisfying
  `min_selections <= max_selections <= len(choices)`; omitted maximum uses the
  choice count. Equal limits require an exact number, including zero.
- Answers must be lists, not a scalar string, tuple, or set. Empty answers still
  require an explicit `response` field when the minimum is zero.
- JSON schema includes item choices, selection limits, and `uniqueItems`.
  Duplicate rejection is also enforced by a Pydantic validator at runtime.

Selections retain submitted order and exact values; an empty list renders as an
empty string. Validation applies at construction/deserialization, not subsequent
in-place list mutation. No provider compatibility or agent isolation is claimed
by these response-model tests. Existing response encodings were not changed.

## Response-type selection — 17 November 2026

Added `BuiltInResponseType.get_answer_schema()` following the reference's naming
and selection pattern. The reference identifiers `free_form`, `binary`, `likert`,
`categorical`, and `multi_categorical` are preserved. `rating` is an additional
identifier for the existing configurable-rating factory; `likert` remains fixed
at seven points.

Intentional differences:

- Private Pydantic settings models reject extra fields and configuration type
  coercion. Fixed response types accept no settings. Missing/extra or wrongly
  typed settings raise `ValidationError`; validly typed but invalid factory
  configurations retain the factories' `ValueError` behaviour.
- Unknown identifiers report the supported names. Identifiers are case-sensitive.
- Existing choice factories preserve choice capitalization and multiple-selection
  constraints rather than reconstructing the reference's lowercased enums.

This selector accepts Python settings, not complete survey JSON. In particular,
rating labels require integer dictionary keys here; JSON object keys are strings.
Conversion of such keys needs an explicit, tested policy at the future survey
configuration boundary. No automatic conversion is added in this increment.
Custom-type registration, survey/question models, and provider integration remain
future work. The selector does not cache generated models or create agent state.

## Survey structure and JSON loading — 8 December 2026

Added `SurveyQuestion`, `Survey`, and `Survey.from_json_path()` in
`LLM-Simulation/synthetic_audiences/survey_agent/survey_schema.py`, using the
reference module's class/method names and ordered root-list JSON shape.
`get_response_schema()` delegates to the existing built-in selector; all six
implemented response types are supported. The reference folder is unchanged.

Intentional differences from the reference:

- Every question requires a nonblank string ID, unique within its survey; the
  reference permits omitted IDs. The survey must contain at least one question.
- Question text must contain non-whitespace characters. Text and IDs are
  preserved exactly, with case-sensitive ID uniqueness.
- Unknown question fields are rejected. Answer settings are checked during
  question construction/loading, rather than waiting for schema retrieval.
- Only the existing built-in response types are accepted; custom registration
  and placeholder rendering remain separate future increments.
- JSON rating-label keys use canonical integer spellings (`"-1"`, `"0"`, `"1"`)
  and are converted to integers at the JSON boundary only. Ambiguous spellings
  such as `"01"`, `"-0"`, or `"1.0"` are rejected. Python configuration and the
  response selector retain strict integer keys. Other settings are not coerced.
- Nested answer settings are copied from input to avoid changes through the
  caller's original lists/dictionaries. Models remain mutable; later assignment
  and in-place mutation are not automatically validated.
- File loading explicitly uses UTF-8. Invalid JSON/configuration raises
  `ValidationError`; filesystem/encoding errors propagate unchanged.

This implements the survey-loading work previously listed as future work above.
It does not add agents, question branching, placeholder resolution, or LLM calls.

## Offline sequential runner — 8 December 2026

Added `run_survey()`, `SurveyResult`, and `SurveyRunError` in
`LLM-Simulation/synthetic_audiences/survey_agent/runner.py`. This is a small
sequential execution layer using the existing survey/answer validation, not a
port of the full reference LangGraph respondent engine.

The test helper `LLM-Simulation/tests/fakes.py` adapts the sequential canned JSON
responses and per-instance state from the reference's `tests/conftest.py`
`FakeChatModel`. Intentional differences:

- No LangChain/LangGraph dependency. The runner accepts a callable receiving a
  question copy and returning a response payload. A later provider adapter can
  implement that interface; none is included here.
- The runner validates answers centrally. The fake does not keep a mutable
  structured-output schema, and its response queue never cycles on exhaustion.
- Every answer uses its question's schema, including preset answers; the
  reference deterministic-answer path instead converts values to free text.
- Results associate an explicit respondent ID with question-ID-keyed encoded
  values. The runner returns a Pydantic `SurveyResult`, not graph state or a
  DataFrame. JSON export is available through the model; no files are saved by
  the runner. Reloading results alone does not revalidate against a survey.
- A validated snapshot protects the input survey, and separate copies are
  passed to the respondent. Results and fake call records are per run/instance.
  Callers must provide independent stateful respondents; the runner cannot
  isolate arbitrary shared state inside a supplied callable.
- Stop on the first respondent/answer error and raise `SurveyRunError` with
  respondent/question IDs and the original chained exception. No retries,
  checkpoints, or partial-result return are included.

Tests cover separate runs and forced interleaving with separate fakes. This is
software state separation, not evidence of live-agent independence or human
fidelity. Conversation history, placeholders, personas, conditions, branching,
custom response registration, and live providers remain future increments.
The reference project and existing answer encodings are unchanged.
