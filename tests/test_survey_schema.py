import json
from pathlib import Path

import pytest
from pydantic import ValidationError

from synthetic_audiences.survey_agent import Survey, SurveyQuestion


def question(**overrides: object) -> dict[str, object]:
    return {
        "question_id": "q1",
        "question": "Do you own a smart device?",
        "response_type": "binary",
        **overrides,
    }


@pytest.mark.parametrize(
    ("response_type", "settings", "answer", "rendered"),
    [
        ("free_form", {}, "My answer", "My answer"),
        ("binary", {}, 1, "YES"),
        ("likert", {}, 7, "STRONGLY_AGREE"),
        ("rating", {"minimum": 0, "maximum": 10}, 8, "8"),
        ("categorical", {"choices": ["TV", "Speaker"]}, "TV", "TV"),
        (
            "multi_categorical",
            {"choices": ["TV", "Speaker"], "max_selections": 2},
            ["Speaker", "TV"],
            "Speaker; TV",
        ),
    ],
)
def test_survey_connects_all_response_types(response_type, settings, answer, rendered):
    survey = Survey.model_validate_json(
        json.dumps(
            [question(response_type=response_type, response_type_kwargs=settings)]
        )
    )
    schema = survey.root[0].get_response_schema()
    assert schema.model_validate({"response": answer}).answer_as_str() == rendered


@pytest.mark.parametrize("as_string", [False, True])
def test_load_survey_file_preserves_order_and_exact_text(tmp_path: Path, as_string):
    data = [
        question(question_id="second", question="  Café device?  "),
        question(
            question_id="first",
            response_type="categorical",
            response_type_kwargs={"choices": ["TV", "tv"]},
        ),
    ]
    path = tmp_path / "survey.json"
    path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    survey = Survey.from_json_path(str(path) if as_string else path)
    assert [q.question_id for q in survey.root] == ["second", "first"]
    assert survey.root[0].question == "  Café device?  "
    assert survey.root[1].response_type_kwargs["choices"] == ["TV", "tv"]
    assert Survey.model_validate_json(survey.model_dump_json()) == survey


@pytest.mark.parametrize("field", ["question_id", "question", "response_type"])
def test_question_requires_fields(field):
    data = question()
    del data[field]
    with pytest.raises(ValidationError):
        Survey.model_validate([data])


@pytest.mark.parametrize("field", ["question_id", "question"])
@pytest.mark.parametrize("value", ["", " \t\n", None, 3, True])
def test_question_rejects_blank_or_nonstring_text(field, value):
    with pytest.raises(ValidationError):
        Survey.model_validate([question(**{field: value})])


@pytest.mark.parametrize(
    "overrides",
    [
        {"response_type": "Binary"},
        {"response_type": "unknown"},
        {"response_type": 1},
        {"response_type": None},
        {"unexpected": "field"},
        {"response_type_kwargs": None},
        {"response_type_kwargs": []},
        {"response_type_kwargs": {"choices": ["Yes", "No"]}},
        {"response_type": "categorical"},
        {"response_type": "categorical", "response_type_kwargs": {"choices": []}},
        {
            "response_type": "categorical",
            "response_type_kwargs": {"choices": ["TV", "TV"]},
        },
        {
            "response_type": "rating",
            "response_type_kwargs": {"minimum": "0", "maximum": 10},
        },
        {
            "response_type": "rating",
            "response_type_kwargs": {"minimum": True, "maximum": 10},
        },
        {
            "response_type": "rating",
            "response_type_kwargs": {"minimum": 10, "maximum": 0},
        },
        {
            "response_type": "multi_categorical",
            "response_type_kwargs": {"choices": ["TV"], "max_selections": 2},
        },
    ],
)
def test_invalid_question_configuration_fails_during_loading(overrides):
    with pytest.raises(ValidationError):
        Survey.model_validate_json(json.dumps([question(**overrides)]))


@pytest.mark.parametrize("data", [[], {}, {"questions": [question()]}, None, "survey"])
def test_survey_requires_nonempty_array(data):
    with pytest.raises(ValidationError):
        Survey.model_validate_json(json.dumps(data))


def test_survey_rejects_duplicate_ids():
    with pytest.raises(ValidationError, match="Duplicate question_id"):
        Survey.model_validate([question(), question(question="Different text")])


def test_question_ids_are_case_sensitive():
    survey = Survey.model_validate([question(question_id="Q1"), question()])
    assert len(survey.root) == 2


def test_json_rating_labels_convert_and_roundtrip():
    data = question(
        response_type="rating",
        response_type_kwargs={
            "minimum": -1,
            "maximum": 1,
            "labels": {"-1": "Low", "0": "Middle", "1": "High"},
        },
    )
    survey = Survey.model_validate_json(json.dumps([data]))
    item = survey.root[0]
    assert item.response_type_kwargs["labels"] == {-1: "Low", 0: "Middle", 1: "High"}
    assert item.get_response_schema()(response=0).answer_as_str() == "Middle"
    assert Survey.model_validate_json(survey.model_dump_json()) == survey


@pytest.mark.parametrize("key", ["01", "+1", "-0", "1.0", " 1", "one", "١"])
def test_json_rejects_ambiguous_rating_label_keys(key):
    data = question(
        response_type="rating",
        response_type_kwargs={"minimum": 0, "maximum": 1, "labels": {key: "Label"}},
    )
    with pytest.raises(ValidationError, match="canonical integers"):
        Survey.model_validate_json(json.dumps([data]))


@pytest.mark.parametrize("labels", [None, {"0": "Low"}, ["Low", "High"]])
def test_json_rating_labels_keep_factory_rules(labels):
    data = question(
        response_type="rating",
        response_type_kwargs={"minimum": 0, "maximum": 1, "labels": labels},
    )
    if labels is None:
        assert Survey.model_validate_json(json.dumps([data])).root
    else:
        with pytest.raises(ValidationError):
            Survey.model_validate_json(json.dumps([data]))


def test_python_rating_labels_still_require_integer_keys():
    data = question(
        response_type="rating",
        response_type_kwargs={
            "minimum": 0,
            "maximum": 1,
            "labels": {"0": "Low", "1": "High"},
        },
    )
    with pytest.raises(ValidationError):
        SurveyQuestion.model_validate(data)
    data["response_type_kwargs"]["labels"] = {0: "Low", 1: "High"}
    assert SurveyQuestion.model_validate(data).get_response_schema()(response=1)


def test_questions_copy_nested_settings_and_keep_separate_defaults():
    choices = ["TV", "Speaker"]
    first = SurveyQuestion.model_validate(
        question(response_type="categorical", response_type_kwargs={"choices": choices})
    )
    choices.append("Camera")
    with pytest.raises(ValidationError):
        first.get_response_schema()(response="Camera")
    second = SurveyQuestion.model_validate(question())
    third = SurveyQuestion.model_validate(question())
    assert second.response_type_kwargs is not third.response_type_kwargs


def test_loaded_question_enforces_choice_case_and_selection_limits():
    survey = Survey.model_validate_json(
        json.dumps(
            [
                question(
                    response_type="multi_categorical",
                    response_type_kwargs={
                        "choices": ["TV", "Speaker"],
                        "max_selections": 1,
                    },
                )
            ]
        )
    )
    schema = survey.root[0].get_response_schema()
    for invalid in [["tv"], ["TV", "Speaker"], []]:
        with pytest.raises(ValidationError):
            schema(response=invalid)


def test_invalid_question_error_identifies_array_position():
    with pytest.raises(ValidationError) as error:
        Survey.model_validate([question(), question(question_id="q2", question="")])
    assert error.value.errors()[0]["loc"] == (1, "question")


def test_file_loader_reports_missing_file_and_invalid_json(tmp_path: Path):
    path = tmp_path / "survey.json"
    with pytest.raises(FileNotFoundError):
        Survey.from_json_path(path)
    path.write_text("[not valid json", encoding="utf-8")
    with pytest.raises(ValidationError):
        Survey.from_json_path(path)


def test_documented_example_loads():
    path = Path(__file__).resolve().parents[1] / "docs/jdev_docs/example_survey.json"
    survey = Survey.from_json_path(path)
    assert [item.question_id for item in survey.root] == ["q1", "q2", "q3"]
    assert [item.response_type.value for item in survey.root] == [
        "binary",
        "likert",
        "categorical",
    ]
