"""Validated, ordered questionnaires loaded from Python values or JSON."""

import re
from copy import deepcopy
from pathlib import Path
from typing import Any, Self

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    RootModel,
    ValidationInfo,
    field_validator,
    model_validator,
)

from .response_schema import BuiltInResponseType, _GenericResponseModel


class SurveyQuestion(BaseModel):
    """Question text, a stable identifier, and validated answer settings.

    Text and identifiers retain their exact spelling. Validation runs when
    constructing/loading a question, not on later assignment or nested edits.
    """

    model_config = ConfigDict(extra="forbid", strict=True)

    question_id: str
    question: str
    response_type: BuiltInResponseType = Field(strict=False)
    response_type_kwargs: dict[str, Any] = Field(default_factory=dict)

    @field_validator("question_id", "question")
    @classmethod
    def _require_nonblank_text(cls, value: str) -> str:
        if not value.strip():
            raise ValueError("Question IDs and question text must not be blank.")
        return value

    @field_validator("response_type_kwargs")
    @classmethod
    def _prepare_settings(
        cls, settings: dict[str, Any], info: ValidationInfo
    ) -> dict[str, Any]:
        # Own nested settings so edits to the caller's choices/labels cannot
        # change a question that has already been validated.
        settings = deepcopy(settings)
        if info.mode == "json" and info.data.get("response_type") is (
            BuiltInResponseType.RATING
        ):
            labels = settings.get("labels")
            if isinstance(labels, dict):
                converted: dict[int, Any] = {}
                for key, label in labels.items():
                    if not re.fullmatch(r"0|-?[1-9][0-9]*", key):
                        raise ValueError(
                            "JSON rating label keys must be canonical integers "
                            '(for example "0", "1", or "-1").'
                        )
                    converted[int(key)] = label
                settings["labels"] = converted
        return settings

    @model_validator(mode="after")
    def _validate_answer_settings(self) -> Self:
        self.get_response_schema()
        return self

    def get_response_schema(self) -> type[_GenericResponseModel[Any]]:
        """Select the answer model using this question's validated settings."""
        return self.response_type.get_answer_schema(**self.response_type_kwargs)


class Survey(RootModel[list[SurveyQuestion]]):
    """A nonempty questionnaire in asking order, with unique question IDs.

    Validation applies at construction/loading; do not mutate validated surveys
    in place. This container does not run agents or render answer placeholders.
    """

    model_config = ConfigDict(strict=True)

    root: list[SurveyQuestion] = Field(min_length=1)

    @model_validator(mode="after")
    def _require_unique_ids(self) -> Self:
        seen: set[str] = set()
        for question in self.root:
            if question.question_id in seen:
                raise ValueError(f"Duplicate question_id: {question.question_id!r}.")
            seen.add(question.question_id)
        return self

    @classmethod
    def from_json_path(cls, path: str | Path) -> Self:
        """Read a UTF-8 JSON array and validate all questions and settings.

        Invalid JSON/configuration raises Pydantic ValidationError. Filesystem
        and encoding errors propagate to the caller.
        """
        return cls.model_validate_json(Path(path).read_text(encoding="utf-8"))
