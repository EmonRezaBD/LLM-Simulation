# Development Log 1 - 17 October 2026

This document records development increments and their review status.
Main project documentation will be updated after team review.

## Increment: Seven-point Likert response

Implementation: Added manually by the developer.
Team review: Pending.

### Purpose

Continue roadmap step 3 by adding the reference's seven-point Likert
response model. Establish the original behaviour before considering
configurable scales.

### Existing foundation

LLM-Simulation already contains:

- The shared response base model.
- Free-text responses.
- Binary responses using NO=0 and YES=1.
- Validation tests and offline development checks.

These existing implementations were preserved.

### Changes implemented

Added to `synthetic_audiences/survey_agent/response_schema.py`:

- `LikertScaleResponseType`, defining the seven agreement values.
- `LikertScaleResponse`, validating answers and returning their labels.

Added to `tests/test_response_schema.py`:

- Tests for all seven valid values and labels.
- A test for enum input and JSON round-trip behaviour.
- Tests for missing and invalid answers.

### Preserved behaviour

| Value | Label |
| --- | --- |
| 1 | STRONGLY_DISAGREE |
| 2 | DISAGREE |
| 3 | SOMEWHAT_DISAGREE |
| 4 | NEITHER_AGREE_NOR_DISAGREE |
| 5 | SOMEWHAT_AGREE |
| 6 | AGREE |
| 7 | STRONGLY_AGREE |

Answers retain their numeric values.
`answer_as_str()` returns the exact enum member name.

The implementation follows the reference's Pydantic enum validation
behaviour. It does not add strict input-type validation.

### Scope

This increment did not change:

- Existing text or binary responses.
- Dependencies, Python version, or development configuration.
- Package exports.
- Survey definitions or the reference project.
- Main README, architecture, roadmap, or reference-review documents.

At this stage, configurable scales and other response types remained future
increments. Development Log 2 records the subsequent configurable-scale work.

### Verification plan

Run from the LLM-Simulation project directory:

```bash
.venv/bin/python -m pytest tests/test_response_schema.py -v
.venv/bin/python -m pre_commit run --all-files
.venv/bin/python -m pre_commit run --hook-stage pre-push --all-files
```

The pre-push check runs the complete offline test suite.
The project requires at least 90% coverage.

These checks validate software behaviour, not correspondence with
human survey responses.

### Verification results

#### Focused Likert tests — user-reported CLI run

Command run from the LLM-Simulation directory:

```bash
.venv/bin/python -m pytest tests/test_response_schema.py -k likert -v --no-cov
```

Environment: macOS, Python 3.11.17, pytest 8.3.5.
Pytest collected 22 cases from this test file, selected 15 Likert cases,
and deselected the other 7 cases.

```text
test_likert_response[1-STRONGLY_DISAGREE] PASSED
test_likert_response[2-DISAGREE] PASSED
test_likert_response[3-SOMEWHAT_DISAGREE] PASSED
test_likert_response[4-NEUTRAL] PASSED
test_likert_response[5-SOMEWHAT_AGREE] PASSED
test_likert_response[6-AGREE] PASSED
test_likert_response[7-STRONGLY_AGREE] PASSED
test_likert_response_accepts_enum_and_roundtrips_json PASSED
test_invalid_likert_response[payload0] PASSED
test_invalid_likert_response[payload1] PASSED
test_invalid_likert_response[payload2] PASSED
test_invalid_likert_response[payload3] PASSED
test_invalid_likert_response[payload4] PASSED
test_invalid_likert_response[payload5] PASSED
test_invalid_likert_response[payload6] PASSED

15 passed, 7 deselected in 0.06s
```

Coverage was not measured because this command used `--no-cov`.
The progress percentages in verbose pytest output indicate test completion,
not code coverage.

Historical note: the output above preserves the original user-reported run,
which used `NEUTRAL` for value 4. The developer subsequently restored
`NEITHER_AGREE_NOR_DISAGREE` in both the implementation and test expectation.
The current mapping is shown in the table above; this historical output is
not a rerun of the corrected code.

Passing these tests validates the cases exercised, not exhaustive compatibility
with the reference.

#### Initial checks — before formatting was corrected

- `pre_commit run --all-files`: Ruff formatting failed for
  `synthetic_audiences/survey_agent/response_schema.py` and
  `tests/test_response_schema.py`; all other checks passed.
- `pre_commit run --hook-stage pre-push --all-files`: passed.
- Both commands used `.venv/bin/python -m pre_commit`.
- No formatting fixes were applied during that initial recording step.

#### Subsequent checks — after developer-applied formatting

The developer supplied the following passing output after formatting the files.
These results apply to the Likert increment at that point in development.

Commands:

```bash
.venv/bin/python -m pre_commit run --all-files
.venv/bin/python -m pre_commit run --hook-stage pre-push --all-files
```

Reported output:

```text
Ruff lint................................................................Passed
Ruff format..............................................................Passed
Mypy.....................................................................Passed
Check YAML...............................................................Passed
Check JSON...............................................................Passed
Check TOML...............................................................Passed
Trim trailing whitespace.................................................Passed
Fix end of files.........................................................Passed
Offline tests before push................................................Passed
```

### Team review

Pending.

Record feedback, requested changes, and the final review decision here.

### Documentation follow-up after review

Review whether the following need progress updates:

- `README.md`
- `ARCHITECTURE.md`
- `docs/roadmap.md`
- `docs/reference-review.md`

The final seven-point values and labels preserve the reference encoding.
The temporary midpoint label difference is documented in the historical test
results above.

---

# Development Log 2 - 20 October 2026

## Increment: Configurable rating response factory

Implementation: Added manually by the developer.
Team review: Pending.

### Purpose

Continue roadmap step 3 by supporting configurable integer rating scales
while preserving the existing seven-point Likert model and its encoding.

### Changes made

In `synthetic_audiences/survey_agent/response_schema.py`:

- Added the Pydantic `create_model` import.
- Added `create_rating_response`, which returns a response-model class
  for a supplied minimum, maximum, and optional labels.
- Required integer bounds with the minimum less than the maximum.
- Required labels for every integer in the range when labels are supplied;
  each label must be a non-empty, non-whitespace string.
- Copied the labels so later changes to the caller's dictionary do not
  alter the generated model's behaviour.
- Added the bounds and label descriptions to the generated JSON schema.

The factory creates an answer-model class containing the rules for a scale.
For example, bounds of 0 and 10 create a model that accepts integer answers
from 0 through 10. Respondents may use the same model class, but each answer
is a separate object; the factory does not generate answers or call an LLM.

The generated model stores answers numerically. Its `answer_as_str()`
method returns the configured label, or the number as text when labels
are not supplied.

### Input validation decision

The configurable model uses strict integer validation. It rejects
out-of-range values, fractional values, numeric strings, floating-point
values such as `4.0`, booleans, missing answers, and `None`.

This factory is an extension beyond the reference's fixed seven-point
scale. Existing free-text, binary, and seven-point Likert response models
retain their behaviour. The Likert midpoint remains
`NEITHER_AGREE_NOR_DISAGREE` with value 4.

### Tests added

Added 24 configurable-rating test cases in `tests/test_response_schema.py`
covering:

- Valid answers and rejection of invalid or missing answers.
- Label rendering and protection from caller-side label changes.
- Independent rules for different generated models.
- Separate answer objects for different responses.
- JSON serialization and reloading.
- Invalid bounds and label configurations.
- Generated JSON schema bounds, labels, and required answer field.

These tests run offline without an LLM. Separate answer objects do not
establish agent conversation isolation; that requires later engine tests.

### Verification results

#### Initial factory checks — after the factory was added

The following commands were run from the LLM-Simulation directory while
recording this entry. These are separate from the earlier passing checks
for the Likert increment:

```bash
.venv/bin/python -m ruff check .
.venv/bin/python -m ruff format --check .
.venv/bin/python -m mypy
.venv/bin/python -m pytest -q
```

| Check | Observed result |
| --- | --- |
| Ruff lint | Passed |
| Ruff formatting | Two Python files would be reformatted |
| Mypy | Passed; no issues in 3 source files |
| Full offline test suite | 48 passed in 0.13s |
| Coverage | 100%, including measured branches; 90% requirement met |

At this check, formatting was outstanding for
`synthetic_audiences/survey_agent/response_schema.py` and
`tests/test_response_schema.py`. These checks did not apply formatting fixes.
Only this development log was edited while recording the entry.

The full suite contains 46 response-model cases and 2 environment cases,
for a total of 48. Of the response-model cases, 24 exercise the factory.
Coverage measures executed statements and branches; 100% does not establish
that every possible input or failure mode has been tested.

#### Focused factory tests — user-reported CLI run

Command run from the LLM-Simulation directory:

```bash
.venv/bin/python -m pytest tests/test_response_schema.py -k configured_rating -v --no-cov
```

Environment: macOS, Python 3.11.17, pytest 8.3.5.
Pytest collected 46 cases from this test file, selected 24 factory cases,
and deselected the other 22 cases.

```text
test_configured_rating_accepts_valid_values[0] PASSED
test_configured_rating_accepts_valid_values[5] PASSED
test_configured_rating_accepts_valid_values[10] PASSED
test_configured_rating_rejects_invalid_values[-1] PASSED
test_configured_rating_rejects_invalid_values[11] PASSED
test_configured_rating_rejects_invalid_values[4.5] PASSED
test_configured_rating_rejects_invalid_values[4] PASSED
test_configured_rating_rejects_invalid_values[4.0] PASSED
test_configured_rating_rejects_invalid_values[True] PASSED
test_configured_rating_rejects_invalid_values[None] PASSED
test_configured_rating_requires_an_answer PASSED
test_configured_rating_uses_labels PASSED
test_configured_rating_copies_labels PASSED
test_configured_rating_models_have_independent_rules PASSED
test_configured_rating_answers_are_separate PASSED
test_configured_rating_roundtrips_json PASSED
test_configured_rating_rejects_invalid_bounds[3-3] PASSED
test_configured_rating_rejects_invalid_bounds[7-1] PASSED
test_configured_rating_rejects_invalid_bounds[True-7] PASSED
test_configured_rating_rejects_invalid_labels[labels0] PASSED
test_configured_rating_rejects_invalid_labels[labels1] PASSED
test_configured_rating_rejects_invalid_labels[labels2] PASSED
test_configured_rating_rejects_invalid_labels[labels3] PASSED
test_configured_rating_schema_describes_rules PASSED

24 passed, 22 deselected in 0.17s
```

Coverage was not measured in this focused run because the command used
`--no-cov`. The progress percentages in pytest's verbose output indicate
test completion, not code coverage. The 100% coverage reported above belongs
to the separate full-suite run.

#### Verification during documentation review — 24 October 2026

The same four commands listed under initial factory checks were rerun during
this documentation review:

- Ruff lint and Mypy passed.
- Ruff formatting still reported that both Python files would be reformatted.
- The full offline suite passed: **48 passed in 0.17s**.
- Coverage remained **100%**, including measured branches.

No formatting fixes or Python edits were applied during this review.
These are new observations; the earlier results and timings above are retained.

### Scope and follow-up

- The factory is not yet connected to survey JSON or an agent.
- Survey configuration integration belongs to roadmap step 4.
- Agent conversation isolation requires separate tests in the engine
  and persona increments.
- Main documentation updates remain deferred for team review.
- Review documentation of the factory extension and strict integer rules
  in `docs/reference-review.md` when the team reviews this increment.
- This documentation review changes only this development log. It does not
  change dependencies, package exports, Python code, or reference-project files.

---

# Development Log 3 - 25 October 2026

## Increment: Research roadmap and testing documentation

Implementation: Two documentation guides created; development record restored.
Team review: Pending.

### Purpose

Document the creation of additional project guides, what they are intended for,
and the possible future work discussed. Plan toward a working research study
while preserving a reusable survey engine for other projects, personas, and
experimental conditions. Record documentation work even when no code changes.

### Changes made

Created [research_roadmap.md](research_roadmap.md) in `docs/jdev_docs/`:

- Describes the current foundation and remaining implementation work.
- Compares research-first, framework-first, and balanced development paths.
- Recommends building reusable components as the first study needs them,
  with a small second scenario to reveal assumptions specific to IoT.
- Defines phases and completion evidence, linked to the original roadmap.
- Lists questions about study conditions, respondent memory, sampling,
  evaluation, provider costs, and reproducibility for the team to resolve.
- Separates reusable engine responsibilities from study-specific inputs.

Created [testing_and_run_commands.md](testing_and_run_commands.md) in
`docs/jdev_docs/`:

- Explains environment setup and how to use the correct project interpreter.
- Provides full-suite and focused text, binary, Likert, and factory test commands.
- Explains coverage, deselected tests, and test progress percentages.
- Documents lint, types, formatting previews, and project gates.
- Identifies commands that can edit files.
- Includes two runnable factory examples and troubleshooting guidance.
- Distinguishes currently available commands from future agent and CLI features.

Updated this existing `dev_log.md` to record the documentation work. This entry
does not indicate that any of the planned simulation features were implemented.
The dates currently recorded in the two guides were preserved during restoration.

### Reference reviewed

The separate `synthetic-audiences-master/` project informed the roadmap,
including its survey schemas, sequential agent, IoT persona configuration,
pipeline, and fake-model helper. The reference remains comparison material.
Its IoT-specific behaviour is not intended to become a dependency of the
reusable core. No reference-project files were edited.

### Verification during guide creation

The following checks were performed when the guides were created:

| Check | Observed result |
| --- | --- |
| Ruff lint | Passed |
| Ruff formatting | Two Python files would be reformatted; no fixes applied |
| Mypy | Passed |
| Full offline suite | 48 passed in 0.15s |
| Coverage | 100%, including measured branches |
| Unlabelled factory example | Stored 8 and rejected 11 on a 0–10 scale |
| Labelled factory example | Stored 3 and returned `Agree` |
| Documentation | Relative links, code fences, and whitespace checked |

Installation commands were not executed. No live LLM calls, remote CI checks,
commits, or publishing were performed. Passing code tests does not establish
that simulated answers resemble human research responses.

### Possible future work

These are proposed directions for team review, not completed features:

1. Agree on the first study's questionnaire, human dataset, experimental
   conditions, expected outputs, and research success criteria.
2. Resolve outstanding formatting findings and design single-choice and
   multiple-choice response models with explicit selection rules.
3. Build survey models, question IDs, JSON loading, earlier-answer placeholders,
   and integration with the configurable-rating factory.
4. Build a sequential respondent with the reference's fake model first,
   validating known answers and keeping normal tests offline.
5. Introduce reusable personas and separate conditions. Verify that respondents
   cannot access each other's histories, including during concurrent execution.
6. Adapt the IoT study and introduce a small second scenario to check reusability.
7. Add an explicitly enabled live pilot, followed by sampling, batch execution,
   stable source-person links, exports, checkpoint/resume, and a CLI as needed.
8. Compare synthetic and human results using the team's agreed evaluation plan.
9. Update the commands guide as features become runnable, and record both code
   and documentation work in this development log.

The roadmap contains the detailed alternatives and open questions. The commands
guide explains usage. This log records what was done and the future directions
discussed at this stage.

### Restoration and file review

On 25 October 2026, inspection found that the saved `dev_log.md` ended after
Development Log 2. Development Log 3 was missing and has been appended again.
An incomplete factory-description sentence in Log 2 was also restored.
The cause of the missing content could not be determined from these files.

The roadmap and testing guide retained their main sections, research questions,
commands, and examples. They were checked and left unchanged. Their current
dates and other edits were preserved rather than replaced with earlier versions.

Before restoration, these checks were run:

```bash
.venv/bin/python -m ruff check .
.venv/bin/python -m ruff format --check .
.venv/bin/python -m mypy
.venv/bin/python -m pytest -q
```

Ruff lint and Mypy passed. The suite passed **48 tests in 0.12s** with
**100% measured coverage**. Ruff formatting still flagged the two response-model
and test files; no formatting fixes were applied.

### Scope

The documentation work produced the roadmap and commands guide. This restoration
edited only `docs/jdev_docs/dev_log.md`. No code, tests, dependencies, original
roadmap, README, architecture, or reference files were edited.

### Team review

Pending.

The team will review the proposed research direction and next increments before
implementation proceeds.

---

# Development Log 4 - 27 October 2026

## Increment: Case-sensitive single-choice categorical responses

Implementation: Model, factory, and tests added with user approval.
Team review: Pending.

### Purpose

Continue roadmap step 3 by supporting questions that require exactly one
selection from a configured list. For example, a device question can accept
`Smart TV`, `Smart Speaker`, or `Smart Camera` and reject an unlisted answer.
Keep the choices configurable so the same response machinery can serve other
research projects without embedding IoT-specific options in the core.

### Design decision: Case-sensitive matching

For now, preserve every configured choice exactly and require case-sensitive
matching. `Smart TV` is accepted when configured; `smart tv` and `SMART TV`
are rejected. Answers are not automatically trimmed: ` Smart TV ` does not
match `Smart TV`.

Case-distinct configured choices such as `Yes` and `YES` are treated as separate
choices. Identical duplicate choices are rejected. Case-insensitive matching
with normalization may be considered later; it was not implemented here.

### Changes made

In `synthetic_audiences/survey_agent/response_schema.py`:

- Added `CategoricalResponse`, based on the existing shared response model.
- Added `create_categorical_response`, accepting a non-empty list of choices.
- Rejected non-string, empty, or whitespace-only choices and identical duplicates.
- Created explicit string-enum values that preserve the supplied choice text.
- Used internal enum identifiers such as `OPTION_0`; stored answers contain the
  selected choice text, not those internal identifiers.
- Included the allowed choices in the generated JSON schema for future use
  by the survey engine and provider integration.
- Returned the selected string unchanged from `answer_as_str()`.

The model's choices are established when the factory is called. Later additions
to the caller's original list do not change the generated model's allowed values.
Different generated models have their own allowed choices.

Mypy initially reported that it could not infer enum members created from
runtime input. Added a narrowly scoped `type: ignore[misc]` and an explanatory
comment at the dynamic enum construction, consistent with the reference's
handling of this limitation. No broad type-check suppression was introduced.

### Difference from the reference

The reference's generic categorical factory uses `StrEnum.auto()`, which
lowercases choice values. This implementation deliberately supplies explicit
values instead, preserving the configured spelling and capitalization.
The shared categorical response structure follows the reference's approach.

This encoding difference was discussed and agreed before implementation.
Existing text, binary, seven-point Likert, and configurable-rating behaviour
was preserved. Updating the main `docs/reference-review.md` remains a
follow-up; this entry does not claim that document was updated.

### Tests added

Added 21 categorical test cases to `tests/test_response_schema.py`:

| Behaviour | Cases |
| --- | --- |
| Accept each allowed device choice and preserve its string | 3 |
| Reject unknown, wrong-case, padded, empty, null, numeric, or multiple answers | 8 |
| Reject a missing answer | 1 |
| Reject empty choice lists, blank choices, or identical duplicates | 4 |
| Preserve case-distinct choices | 1 |
| Isolate allowed choices from later changes to the caller's list | 1 |
| Keep different generated models' choice sets independent | 1 |
| Preserve an answer through JSON serialization and reloading | 1 |
| Expose allowed choices and the required answer in JSON schema | 1 |

Model-level independence does not establish agent conversation isolation.
That requires separate tests when the respondent engine is built.

### Verification results

Before implementation, both existing project gates passed.
The focused categorical tests were then run with:

```bash
.venv/bin/python -m pytest tests/test_response_schema.py -k categorical_response -v --no-cov
```

Observed result: **21 passed, 46 deselected in 0.07s**.
This command did not measure coverage because it used `--no-cov`.

After addressing the dynamic-enum type-check limitation and formatting the
new code, the final checks were:

```bash
.venv/bin/python -m pre_commit run --all-files
.venv/bin/python -m pre_commit run --hook-stage pre-push --all-files --verbose
```

| Check | Observed result |
| --- | --- |
| Ruff lint and formatting | Passed |
| Mypy | Passed |
| YAML, JSON, TOML, whitespace, and end-of-file checks | Passed |
| Full offline suite | 69 passed in 0.13s |
| Coverage | 100%, including measured branches; 90% requirement met |
| Git diff whitespace check | Passed |

The suite now has 67 response-model cases and 2 environment cases, for a total
of 69. The 100% coverage result belongs to the full-suite run, not the focused
run. Coverage does not prove every possible input has been tested.
All tests were offline; no real LLM was used.

### Files affected

| File | Change |
| --- | --- |
| `synthetic_audiences/survey_agent/response_schema.py` | Added categorical model and factory |
| `tests/test_response_schema.py` | Added 21 categorical test cases |
| `docs/jdev_docs/dev_log.md` | Added this entry after implementation |

Only this development log was edited during the documentation update.
Earlier log entries and their dates were preserved. No dependencies, package
exports, other documentation, or reference-project files were changed in this
increment. No commit or push was performed for these changes by the assistant.

### Possible future work

- Review the single-choice behaviour and this entry with the team.
- Record the agreed reference difference in `docs/reference-review.md` when
  the documentation follow-up is authorized.
- Design multiple-choice responses, including minimum/maximum selections and
  duplicate handling, before implementation.
- Introduce response-type selection and survey/question models after the
  required answer types are ready.
- Add the categorical command and updated test counts to the commands guide
  during a separately authorized documentation update.

### Team review

Pending.

Case-sensitive matching is the current agreed design. Any later change to
matching or stored choice encodings should be explicitly reviewed and documented.
