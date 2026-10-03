# Project instructions

Build a reusable survey simulation library incrementally, using the uploaded
`synthetic-audiences-master(1).zip` as a separate reference. Explain each module
before progressing to the next roadmap step.

- Use Python 3.13 and the project `.venv`.
- Preserve the `synthetic_audiences` package name and original layer boundaries.
- `survey_agent/` must never import `iot_case_study/`, `cli/`, or `pipeline/`.
- Future shared `pipeline/` operations must remain independent of IoT details.
- Use Pydantic models for future validated data boundaries.
- Reuse/adapt the reference `FakeChatModel` when the respondent engine is built.
- Keep normal tests offline. Provider tests must be explicitly enabled and never
  run in normal CI. Do not add provider credentials to Git.
- Do not silently change existing response encodings or copy misleading docs.
- Record necessary departures from the reference in `docs/reference-review.md`.
- Before editing, inspect Git status/history and run the existing checks.
- Before committing/publishing, run both commands:

```bash
.venv/bin/python -m pre_commit run --all-files
.venv/bin/python -m pre_commit run --hook-stage pre-push --all-files
```

Keep coverage at least 90% as actual implementation is introduced. Describe why
the change is needed in the commit message. Do not claim a VS Code breakpoint or
a remote CI run was verified unless it was observed.
