import pytest
from pydantic import ValidationError

from synthetic_audiences.survey_agent.response_schema import (
    BinaryResponse,
    FreeFormTextResponse,
    LikertScaleResponse,
    LikertScaleResponseType,
    create_categorical_response,
    create_rating_response,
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


"""
My current changes are below this comment.
"""


# Seven-scale Likert Scale Test Cases
@pytest.mark.parametrize(
    ("value", "expected"),
    [
        (1, "STRONGLY_DISAGREE"),
        (2, "DISAGREE"),
        (3, "SOMEWHAT_DISAGREE"),
        (4, "NEITHER_AGREE_NOR_DISAGREE"),
        (5, "SOMEWHAT_AGREE"),
        (6, "AGREE"),
        (7, "STRONGLY_AGREE"),
    ],
)
def test_likert_response(value: int, expected: str) -> None:
    answer = LikertScaleResponse.model_validate({"response": value})

    assert type(answer.response) is int
    assert answer.response == value
    assert answer.answer_as_str() == expected
    assert answer.model_dump(mode="json") == {"response": value}


def test_likert_response_accepts_enum_and_roundtrips_json() -> None:
    answer = LikertScaleResponse(response=LikertScaleResponseType.AGREE)

    assert answer.model_dump(mode="json") == {"response": 6}

    restored = LikertScaleResponse.model_validate_json(answer.model_dump_json())

    assert restored == answer
    assert restored.answer_as_str() == "AGREE"


@pytest.mark.parametrize(
    "payload",
    [
        {},
        {"response": 0},
        {"response": 8},
        {"response": -1},
        {"response": 2.5},
        {"response": "Agree"},
        {"response": None},
    ],
)
def test_invalid_likert_response(payload: dict[str, object]) -> None:
    with pytest.raises(ValidationError):
        LikertScaleResponse.model_validate(payload)


# Checks Response Objects and Scale Rules Test Cases
@pytest.mark.parametrize("value", [0, 5, 10])
def test_configured_rating_accepts_valid_values(value: int) -> None:
    response_model = create_rating_response(minimum=0, maximum=10)

    answer = response_model(response=value)

    assert answer.response == value
    assert answer.answer_as_str() == str(value)


@pytest.mark.parametrize("value", [-1, 11, 4.5, "4", 4.0, True, None])
def test_configured_rating_rejects_invalid_values(value: object) -> None:
    response_model = create_rating_response(minimum=0, maximum=10)

    with pytest.raises(ValidationError):
        response_model.model_validate({"response": value})


def test_configured_rating_requires_an_answer() -> None:
    response_model = create_rating_response(minimum=0, maximum=10)

    with pytest.raises(ValidationError):
        response_model.model_validate({})


def test_configured_rating_uses_labels() -> None:
    response_model = create_rating_response(
        minimum=1,
        maximum=3,
        labels={1: "Disagree", 2: "Neutral", 3: "Agree"},
    )

    answer = response_model(response=3)

    assert answer.response == 3
    assert answer.answer_as_str() == "Agree"


def test_configured_rating_copies_labels() -> None:
    labels = {1: "Low", 2: "High"}
    response_model = create_rating_response(
        minimum=1,
        maximum=2,
        labels=labels,
    )

    labels[2] = "Changed afterward"

    assert response_model(response=2).answer_as_str() == "High"


def test_configured_rating_models_have_independent_rules() -> None:
    small_scale = create_rating_response(minimum=1, maximum=3)
    large_scale = create_rating_response(minimum=0, maximum=10)

    assert large_scale(response=8).response == 8

    with pytest.raises(ValidationError):
        small_scale(response=8)


def test_configured_rating_answers_are_separate() -> None:
    response_model = create_rating_response(minimum=0, maximum=10)

    first_answer = response_model(response=2)
    second_answer = response_model(response=8)

    assert first_answer is not second_answer
    assert first_answer.response == 2
    assert second_answer.response == 8


def test_configured_rating_roundtrips_json() -> None:
    response_model = create_rating_response(minimum=0, maximum=10)
    answer = response_model(response=8)

    restored = response_model.model_validate_json(answer.model_dump_json())

    assert restored == answer
    assert restored.model_dump(mode="json") == {"response": 8}


@pytest.mark.parametrize(
    ("minimum", "maximum"),
    [(3, 3), (7, 1), (True, 7)],
)
def test_configured_rating_rejects_invalid_bounds(
    minimum: int,
    maximum: int,
) -> None:
    with pytest.raises(ValueError):
        create_rating_response(minimum=minimum, maximum=maximum)


@pytest.mark.parametrize(
    "labels",
    [
        {},
        {1: "Low"},
        {1: "Low", 3: "High"},
        {1: "Low", 2: "   "},
    ],
)
def test_configured_rating_rejects_invalid_labels(
    labels: dict[int, str],
) -> None:
    with pytest.raises(ValueError):
        create_rating_response(minimum=1, maximum=2, labels=labels)


def test_configured_rating_schema_describes_rules() -> None:
    response_model = create_rating_response(
        minimum=1,
        maximum=2,
        labels={1: "Low", 2: "High"},
    )

    schema = response_model.model_json_schema()
    response_schema = schema["properties"]["response"]

    assert response_schema["type"] == "integer"
    assert response_schema["minimum"] == 1
    assert response_schema["maximum"] == 2
    assert "1: Low" in response_schema["description"]
    assert "2: High" in response_schema["description"]
    assert "response" in schema["required"]


# Single Question - fix this
@pytest.mark.parametrize(
    "choice",
    ["Smart TV", "Smart Speaker", "Smart Camera"],
)
def test_categorical_response_accepts_allowed_choices(choice: str) -> None:
    response_model = create_categorical_response(
        choices=["Smart TV", "Smart Speaker", "Smart Camera"],
    )

    answer = response_model.model_validate({"response": choice})

    assert type(answer.response) is str
    assert answer.response == choice
    assert answer.answer_as_str() == choice


@pytest.mark.parametrize(
    "value",
    [
        "Smart Fridge",
        "smart tv",
        "SMART TV",
        " Smart TV ",
        "",
        None,
        1,
        ["Smart TV", "Smart Speaker"],
    ],
)
def test_categorical_response_rejects_invalid_answers(value: object) -> None:
    response_model = create_categorical_response(
        choices=["Smart TV", "Smart Speaker"],
    )

    with pytest.raises(ValidationError):
        response_model.model_validate({"response": value})


def test_categorical_response_requires_an_answer() -> None:
    response_model = create_categorical_response(
        choices=["Smart TV", "Smart Speaker"],
    )

    with pytest.raises(ValidationError):
        response_model.model_validate({})


@pytest.mark.parametrize(
    "choices",
    [
        [],
        [""],
        ["   "],
        ["Smart TV", "Smart TV"],
    ],
)
def test_categorical_response_rejects_invalid_choices(
    choices: list[str],
) -> None:
    with pytest.raises(ValueError):
        create_categorical_response(choices=choices)


def test_categorical_response_preserves_case_distinct_choices() -> None:
    response_model = create_categorical_response(
        choices=["Yes", "YES"],
    )

    assert response_model(response="Yes").response == "Yes"
    assert response_model(response="YES").response == "YES"

    with pytest.raises(ValidationError):
        response_model(response="yes")


def test_categorical_response_choices_are_independent_of_input_list() -> None:
    choices = ["Smart TV", "Smart Speaker"]
    response_model = create_categorical_response(choices=choices)

    choices.append("Smart Camera")

    with pytest.raises(ValidationError):
        response_model(response="Smart Camera")


def test_categorical_response_models_have_independent_choices() -> None:
    device_model = create_categorical_response(
        choices=["Smart TV", "Smart Speaker"],
    )
    colour_model = create_categorical_response(
        choices=["Red", "Blue"],
    )

    assert device_model(response="Smart TV").response == "Smart TV"
    assert colour_model(response="Red").response == "Red"

    with pytest.raises(ValidationError):
        device_model(response="Red")

    with pytest.raises(ValidationError):
        colour_model(response="Smart TV")


def test_categorical_response_roundtrips_json() -> None:
    response_model = create_categorical_response(
        choices=["Smart TV", "Smart Speaker"],
    )
    answer = response_model(response="Smart TV")

    restored = response_model.model_validate_json(answer.model_dump_json())

    assert restored == answer
    assert restored.model_dump(mode="json") == {"response": "Smart TV"}


def test_categorical_response_schema_lists_allowed_choices() -> None:
    response_model = create_categorical_response(
        choices=["Smart TV", "Smart Speaker"],
    )

    schema = response_model.model_json_schema()
    response_schema = schema["properties"]["response"]
    reference = response_schema["$ref"]

    assert reference.startswith("#/$defs/")
    enum_name = reference.rsplit("/", 1)[-1]
    choice_schema = schema["$defs"][enum_name]

    assert choice_schema["type"] == "string"
    assert choice_schema["enum"] == ["Smart TV", "Smart Speaker"]
    assert "response" in schema["required"]
