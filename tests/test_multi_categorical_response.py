"""Offline checks for configurable multiple-choice answers."""

import pytest
from pydantic import ValidationError

from synthetic_audiences.survey_agent.response_schema import (
    create_multi_categorical_response,
)


@pytest.mark.parametrize("values", [["Smart TV"], ["Smart Speaker", "Smart TV"]])
def test_multi_categorical_preserves_values_and_order(values: list[str]) -> None:
    model = create_multi_categorical_response(choices=["Smart TV", "Smart Speaker"])
    answer = model.model_validate({"response": values})
    assert answer.response == values
    assert all(type(value) is str for value in answer.response)
    assert answer.answer_as_str() == "; ".join(values)
    assert answer.model_dump(mode="json") == {"response": values}
    assert model.model_validate_json(answer.model_dump_json()) == answer


@pytest.mark.parametrize(
    "value",
    [
        [],
        ["Unknown"],
        ["smart tv"],
        [" Smart TV "],
        [""],
        [None],
        [1],
        ["Smart TV", "Smart TV"],
        "Smart TV",
        None,
        ("Smart TV",),
        {"Smart TV"},
    ],
)
def test_multi_categorical_rejects_invalid_answers(value: object) -> None:
    model = create_multi_categorical_response(choices=["Smart TV", "Smart Speaker"])
    with pytest.raises(ValidationError):
        model.model_validate({"response": value})


def test_multi_categorical_empty_is_explicitly_allowed() -> None:
    model = create_multi_categorical_response(choices=["A", "B"], min_selections=0)
    answer = model(response=[])
    assert answer.response == []
    assert answer.answer_as_str() == ""
    assert model.model_validate_json(answer.model_dump_json()) == answer
    with pytest.raises(ValidationError):
        model.model_validate({})


def test_multi_categorical_enforces_custom_limits() -> None:
    model = create_multi_categorical_response(
        choices=["A", "B", "C", "D"], min_selections=2, max_selections=3
    )
    assert model(response=["B", "A"]).response == ["B", "A"]
    assert model(response=["C", "B", "A"]).response == ["C", "B", "A"]
    for values in [["A"], ["A", "B", "C", "D"]]:
        with pytest.raises(ValidationError):
            model(response=values)


@pytest.mark.parametrize("count", [0, 1, 2])
def test_multi_categorical_equal_limits(count: int) -> None:
    model = create_multi_categorical_response(
        choices=["A", "B"], min_selections=count, max_selections=count
    )
    values = ["A", "B"][:count]
    assert model(response=values).response == values
    with pytest.raises(ValidationError):
        model(response=["A"] if count != 1 else [])


@pytest.mark.parametrize(
    "limits",
    [
        {"min_selections": -1},
        {"min_selections": True},
        {"min_selections": 1.5},
        {"min_selections": "1"},
        {"min_selections": None},
        {"max_selections": -1},
        {"max_selections": False},
        {"max_selections": 1.5},
        {"max_selections": "2"},
        {"min_selections": 3},
        {"max_selections": 3},
        {"min_selections": 2, "max_selections": 1},
    ],
)
def test_multi_categorical_rejects_invalid_limits(limits: dict[str, object]) -> None:
    with pytest.raises(ValueError):
        create_multi_categorical_response(choices=["A", "B"], **limits)  # type: ignore[arg-type]


@pytest.mark.parametrize("choices", [[], [""], [" "], ["A", "A"], [1], "AB", None])
def test_multi_categorical_rejects_invalid_choices(choices: object) -> None:
    with pytest.raises(ValueError):
        create_multi_categorical_response(choices=choices)  # type: ignore[arg-type]


def test_multi_categorical_case_distinct_values_are_not_duplicates() -> None:
    model = create_multi_categorical_response(choices=["Yes", "YES"])
    assert model(response=["YES", "Yes"]).response == ["YES", "Yes"]
    with pytest.raises(ValidationError, match="duplicates"):
        model(response=["Yes", "Yes"])


def test_multi_categorical_configurations_and_answers_are_independent() -> None:
    choices = ["A", "B"]
    model = create_multi_categorical_response(choices=choices)
    other_model = create_multi_categorical_response(choices=["X", "Y"])
    choices.append("C")
    for value in ["C", "X"]:
        with pytest.raises(ValidationError):
            model(response=[value])
    with pytest.raises(ValidationError):
        other_model(response=["A"])
    assert other_model(response=["Y"]).response == ["Y"]
    submitted = ["A"]
    first = model(response=submitted)
    second = model(response=submitted)
    submitted.append("B")
    first.response.append("B")
    assert second.response == ["A"]


@pytest.mark.parametrize("minimum", [0, 1])
def test_multi_categorical_schema_exposes_rules(minimum: int) -> None:
    model = create_multi_categorical_response(
        choices=["Smart TV", "Smart Speaker", "Smart Camera"],
        min_selections=minimum,
        max_selections=2,
    )
    schema = model.model_json_schema()
    response = schema["properties"]["response"]
    assert response["type"] == "array"
    assert response["minItems"] == minimum
    assert response["maxItems"] == 2
    assert response["uniqueItems"] is True
    assert "response" in schema["required"]
    enum_name = response["items"]["$ref"].rsplit("/", 1)[-1]
    assert schema["$defs"][enum_name]["enum"] == [
        "Smart TV",
        "Smart Speaker",
        "Smart Camera",
    ]


def test_multi_categorical_single_available_choice() -> None:
    model = create_multi_categorical_response(choices=["Only"])
    assert model(response=["Only"]).response == ["Only"]
    assert model.model_json_schema()["properties"]["response"]["maxItems"] == 1
