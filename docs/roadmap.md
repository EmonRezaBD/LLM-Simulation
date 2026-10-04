# Incremental roadmap

Cycle: read the original function → explain → implement → test → debug → commit → push.

| Step | Increment | Checkpoint |
| --- | --- | --- |
| 1 | Python 3.11, editable installation, VS Code | Test passes; learner observes breakpoint |
| 2 | Local hooks and GitHub Actions | Passing suite and deliberate failure are detected |
| 3 | Response models and configurable scales | Valid values pass; invalid values fail |
| 4 | Survey models, JSON, identifiers, placeholders | Three-question survey loads and renders |
| 5 | Single respondent with reference fake model | Sequential answers and inspectable state |
| 6 | Reusable persona | Separate identities and isolated histories |
| 7 | IoT scenario | No IoT imports in the core |
| 8 | Real model injection | One explicitly enabled small live-provider test |
| 9 | Audience sampling | Traceable identities and correct conditions |
| 10 | Shared pipeline, results, provenance, resume | Resume without duplicate completed respondents |
| 11 | Configuration-driven CLI | Same pipeline runs different scenario files |
| 12 | Different survey and human comparison | Engine reused for supported types; fidelity assessed |

The first increment implements the setup for steps 1–2. The interactive VS Code
breakpoint remains a learner checkpoint. Later steps have not been implemented.
