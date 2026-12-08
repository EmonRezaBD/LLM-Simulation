import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from threading import Barrier

import pytest
from fakes import FakeRespondent
from pydantic import ValidationError

from synthetic_audiences.survey_agent import (
    Survey,
    SurveyQuestion,
    SurveyResult,
    SurveyRunError,
    run_survey,
)
from synthetic_audiences.survey_agent.response_schema import BinaryResponse


def make_survey(*questions):
    return Survey.model_validate(list(questions))


def question(question_id="q1", response_type="binary", **settings):
    return {
        "question_id": question_id,
        "question": f"Question {question_id}?",
        "response_type": response_type,
        "response_type_kwargs": settings,
    }


def test_example_survey_runs_in_order_and_serializes_results():
    path = Path(__file__).resolve().parents[1] / "docs/jdev_docs/example_survey.json"
    survey = Survey.from_json_path(path)
    before = survey.model_dump()
    fake = FakeRespondent(
        ['{"response": 1}', '{"response": 6}', '{"response": "Smart speaker"}']
    )

    result = run_survey(survey, fake, respondent_id="participant-a")

    assert result.respondent_id == "participant-a"
    assert result.answers == {"q1": 1, "q2": 6, "q3": "Smart speaker"}
    assert list(result.answers) == ["q1", "q2", "q3"]
    assert [q.question_id for q in fake.questions] == ["q1", "q2", "q3"]
    assert [q.question for q in fake.questions] == [q.question for q in survey.root]
    assert SurveyResult.model_validate_json(result.model_dump_json()) == result
    assert survey.model_dump() == before


def test_all_six_answer_types_keep_original_encodings():
    survey = make_survey(
        question("text", "free_form"),
        question("binary", "binary"),
        question("likert", "likert"),
        question(
            "rating", "rating", minimum=0, maximum=1, labels={0: "Low", 1: "High"}
        ),
        question("single", "categorical", choices=["TV", "Speaker"]),
        question("multi", "multi_categorical", choices=["TV", "Speaker"]),
    )
    answers = ["Personal text", 0, 7, 1, "TV", ["Speaker", "TV"]]
    fake = FakeRespondent([json.dumps({"response": value}) for value in answers])
    result = run_survey(survey, fake, respondent_id="p1")
    assert list(result.answers.values()) == answers


@pytest.mark.parametrize(
    ("definition", "invalid"),
    [
        (question(response_type="free_form"), 123),
        (question(), 2),
        (question(response_type="likert"), 9),
        (question(response_type="rating", minimum=0, maximum=10), "5"),
        (question(response_type="categorical", choices=["TV"]), "tv"),
        (question(response_type="multi_categorical", choices=["TV"]), ["TV", "TV"]),
    ],
)
def test_invalid_answers_fail_with_question_and_respondent_ids(definition, invalid):
    fake = FakeRespondent([json.dumps({"response": invalid}), '{"response": 1}'])
    survey = make_survey(definition, question("later"))
    with pytest.raises(SurveyRunError) as error:
        run_survey(survey, fake, respondent_id="p1")
    assert error.value.respondent_id == "p1"
    assert error.value.question_id == "q1"
    assert "p1" in str(error.value) and "q1" in str(error.value)
    assert isinstance(error.value.__cause__, ValidationError)
    assert len(fake.questions) == 1


@pytest.mark.parametrize("payload", ["{}", "null", "[]", '"text"'])
def test_missing_or_malformed_answer_payload_is_rejected(payload):
    with pytest.raises(SurveyRunError) as error:
        run_survey(
            make_survey(question()), FakeRespondent([payload]), respondent_id="p1"
        )
    assert isinstance(error.value.__cause__, ValidationError)


def test_run_stops_on_second_question_without_asking_third():
    survey = make_survey(question("first"), question("second"), question("third"))
    fake = FakeRespondent(['{"response": 1}', '{"response": 9}', '{"response": 0}'])
    with pytest.raises(SurveyRunError) as error:
        run_survey(survey, fake, respondent_id="p1")
    assert error.value.question_id == "second"
    assert [q.question_id for q in fake.questions] == ["first", "second"]


@pytest.mark.parametrize("responses", [[], ["invalid JSON"]])
def test_fake_exhaustion_and_decode_errors_are_not_hidden(responses):
    with pytest.raises(SurveyRunError) as error:
        run_survey(
            make_survey(question()), FakeRespondent(responses), respondent_id="p1"
        )
    assert isinstance(error.value.__cause__, ValueError)


def test_respondent_error_preserves_original_exception():
    original = RuntimeError("Respondent failed")

    def failing_respondent(item):
        raise original

    with pytest.raises(SurveyRunError) as error:
        run_survey(make_survey(question()), failing_respondent, respondent_id="p1")
    assert error.value.__cause__ is original


@pytest.mark.parametrize("identifier", ["", " \n", None, 1, True])
def test_invalid_respondent_id_fails_before_any_calls(identifier):
    fake = FakeRespondent(['{"response": 1}'])
    with pytest.raises(ValidationError):
        run_survey(make_survey(question()), fake, respondent_id=identifier)
    assert fake.questions == []


def test_mutated_survey_is_revalidated_before_any_calls():
    survey = make_survey(question(), question("q2"))
    survey.root[1].question_id = "q1"
    fake = FakeRespondent(['{"response": 1}'])
    with pytest.raises(ValidationError, match="Duplicate question_id"):
        run_survey(survey, fake, respondent_id="p1")
    assert fake.questions == []


def test_respondent_cannot_change_shared_question_or_validation_rules():
    survey = make_survey(question(response_type="categorical", choices=["TV"]))
    before = survey.model_dump()

    def changing_respondent(item):
        item.question_id = "changed"
        item.response_type_kwargs["choices"].append("Camera")
        return {"response": "Camera"}

    with pytest.raises(SurveyRunError) as error:
        run_survey(survey, changing_respondent, respondent_id="p1")
    assert error.value.question_id == "q1"
    assert survey.model_dump() == before


def test_separate_runs_have_separate_answers_and_call_records():
    survey = make_survey(
        question(response_type="multi_categorical", choices=["A", "B"])
    )
    first = FakeRespondent(['{"response": ["A"]}'])
    second = FakeRespondent(['{"response": ["B"]}'])
    result_a = run_survey(survey, first, respondent_id="a")
    result_b = run_survey(survey, second, respondent_id="b")
    assert result_a.answers == {"q1": ["A"]}
    assert result_b.answers == {"q1": ["B"]}
    result_a.answers["q1"].append("B")
    first.questions[0].response_type_kwargs["choices"].append("C")
    assert result_b.answers == {"q1": ["B"]}
    assert second.questions[0].response_type_kwargs["choices"] == ["A", "B"]
    assert survey.root[0].response_type_kwargs["choices"] == ["A", "B"]


def test_interleaved_runs_do_not_share_answers_or_fake_state():
    survey = make_survey(question("q1"), question("q2"))
    barrier = Barrier(2)
    first = FakeRespondent(['{"response": 0}', '{"response": 1}'])
    second = FakeRespondent(['{"response": 1}', '{"response": 0}'])

    def run(identifier, fake):
        def respond(item):
            barrier.wait(timeout=5)
            return fake(item)

        return run_survey(survey, respond, respondent_id=identifier)

    with ThreadPoolExecutor(max_workers=2) as pool:
        a = pool.submit(run, "a", first)
        b = pool.submit(run, "b", second)
        result_a, result_b = a.result(timeout=10), b.result(timeout=10)
    assert result_a.answers == {"q1": 0, "q2": 1}
    assert result_b.answers == {"q1": 1, "q2": 0}
    assert [q.question_id for q in first.questions] == ["q1", "q2"]
    assert [q.question_id for q in second.questions] == ["q1", "q2"]


def test_response_lists_do_not_alias_respondent_payloads():
    choices = ["A"]
    payload = {"response": choices}
    survey = make_survey(
        question(response_type="multi_categorical", choices=["A", "B"])
    )
    result = run_survey(survey, lambda item: payload, respondent_id="p1")
    choices.append("B")
    assert result.answers == {"q1": ["A"]}


def test_fake_copies_preset_list_and_does_not_cycle():
    responses = ['{"response": 1}']
    fake = FakeRespondent(responses)
    responses[0] = '{"response": 0}'
    item = SurveyQuestion.model_validate(question())
    assert fake(item) == {"response": 1}
    with pytest.raises(ValueError, match="No preset answers"):
        fake(item)


def test_failed_run_does_not_affect_new_run():
    survey = make_survey(question())
    with pytest.raises(SurveyRunError):
        run_survey(survey, FakeRespondent(['{"response": 9}']), respondent_id="failed")
    result = run_survey(
        survey, FakeRespondent(['{"response": 1}']), respondent_id="new"
    )
    assert result.answers == {"q1": 1}


@pytest.mark.parametrize("value", [1, 9])
def test_existing_answer_models_are_revalidated(value):
    answer = BinaryResponse.model_validate({"response": 1})
    answer.response = value
    survey = make_survey(question())
    if value == 1:
        assert run_survey(survey, lambda item: answer, respondent_id="p1").answers == {
            "q1": 1
        }
    else:
        with pytest.raises(SurveyRunError) as error:
            run_survey(survey, lambda item: answer, respondent_id="p1")
        assert isinstance(error.value.__cause__, ValidationError)
