import enum
from abc import ABC, abstractmethod
from typing import Generic, TypeVar

from pydantic import BaseModel, ConfigDict, Field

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
