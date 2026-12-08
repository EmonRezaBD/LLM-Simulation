"""Verify selection and configuration of answer schemas without an LLM."""

import pytest
from pydantic import ValidationError

from synthetic_audiences.survey_agent.response_schema import (
    BinaryResponse,
    BuiltInResponseType,
    FreeFormTextResponse,
    LikertScaleResponse,
)


@pytest.mark.parametrize(
    ("name", "expected", "value", "rendered"),
    [
        ("free_form", FreeFormTextResponse, "Hello", "Hello"),
        ("binary", BinaryResponse, 1, "YES"),
        ("likert", LikertScaleResponse, 4, "NEITHER_AGREE_NOR_DISAGREE"),
    ],
)
def test_selector_preserves_fixed_models(name, expected, value, rendered) -> None:
    model = BuiltInResponseType(name).get_answer_schema()
    assert model is expected
    answer = model(response=value)
    assert answer.response == value
    assert answer.answer_as_str() == rendered


@pytest.mark.parametrize("name", ["multiple", "RATING", "", None, 42])
def test_selector_rejects_unknown_types(name: object) -> None:
    with pytest.raises(ValueError, match="Supported types:") as error:
        BuiltInResponseType(name)
    for member in BuiltInResponseType:
        assert member.value in str(error.value)


@pytest.mark.parametrize("member", list(BuiltInResponseType))
def test_selector_identifiers_roundtrip(member: BuiltInResponseType) -> None:
    assert BuiltInResponseType(member.value) is member
    assert str(member) == member.value


@pytest.mark.parametrize(
    "name,settings,field",
    [
        ("rating", {}, "minimum"),
        ("rating", {"minimum": 0}, "maximum"),
        ("categorical", {}, "choices"),
        ("multi_categorical", {}, "choices"),
        ("free_form", {"choices": ["A"]}, "choices"),
        ("binary", {"minimum": 0}, "minimum"),
        ("likert", {"maximum": 5}, "maximum"),
        ("rating", {"minimum": 0, "maximum": 10, "choice": "A"}, "choice"),
        ("categorical", {"choices": ["A"], "max_selections": 1}, "max_selections"),
        ("multi_categorical", {"choices": ["A"], "max_selection": 1}, "max_selection"),
    ],
)
def test_selector_reports_missing_and_unexpected_settings(
    name, settings, field
) -> None:
    with pytest.raises(ValidationError) as error:
        BuiltInResponseType(name).get_answer_schema(**settings)
    assert (field,) in [item["loc"] for item in error.value.errors()]


@pytest.mark.parametrize(
    "name,settings",
    [
        ("rating", {"minimum": "0", "maximum": 10}),
        ("rating", {"minimum": True, "maximum": 10}),
        ("rating", {"minimum": 0, "maximum": 10.0}),
        ("rating", {"minimum": 0, "maximum": 1, "labels": {"0": "Low", "1": "High"}}),
        ("categorical", {"choices": ("A", "B")}),
        ("categorical", {"choices": [1]}),
        ("multi_categorical", {"choices": ["A"], "min_selections": False}),
        ("multi_categorical", {"choices": ["A"], "max_selections": "1"}),
    ],
)
def test_selector_does_not_coerce_configuration(name, settings) -> None:
    with pytest.raises(ValidationError):
        BuiltInResponseType(name).get_answer_schema(**settings)


@pytest.mark.parametrize(
    "name,settings,message",
    [
        ("rating", {"minimum": 3, "maximum": 1}, "Minimum"),
        ("rating", {"minimum": 1, "maximum": 2, "labels": {1: "Low"}}, "Labels"),
        ("categorical", {"choices": []}, "non-empty list"),
        ("categorical", {"choices": ["A", "A"]}, "duplicates"),
        ("multi_categorical", {"choices": [" "]}, "non-empty string"),
        (
            "multi_categorical",
            {"choices": ["A"], "min_selections": 2},
            "Selection limits",
        ),
    ],
)
def test_selector_preserves_factory_validation(name, settings, message) -> None:
    with pytest.raises(ValueError, match=message):
        BuiltInResponseType(name).get_answer_schema(**settings)


def test_selector_configures_rating_bounds_labels_and_schema() -> None:
    model = BuiltInResponseType.RATING.get_answer_schema(
        minimum=1, maximum=2, labels={1: "Low", 2: "High"}
    )
    assert model(response=2).answer_as_str() == "High"
    for invalid in [0, 3, "1"]:
        with pytest.raises(ValidationError):
            model(response=invalid)
    prop = model.model_json_schema()["properties"]["response"]
    assert prop["minimum"] == 1
    assert prop["maximum"] == 2
    assert "2: High" in prop["description"]
    unlabelled = BuiltInResponseType.RATING.get_answer_schema(minimum=0, maximum=10)
    assert unlabelled(response=8).answer_as_str() == "8"


def test_selector_preserves_categorical_values_and_schema() -> None:
    model = BuiltInResponseType.CATEGORICAL.get_answer_schema(
        choices=["Smart TV", "Other"]
    )
    assert model(response="Smart TV").model_dump() == {"response": "Smart TV"}
    with pytest.raises(ValidationError):
        model(response="smart tv")
    schema = model.model_json_schema()
    enum_name = schema["properties"]["response"]["$ref"].rsplit("/", 1)[-1]
    assert schema["$defs"][enum_name]["enum"] == ["Smart TV", "Other"]


def test_selector_configures_multi_choice_limits_and_schema() -> None:
    model = BuiltInResponseType.MULTI_CATEGORICAL.get_answer_schema(
        choices=["A", "B", "C"], min_selections=0, max_selections=2
    )
    assert model(response=[]).response == []
    answer = model(response=["B", "A"])
    assert answer.answer_as_str() == "B; A"
    assert model.model_validate_json(answer.model_dump_json()) == answer
    for invalid in [["A", "B", "C"], ["A", "A"], ["a"]]:
        with pytest.raises(ValidationError):
            model(response=invalid)
    prop = model.model_json_schema()["properties"]["response"]
    assert prop["minItems"] == 0
    assert prop["maxItems"] == 2
    assert prop["uniqueItems"] is True


def test_selector_keeps_multi_choice_defaults() -> None:
    model = BuiltInResponseType.MULTI_CATEGORICAL.get_answer_schema(choices=["A", "B"])
    assert model(response=["A", "B"]).response == ["A", "B"]
    with pytest.raises(ValidationError):
        model(response=[])
    assert model.model_json_schema()["properties"]["response"]["maxItems"] == 2


def test_selector_keeps_question_configurations_separate() -> None:
    choices = ["A", "B"]
    first = BuiltInResponseType.CATEGORICAL.get_answer_schema(choices=choices)
    second = BuiltInResponseType.CATEGORICAL.get_answer_schema(choices=["X", "Y"])
    choices.append("X")
    assert first(response="A").response == "A"
    assert second(response="X").response == "X"
    with pytest.raises(ValidationError):
        first(response="X")
    with pytest.raises(ValidationError):
        second(response="A")
    narrow = BuiltInResponseType.RATING.get_answer_schema(minimum=1, maximum=3)
    wide = BuiltInResponseType.RATING.get_answer_schema(minimum=0, maximum=10)
    assert wide(response=8).response == 8
    with pytest.raises(ValidationError):
        narrow(response=8)
