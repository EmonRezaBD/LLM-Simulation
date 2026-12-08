import enum
from abc import ABC, abstractmethod
from typing import Any, Generic, TypeVar

from pydantic import BaseModel, ConfigDict, Field, create_model, field_validator

T = TypeVar("T")


class _GenericResponseModel(BaseModel, Generic[T], ABC):
    """Shared structure for survey answers."""

    model_config = ConfigDict(use_enum_values=True)

    response: T = Field(description="Your response to the question.")

    @abstractmethod
    def answer_as_str(self) -> str:
        """Return the answer as readable text."""


class FreeFormTextResponse(_GenericResponseModel[str]):
    """A survey answer containing text."""

    def answer_as_str(self) -> str:
        """Return the original text."""
        return self.response


class BinaryResponseType(enum.Enum):
    """Allowed values for a yes/no answer."""

    NO = 0
    YES = 1


class BinaryResponse(_GenericResponseModel[BinaryResponseType]):
    """A survey answer using the yes/no encoding."""

    def answer_as_str(self) -> str:
        """Return YES or NO for use in question text."""
        return BinaryResponseType(self.response).name


"""
My current changes are below this comment.
"""


# Seven-point scale Likert Scale Enum
class LikertScaleResponseType(enum.Enum):
    """Allowed answers on the reference's seven-point agreement scale."""

    STRONGLY_DISAGREE = 1
    DISAGREE = 2
    SOMEWHAT_DISAGREE = 3
    NEITHER_AGREE_NOR_DISAGREE = 4
    SOMEWHAT_AGREE = 5
    AGREE = 6
    STRONGLY_AGREE = 7


class LikertScaleResponse(_GenericResponseModel[LikertScaleResponseType]):
    """A survey answer using the reference's seven-point encoding."""

    def answer_as_str(self) -> str:
        """Return the agreement label for use in question text."""
        return LikertScaleResponseType(self.response).name


# Checks the scale settings, then creates a Pydantic response-model class
def create_rating_response(
    *,
    minimum: int,
    maximum: int,
    labels: dict[int, str] | None = None,
) -> type[_GenericResponseModel[int]]:
    """Create an integer rating model with bounds and optional labels."""

    if type(minimum) is not int or type(maximum) is not int:
        raise ValueError("Scale bounds must be integers.")

    if minimum >= maximum:
        raise ValueError("Minimum must be less than maximum.")

    # Copy the labels so later edits to the caller's dictionary
    # cannot change this model's behaviour.
    scale_labels = dict(labels) if labels is not None else None

    if scale_labels is not None:
        expected_count = maximum - minimum + 1

        if len(scale_labels) != expected_count or any(
            type(value) is not int or not minimum <= value <= maximum
            for value in scale_labels
        ):
            raise ValueError("Labels must cover every integer in the scale.")

        if any(
            not isinstance(label, str) or not label.strip()
            for label in scale_labels.values()
        ):
            raise ValueError("Each label must be a non-empty string.")

    description = f"Choose a whole number from {minimum} to {maximum}, inclusive."

    if scale_labels is not None:
        meanings = "; ".join(
            f"{value}: {scale_labels[value]}" for value in range(minimum, maximum + 1)
        )
        description = f"{description} Labels: {meanings}."

    class RatingResponse(_GenericResponseModel[int]):
        """An answer using the configured integer scale."""

        def answer_as_str(self) -> str:
            """Return the configured label, or the number as text."""
            if scale_labels is not None:
                return scale_labels[self.response]
            return str(self.response)

    return create_model(
        "ConfiguredRatingResponse",
        __base__=RatingResponse,
        response=(
            int,
            Field(
                strict=True,
                ge=minimum,
                le=maximum,
                description=description,
            ),
        ),
    )


U = TypeVar("U", bound=enum.StrEnum)


class CategoricalResponse(_GenericResponseModel[U]):
    """A survey answer containing one allowed choice."""

    def answer_as_str(self) -> str:
        """Return the selected choice exactly as stored."""
        return str(self.response)


def _create_choice_enum(choices: list[str]) -> type[enum.StrEnum]:
    """Validate choice configuration and preserve its exact string values."""
    if not isinstance(choices, list) or not choices:
        raise ValueError("Choices must be a non-empty list.")

    if any(not isinstance(choice, str) or not choice.strip() for choice in choices):
        raise ValueError("Each choice must be a non-empty string.")

    if len(set(choices)) != len(choices):
        raise ValueError("Choices must not contain duplicates.")

    # Mypy cannot infer enum members supplied dynamically at runtime.
    choice_enum = enum.StrEnum(  # type: ignore[misc]
        "Choices",
        {f"OPTION_{index}": choice for index, choice in enumerate(choices)},
    )
    return choice_enum


# Single
def create_categorical_response(
    *,
    choices: list[str],
) -> type[CategoricalResponse[enum.StrEnum]]:
    """Create a case-sensitive response model for one selected choice."""
    choice_enum = _create_choice_enum(choices)
    return create_model(
        "ConfiguredCategoricalResponse",
        __base__=CategoricalResponse[enum.StrEnum],
        response=(
            choice_enum,
            Field(
                ...,
                description="Select exactly one of the allowed choices.",
            ),
        ),
    )


class MultiCategoricalResponse(_GenericResponseModel[list[U]]):
    """An ordered list of unique selections from the allowed choices."""

    @field_validator("response")
    @classmethod
    def _reject_duplicates(cls, values: list[U]) -> list[U]:
        """Reject duplicate selections rather than silently removing them."""
        if len(set(values)) != len(values):
            raise ValueError("Selections must not contain duplicates.")
        return values

    def answer_as_str(self) -> str:
        """Join selections in submitted order; an empty selection renders empty."""
        return "; ".join(str(value) for value in self.response)


def create_multi_categorical_response(
    *,
    choices: list[str],
    min_selections: int = 1,
    max_selections: int | None = None,
) -> type[MultiCategoricalResponse[enum.StrEnum]]:
    """Create a case-sensitive multiple-choice model with selection limits.

    Bounds are inclusive. The maximum defaults to the number of choices.
    Set the minimum to zero to allow an explicit empty list; the response
    field remains required. Validation applies when constructing or loading
    answers, not to later in-place mutations of their lists.
    """
    choice_enum = _create_choice_enum(choices)
    if type(min_selections) is not int or min_selections < 0:
        raise ValueError("min_selections must be a non-negative integer.")
    if max_selections is None:
        max_selections = len(choices)
    if type(max_selections) is not int or max_selections < 0:
        raise ValueError("max_selections must be a non-negative integer or None.")
    if not min_selections <= max_selections <= len(choices):
        raise ValueError("Selection limits must satisfy 0 <= min <= max <= choices.")

    return create_model(
        "ConfiguredMultiCategoricalResponse",
        __base__=MultiCategoricalResponse[enum.StrEnum],
        response=(
            list[choice_enum],  # type: ignore[valid-type]  # Runtime-generated enum.
            Field(
                ...,
                strict=True,
                min_length=min_selections,
                max_length=max_selections,
                json_schema_extra={"uniqueItems": True},
                description=(
                    f"Select {min_selections} to {max_selections} distinct choices. "
                    "Use the exact choice text and return a list."
                ),
            ),
        ),
    )


class _ResponseSettings(BaseModel):
    """Reject unknown settings and avoid silently coercing configuration types."""

    model_config = ConfigDict(extra="forbid", strict=True)


class _RatingSettings(_ResponseSettings):
    minimum: int
    maximum: int
    labels: dict[int, str] | None = None


class _ChoiceSettings(_ResponseSettings):
    choices: list[str]


class _MultiChoiceSettings(_ChoiceSettings):
    min_selections: int = 1
    max_selections: int | None = None


class BuiltInResponseType(enum.StrEnum):
    """Select an existing answer schema using validated, type-specific settings."""

    FREE_FORM = "free_form"
    BINARY = "binary"
    LIKERT = "likert"
    RATING = "rating"
    CATEGORICAL = "categorical"
    MULTI_CATEGORICAL = "multi_categorical"

    @classmethod
    def _missing_(cls, value: object) -> None:
        """Report supported identifiers when a caller supplies an unknown type."""
        supported = ", ".join(member.value for member in cls)
        raise ValueError(
            f"Unknown response type {value!r}. Supported types: {supported}"
        )

    def get_answer_schema(self, **kwargs: object) -> type[_GenericResponseModel[Any]]:
        """Return a fixed model or construct one with the existing factory.

        Settings are Python values, validated without coercion. Missing or
        unexpected settings raise Pydantic ValidationError; invalid factory
        configurations retain their existing ValueError behaviour. This method
        does not load survey JSON, cache models, or create respondent state.
        """
        fixed: dict[BuiltInResponseType, type[_GenericResponseModel[Any]]] = {
            BuiltInResponseType.FREE_FORM: FreeFormTextResponse,
            BuiltInResponseType.BINARY: BinaryResponse,
            BuiltInResponseType.LIKERT: LikertScaleResponse,
        }
        if self in fixed:
            _ResponseSettings.model_validate(kwargs)
            return fixed[self]
        if self is BuiltInResponseType.RATING:
            rating = _RatingSettings.model_validate(kwargs)
            return create_rating_response(
                minimum=rating.minimum, maximum=rating.maximum, labels=rating.labels
            )
        if self is BuiltInResponseType.CATEGORICAL:
            single = _ChoiceSettings.model_validate(kwargs)
            return create_categorical_response(choices=single.choices)

        multiple = _MultiChoiceSettings.model_validate(kwargs)
        return create_multi_categorical_response(
            choices=multiple.choices,
            min_selections=multiple.min_selections,
            max_selections=multiple.max_selections,
        )
