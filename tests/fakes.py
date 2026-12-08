"""Offline respondent adapted from the reference tests' FakeChatModel."""

import json
from collections.abc import Sequence

from synthetic_audiences.survey_agent import SurveyQuestion


class FakeRespondent:
    """Consume preset JSON answers once, with an instance-local call record.

    As in the reference, responses are decoded in sequence. Answer validation
    now belongs to the runner rather than a mutable schema on the fake. There
    is no LangChain dependency or cycling back to the first response.
    """

    def __init__(self, responses: Sequence[str]) -> None:
        self._responses = list(responses)
        self._index = 0
        self.questions: list[SurveyQuestion] = []

    def __call__(self, question: SurveyQuestion) -> object:
        self.questions.append(question.model_copy(deep=True))
        if self._index >= len(self._responses):
            raise ValueError("No preset answers remain.")
        response = self._responses[self._index]
        self._index += 1
        return json.loads(response)
