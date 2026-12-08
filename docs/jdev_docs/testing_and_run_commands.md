# Testing and running the current code

Updated: 8 December 2026. Commands target macOS/Linux and Python 3.11.

This guide covers the current LLM-Simulation implementation. The current code
validates answers, loads JSON questionnaires, and runs them sequentially with a
caller-supplied respondent. An offline preset-answer example is below. There is
no live-provider integration or simulation CLI yet.
See [the research roadmap](research_roadmap.md) for planned capabilities and
[the development log](dev_log.md) for historical results.

## 1. Open the correct project and interpreter


codex resume 01a15969-6079-78e0-b420-0c7a7a8552bc

rseume codex chat

From the parent `HCI-Cultural-Agent` folder:

```bash
cd LLM-Simulation
```

If already inside LLM-Simulation, do not run that command again. Check location
and interpreter:

```bash
pwd
.venv/bin/python --version
.venv/bin/python -c 'import synthetic_audiences; print(synthetic_audiences.__file__)'
```

Expect Python 3.11.x and an import path inside this LLM-Simulation checkout.
The sibling reference project has the same `synthetic_audiences` package name;
do not install it into this environment or run its tests as the rebuild's tests.

Optional terminal activation:

```bash
source .venv/bin/activate
```

Commands below explicitly use `.venv/bin/python`, so activation is not required.

## 2. First-time setup only

Skip environment creation if a working Python 3.11 `.venv` already exists.
These commands create/install files, may download packages, and install local Git hooks:

```bash
python3.11 -m venv .venv
.venv/bin/python -m pip install -r requirements-dev.txt
.venv/bin/python -m pip install --no-deps -e '.[dev]'
.venv/bin/python -m pre_commit install
```

The editable installation lets imports use the working source. Installation is
not an offline operation; ordinary tests are configured to disable socket access.

## 3. Full test suite and coverage

Run after a meaningful code change:

```bash
.venv/bin/python -m pytest -v
```

This runs all tests under `tests/`, measures package coverage including branches,
prints missing lines, and enforces the configured 90% coverage minimum.
For shorter output:

```bash
.venv/bin/python -m pytest -q
```

At this guide's creation, 48 cases passed: 46 response-model cases plus
2 environment cases. Counts will change as tests are added.
Pytest can write `.pytest_cache`, bytecode, and `.coverage` artifacts; it does not
edit source files. Coverage reports may replace the results of a previous run.

## 4. Focused tests without coverage

Use these commands to see individual results for one feature:

```bash
# Text responses
.venv/bin/python -m pytest tests/test_response_schema.py -k text_response -v --no-cov

# Binary responses
.venv/bin/python -m pytest tests/test_response_schema.py -k binary_response -v --no-cov

# Seven-point Likert responses
.venv/bin/python -m pytest tests/test_response_schema.py -k likert -v --no-cov

# Configurable rating factory
.venv/bin/python -m pytest tests/test_response_schema.py -k configured_rating -v --no-cov

# All response-model tests
.venv/bin/python -m pytest tests/test_response_schema.py -v --no-cov

# Environment checks
.venv/bin/python -m pytest tests/test_environment.py -v --no-cov
```

Expected feature counts at creation: text 3, binary 4, Likert 15, factory 24.
`-k` selects names matching the expression. “Deselected” means intentionally
excluded, not failed. `--no-cov` disables coverage for this run. Progress such as
`[100%]` means test completion, not 100% code coverage.

Run one exact test by its node ID:

```bash
.venv/bin/python -m pytest tests/test_response_schema.py::test_configured_rating_schema_describes_rules -v --no-cov
```

## 5. Focused coverage

```bash
.venv/bin/python -m pytest tests/test_response_schema.py \
  -k configured_rating -v \
  --cov=synthetic_audiences.survey_agent.response_schema \
  --cov-report=term-missing \
  --cov-fail-under=0
```

Replace `configured_rating` with `likert` to inspect coverage produced by Likert
tests. Existing pytest configuration also requests package coverage, so the
report may include other package files. In all cases, the response-schema
percentage covers the whole file, not just the selected class or factory.
Use the missing-line report to locate unexecuted code. A lower percentage is
expected when other features' tests are excluded.

`--cov-fail-under=0` changes the threshold for this invocation only. It does not
edit project configuration or satisfy the normal full-suite gate.

To read the latest stored coverage results without rerunning tests:

```bash
.venv/bin/python -m coverage report -m
```

This reports whichever coverage-enabled run wrote `.coverage` most recently;
it does not necessarily describe the full suite. Run the full suite again when
you need an authoritative full-suite report. Even 100% coverage does not prove
all possible inputs are correct or that answers resemble human responses.

## 6. Lint, formatting preview, and types

These commands do not apply source fixes:

```bash
.venv/bin/python -m ruff check .
.venv/bin/python -m ruff format --check .
.venv/bin/python -m ruff format --diff .
.venv/bin/python -m mypy
```

Ruff checks style and suspicious code; formatting checks layout; Mypy checks
types. Passing tests does not guarantee these checks pass. Tools may write caches.

To apply formatting after reviewing the diff, the following command EDITS the
two named files:

```bash
.venv/bin/python -m ruff format \
  synthetic_audiences/survey_agent/response_schema.py \
  tests/test_response_schema.py
```

Then review the changes and rerun checks:

```bash
git diff -- synthetic_audiences/survey_agent/response_schema.py tests/test_response_schema.py
.venv/bin/python -m ruff format --check .
```

## 7. Project gates before committing or publishing

Run both commands separately and check each result:

```bash
.venv/bin/python -m pre_commit run --all-files
.venv/bin/python -m pre_commit run --hook-stage pre-push --all-files
```

The first runs lint, formatting checks, types, and file validators. Its whitespace
and end-of-file hooks can MODIFY files. The second runs the full offline test
suite and coverage gate. Neither command commits or pushes anything.

`--all-files` uses Git-tracked files; newly created, untracked documents may not
be included. Inspect status and review new files too:

```bash
git status --short
git diff --check
git diff
```

`git diff` does not display the contents of untracked files. Open those files
directly. Staging, committing, and pushing are separate team workflow decisions.

## 8. Run the factory directly — no LLM

Paste this complete command into the terminal from LLM-Simulation. It runs
Python from standard input and does not create a script file:

```bash
.venv/bin/python - <<'PY'
from pydantic import ValidationError
from synthetic_audiences.survey_agent.response_schema import create_rating_response

Rating = create_rating_response(minimum=0, maximum=10)
answer = Rating(response=8)
print(answer.model_dump())
print(answer.answer_as_str())

try:
    Rating(response=11)
except ValidationError:
    print("Rejected 11: outside the 0–10 scale.")
PY
```

Expected output:

```text
{'response': 8}
8
Rejected 11: outside the 0–10 scale.
```

Example with a complete label mapping:

```bash
.venv/bin/python - <<'PY'
from synthetic_audiences.survey_agent.response_schema import create_rating_response

Agreement = create_rating_response(
    minimum=1,
    maximum=3,
    labels={1: "Disagree", 2: "Neutral", 3: "Agree"},
)
answer = Agreement(response=3)
print(answer.model_dump())
print(answer.answer_as_str())
PY
```

Expected output:

```text
{'response': 3}
Agree
```

This example does not replace the existing seven-point Likert scale. The new
factory requires actual integers: `"4"`, `4.0`, `True`, fractions, and out-of-range
answers are invalid. Each use creates an answer object; no agent is involved.

## 9. Troubleshooting

| Symptom | What to check |
| --- | --- |
| `.venv/bin/python` not found | Confirm the current directory and whether the environment was created |
| Python-version test fails | Use Python 3.11, not a system Python with a different minor version |
| Import or distribution-metadata error | Verify interpreter/import path and the editable installation |
| No tests selected | Check spelling of the `-k` expression and the current test names |
| Tests pass but coverage gate fails | A focused selection may not cover the package; use `--no-cov` for focused results and run the full suite separately |
| Ruff says “would reformat” | Preview with `--diff`; apply formatting only when ready to edit |
| ValidationError in a manual example | Inspect the supplied answer and scale rules; rejection may be intended |
| A reference CLI command is unavailable | The rebuild has no simulation CLI yet; do not use the sibling project's commands as if they were implemented here |

## 10. Future commands

Add agent, scenario, batch, resume, and live-provider commands only when those
features exist and their usage has been verified. A declared `live` pytest marker
alone does not create a live test or provider workflow. Normal tests must remain
offline; future provider tests require explicit opt-in.

When recording results, include the exact command, whether coverage was enabled,
selected/deselected counts, observed result, and unresolved failures. Never replace
historical output with an expected result from newer code.

## 11. Load and validate a JSON survey — no LLM

Added 8 December 2026. Run these commands from `LLM-Simulation/`.
The [example questionnaire](example_survey.json) demonstrates the file format;
it is a loading example, not a validated research instrument. It does not
implement branching or skip questions for people who answer No.

Run only the survey structure and JSON-loading tests:

```bash
.venv/bin/python -m pytest tests/test_survey_schema.py -v --no-cov
```

Load the example and print each question's ID and answer type:

```bash
.venv/bin/python - <<'PY'
from synthetic_audiences.survey_agent import Survey

survey = Survey.from_json_path("docs/jdev_docs/example_survey.json")
print(f"Loaded {len(survey.root)} questions")
for question in survey.root:
    print(question.question_id, question.response_type.value)
PY
```

Expected output:

```text
Loaded 3 questions
q1 binary
q2 likert
q3 categorical
```

The file must contain a nonempty JSON array. Each question requires
`question_id`, `question`, and `response_type`. IDs must be unique within the
survey; IDs and question text must be nonblank strings. Their spelling and
whitespace are preserved, and IDs are compared exactly, including case.
Keep ID spelling consistent. Unknown question fields are rejected.

`response_type_kwargs` defaults to `{}`. Settings are checked on loading:

| Response type | Settings |
| --- | --- |
| `free_form`, `binary`, `likert` | None; omit settings or use `{}` |
| `rating` | `minimum`, `maximum`, optional complete `labels` mapping |
| `categorical` | `choices` |
| `multi_categorical` | `choices`, optional `min_selections` and `max_selections` |

All identifiers and choices remain case-sensitive. Existing response encodings
and rules apply. Unknown settings are rejected, and numeric settings must be
numbers of the required type, not strings or booleans.

JSON rating-label keys must use canonical integer spelling, such as
`"labels": {"0": "Low", "1": "High"}` for a 0–1 scale. JSON loading converts
those keys to integers. Keys like `"01"`, `"+1"`, `"-0"`, and `"1.0"` are
rejected. Python `Survey.model_validate(...)` still requires integer label keys;
use `model_validate_json(...)` for JSON text, or `from_json_path(...)` for a file.

`question.get_response_schema()` returns the existing answer model for that
question. Loading the questionnaire does not generate answers or call an LLM.
Invalid JSON or survey configuration raises Pydantic `ValidationError`;
missing files raise `FileNotFoundError`. Validation applies at construction or
loading, not subsequent assignment or edits to nested lists/dictionaries.
Create/load a new validated survey when changing its configuration.

After focused testing, run the full suite with `.venv/bin/python -m pytest -q`
to measure package coverage and enforce the normal 90% gate.

## 12. Practice running a survey with preset answers — no LLM

Added 8 December 2026. Run from `LLM-Simulation/` using the project interpreter.

Focused runner tests (including separate respondent state):

```bash
.venv/bin/python -m pytest tests/test_survey_runner.py -v --no-cov
```

Run the example questionnaire with manually specified answers:

```bash
.venv/bin/python - <<'PY'
from synthetic_audiences.survey_agent import Survey, run_survey

survey = Survey.from_json_path("docs/jdev_docs/example_survey.json")
preset_answers = {"q1": 1, "q2": 6, "q3": "Smart speaker"}

def practice_respondent(question):
    return {"response": preset_answers[question.question_id]}

result = run_survey(survey, practice_respondent, respondent_id="participant-a")
print(result.model_dump_json(indent=2))
PY
```

Expected output:

```json
{
  "respondent_id": "participant-a",
  "answers": {
    "q1": 1,
    "q2": 6,
    "q3": "Smart speaker"
  }
}
```

This command prints results; it does not save a file or generate AI answers.
Change the preset Likert answer to `9` to try the failure path. The runner raises
`SurveyRunError` identifying `participant-a` and `q2`, with the original
validation error chained underneath. It does not ask `q3` after that failure.

The respondent is a callable that receives one `SurveyQuestion` copy at a time
and returns an answer payload such as `{"response": 1}`. The runner validates
the payload using the question's existing response schema, then stores its
encoded value under the question ID. Numeric encodings remain numeric, and
multiple selections remain ordered lists. Results can be serialized with
`model_dump_json()`; reloading `SurveyResult` alone validates its structure, not
each answer against a questionnaire.

Each call returns its own result. Use a fresh stateful respondent instance for
each participant/run, with a unique respondent ID for your study. IDs are
required nonblank strings but are not tracked globally. The runner provides no
previous answers, other respondents' data, or conversation history. Its tests
exercise separate instances, including interleaved runs; they do not prove
independence or realism of future live-model agents. Reusing a shared stateful
callable can share that callable's state, which the runner cannot control.

The runner revalidates a survey snapshot before asking anything and passes
separate question copies to the respondent. Invalid survey configuration or an
invalid respondent ID raises `ValidationError` before respondent calls. A call
or answer-validation failure raises `SurveyRunError` and stops immediately:
no retries, partial-result return, persistence, or checkpoint/resume are provided.
Respondent side effects cannot be rolled back. Result objects remain mutable.

The fake in `tests/fakes.py` adapts the reference's sequential canned JSON
responses. Its queue and question record belong to each instance, and it raises
an error when answers run out instead of cycling. It is a test helper, not an
installed provider adapter. Normal tests remain offline with sockets disabled.
