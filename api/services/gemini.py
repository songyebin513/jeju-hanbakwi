"""Gemini 에 묻고 JSON 답을 받아 오는 곳. (바깥 AI 로 나가는 유일한 문)

새 라이브러리를 들이지 않으려고, 이미 쓰는 httpx 로 Gemini REST 주소를 직접 부릅니다.
챗봇(services/chat.py)은 이 파일의 ask_json 만 부르고, 테스트에서는 가짜 함수로 바꿔 끼웁니다(deps.get_chat_ai).
"""

import json

import httpx

from config import settings

GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
# 붐비면 기본 모델 → 가벼운 모델로 두 번 물으므로, 방문객이 최대 40초쯤 기다리도록 한 번에 20초.
TIMEOUT_SECONDS = 20


class GeminiError(Exception):
    """Gemini 가 답하지 않았거나 답을 읽을 수 없을 때. 챗봇은 이때 규칙 방식으로 넘어갑니다.
    status: Gemini 가 돌려준 상태 번호(없으면 None). 본인 키가 틀렸는지(400 · 401 · 403) 가리는 데 씁니다."""

    def __init__(self, message: str, status: int | None = None):
        super().__init__(message)
        self.status = status


BUSY = {429, 503}


def _post(model: str, body: dict, api_key: str) -> httpx.Response:
    return httpx.post(
        GEMINI_URL.format(model=model),
        # 키는 주소(쿼리)가 아니라 헤더로 보냅니다. 주소는 로그에 남기 쉽습니다.
        headers={"x-goog-api-key": api_key},
        json=body,
        timeout=TIMEOUT_SECONDS,
    )


def ask_json(system: str, messages: list[dict], schema: dict, api_key: str | None = None) -> dict:
    """system: 지시문, messages: [{"role": "user"|"model", "text"}], schema: 받고 싶은 JSON 모양 → 받은 JSON(dict)
    api_key: 방문객 본인 키. 없으면 서버 키(.env)를 씁니다."""
    api_key = api_key or settings.gemini_api_key
    body = {
        "systemInstruction": {"parts": [{"text": system}]},
        "contents": [{"role": m["role"], "parts": [{"text": m["text"]}]} for m in messages],
        # 답을 정해진 JSON 모양으로만 받습니다. 그래야 추천한 가게 번호를 코드가 확인할 수 있습니다.
        "generationConfig": {"responseMimeType": "application/json", "responseSchema": schema, "temperature": 0.6},
    }
    try:
        try:
            response = _post(settings.gemini_model, body, api_key)
        except httpx.TimeoutException:
            # 큰 모델이 가끔 20초 안에 답하지 않습니다(붐빔과 같이 취급). 가벼운 모델이 없으면 그대로 오류.
            if not settings.gemini_fallback_model:
                raise
            response = _post(settings.gemini_fallback_model, body, api_key)
        else:
            # 모델이 붐비면(503 · 429) 한 번만 가벼운 모델로 다시 묻습니다. 붐빔은 몇 분~몇 시간씩 이어지기도 합니다.
            if response.status_code in BUSY and settings.gemini_fallback_model:
                response = _post(settings.gemini_fallback_model, body, api_key)
        response.raise_for_status()
        text = response.json()["candidates"][0]["content"]["parts"][0]["text"]
        return json.loads(text)
    except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as error:
        # 오류 문구에 키가 섞이지 않도록 종류만 남깁니다.
        # 상태 번호(503 붐빔, 429 한도 초과 등)는 원인을 찾는 데 필요해 함께 남깁니다.
        status = getattr(getattr(error, "response", None), "status_code", None)
        raise GeminiError(f"{type(error).__name__} {status or ''}".strip(), status) from error
