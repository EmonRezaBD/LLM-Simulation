import enum
from abc import ABC, abstractmethod
from typing import Generic, TypeVar

from pydantic import BaseModel, ConfigDict, Field, create_model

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


# Single
def create_categorical_response(
    *,
    choices: list[str],
) -> type[CategoricalResponse[enum.StrEnum]]:
    """Create a case-sensitive response model for one selected choice."""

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
