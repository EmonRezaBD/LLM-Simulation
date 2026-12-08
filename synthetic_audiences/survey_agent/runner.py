"""Run one questionnaire sequentially with a caller-supplied respondent."""

from collections.abc import Callable

from pydantic import BaseModel, ConfigDict, JsonValue, field_validator

from .survey_schema import Survey, SurveyQuestion


class SurveyResult(BaseModel):
    """One respondent's answers, keyed by question ID in asking order.

    Values use the existing response encodings, without the outer ``response``
    key. The runner validates each answer against the question before storing
    it. Loading a result alone checks its structure, not the survey's rules.
    """

    model_config = ConfigDict(extra="forbid", strict=True)

    respondent_id: str
    answers: dict[str, JsonValue]

    @field_validator("respondent_id")
    @classmethod
    def _require_respondent_id(cls, value: str) -> str:
        if not value.strip():
            raise ValueError("respondent_id must not be blank.")
        return value


class SurveyRunError(RuntimeError):
    """A respondent call or answer validation failed at a specific question."""

    def __init__(self, respondent_id: str, question_id: str) -> None:
        self.respondent_id = respondent_id
        self.question_id = question_id
        super().__init__(
            f"Survey run for respondent {respondent_id!r} failed at "
            f"question {question_id!r}."
        )


def run_survey(
    survey: Survey,
    respondent: Callable[[SurveyQuestion], object],
    *,
    respondent_id: str,
) -> SurveyResult:
    """Ask questions in order and validate each returned response payload.

    The callable receives a separate question copy and returns a payload such
    as ``{"response": 1}``. Use a separate stateful respondent instance for
    each run. No previous answers or other respondents are supplied to it.

    Validate a snapshot of the survey before making any calls. Stop at the
    first call/validation error, preserving it as SurveyRunError.__cause__.
    No partial result is returned, retries made, or files written. The runner
    cannot undo side effects in a caller-supplied respondent.
    """
    result = SurveyResult(respondent_id=respondent_id, answers={})
    snapshot = Survey.model_validate(survey.model_dump())
    for question in snapshot.root:
        schema = question.get_response_schema()
        try:
            payload = respondent(question.model_copy(deep=True))
            # Revalidate even if a respondent returns an existing model whose
            # fields may have been changed since it was first validated.
            if isinstance(payload, BaseModel):
                payload = payload.model_dump()
            answer = schema.model_validate(payload)
        except Exception as exc:
            raise SurveyRunError(respondent_id, question.question_id) from exc
        result.answers[question.question_id] = answer.model_dump(mode="json")[
            "response"
        ]
    return result
