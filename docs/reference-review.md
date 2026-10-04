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

No reference runtime behaviour has been ported or validated by this scaffold yet.
