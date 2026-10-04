import pytest
from pydantic import ValidationError

from synthetic_audiences.survey_agent.response_schema import (
    BinaryResponse,
    FreeFormTextResponse,
)


def test_text_response() -> None:
    answer = FreeFormTextResponse(response="Smart TV")

    assert answer.response == "Smart TV"
    assert answer.answer_as_str() == "Smart TV"


@pytest.mark.parametrize("payload", [{}, {"response": 123}])
def test_invalid_text_response(payload: dict[str, object]) -> None:
    with pytest.raises(ValidationError):
        FreeFormTextResponse.model_validate(payload)


@pytest.mark.parametrize(
    ("value", "expected"),
    [(0, "NO"), (1, "YES")],
)
def test_binary_response(value: int, expected: str) -> None:
    answer = BinaryResponse.model_validate({"response": value})

    assert answer.response == value
    assert answer.answer_as_str() == expected


@pytest.mark.parametrize("value", [2, "maybe"])
def test_invalid_binary_response(value: object) -> None:
    with pytest.raises(ValidationError):
        BinaryResponse.model_validate({"response": value})
