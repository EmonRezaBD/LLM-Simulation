# LLM-Simulation

[![Tests](https://github.com/EmonRezaBD/LLM-Simulation/actions/workflows/test.yaml/badge.svg)](https://github.com/EmonRezaBD/LLM-Simulation/actions/workflows/test.yaml)

A step-by-step rebuild of a reusable synthetic-audience pipeline, using the
uploaded Synthetic Audiences implementation and tests as a reference.

Goal: change the questionnaire, persona mapping, prompt, and experimental
conditions for a new research scenario while keeping the supported survey engine
reusable. Human correspondence must be evaluated; valid JSON alone is not evidence
of human-like behaviour.

**Current increment: development setup and automated checks only.** The survey
agent, persona models, scenarios, pipeline, and CLI have not been implemented.

## Set up on macOS

Have Git, Python 3.11, and VS Code installed. Then:

```bash
git clone https://github.com/EmonRezaBD/LLM-Simulation.git
cd LLM-Simulation
python3.11 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
python -m pip install --no-deps -e '.[dev]'
python -m pre_commit install
python -m pytest -v
```

`-e` makes imports use the working source files, so edits take effect without
reinstalling. The development requirements pin tool dependencies; no LLM provider
package or credentials are needed. The hooks use `.venv/bin/python`, matching
macOS and Linux. Each new clone needs `pre_commit install`; hooks are local.

If Python 3.11 is managed by `uv`, `uv python install 3.11` followed by
`uv venv --python 3.11 --seed .venv` can replace the `python3.11 -m venv` command.

If you already cloned the project and your `.venv` uses Python 3.11, keep it.
In VS Code's terminal, from the project folder, run:

```bash
git pull --ff-only
source .venv/bin/activate
python --version
python -m pip install -r requirements-dev.txt
python -m pip install --no-deps -e '.[dev]'
python -m pre_commit install
python -m pytest -v
```

Check that `python --version` reports `3.11.x` before installing packages.
The package, lint/type checks, and Linux/macOS CI all target Python 3.11.

## First debugging exercise

1. Open this folder in VS Code and install the recommended Python extensions.
2. Run **Python: Select Interpreter** and select `.venv/bin/python`.
3. Open `tests/test_environment.py` and set a breakpoint on
   `assert installed_version == source_version`.
4. Select **Debug environment test** in Run and Debug and press F5.
5. When paused, inspect `installed_version` and `source_version`, then continue.

The launch configuration disables coverage while debugging to avoid trace-hook
interference. Normal test runs retain the 90% coverage gate. At this stage that
coverage concerns only the package version; it does not validate a simulation.

## Tests and Git workflow

```bash
python -m pre_commit run --all-files
python -m pre_commit run --hook-stage pre-push --all-files
git status
git add <the-files-you-changed>
git commit -m "test: explain the reason for the change"
git push
```

- Pre-commit: Ruff lint/format, mypy, and file validation.
- Pre-push: the full offline pytest suite and coverage gate.
- After push / on pull requests: the same checks on GitHub's Linux and macOS runners.
- Tests run with socket access disabled. When we add the engine, tests will use
  the reference fake model. A separate opt-in live-test path comes at step 8.

GitHub also runs an isolated, intentionally failing test and requires pytest's
failure exit code. The workflow stays green when that expected failure is caught;
the deliberate failure appears in the step log and is never added to our suite.

For a local learning exercise, temporarily change the version assertion to an
incorrect value, run the pre-push command, observe failure, undo your edit, and
run it again. Do not commit the intentional mistake.

Passing checks are configured here. Requiring them before merging is a separate
GitHub branch-rule setting, which this scaffold does not enable.

## Reference and next steps

Keep the uploaded ZIP and its extracted original outside this checkout. The
original code and tests are our comparison material, not the active test suite.
See [reference review](docs/reference-review.md), [architecture](ARCHITECTURE.md),
and [roadmap](docs/roadmap.md).

Next: read and explain the original `survey_agent/response_schema.py`, then build
the first response model and its validation tests together.

Official setup references:
[VS Code testing](https://code.visualstudio.com/docs/python/testing),
[pre-commit](https://pre-commit.com/), and
[GitHub Python CI](https://docs.github.com/en/actions/tutorials/build-and-test-code/python).
