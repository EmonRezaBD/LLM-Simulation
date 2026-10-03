# Architecture

The import package remains `synthetic_audiences`; the installation/distribution
name is `llm-simulation`, matching the new GitHub project.

Only the package marker and development tests exist in this first increment.
The following are planned boundaries, not implemented APIs:

| Layer inside `synthetic_audiences/` | Responsibility | Dependency boundary |
| --- | --- | --- |
| `survey_agent/` | Response types, questions, sequential respondent engine | No imports from scenarios, pipeline, or CLI |
| `pipeline/` | Shared batching, results, provenance, checkpoint/resume | Generic inputs; no IoT-specific imports |
| `iot_case_study/` | IoT survey, persona mapping, prompt, conditions, data mapping | Uses generic engine and shared pipeline |
| `cli/` | Parse configuration and select a scenario | Delegates all research logic |

Retain Pydantic models at validated data boundaries and public package exports.
The precise generic persona and scenario interfaces will be introduced in their
roadmap steps instead of inventing unused abstractions now.

Each scenario supplies its questionnaire, prompt, persona mapping, and conditions.
The proposed shared pipeline is an intentional extension of the reference, where
pipeline orchestration lives inside `iot_case_study/`.

New question types can require a response-schema extension. The second survey
will test reuse for supported question types; it cannot establish support for
every possible research protocol.
