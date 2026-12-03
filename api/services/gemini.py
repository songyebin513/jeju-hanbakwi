"""Gemini 에 묻고 JSON 답을 받아 오는 곳. (바깥 AI 로 나가는 유일한 문)

새 라이브러리를 들이지 않으려고, 이미 쓰는 httpx 로 Gemini REST 주소를 직접 부릅니다.
챗봇(services/chat.py)은 이 파일의 ask_json 만 부르고, 테스트에서는 가짜 함수로 바꿔 끼웁니다(deps.get_chat_ai).
"""

import json

import httpx

from config import settings

GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
TIMEOUT_SECONDS = 40


class GeminiError(Exception):
    """Gemini 가 답하지 않았거나 답을 읽을 수 없을 때. 챗봇은 이때 규칙 방식으로 넘어갑니다."""


def ask_json(system: str, messages: list[dict], schema: dict) -> dict:
    """system: 지시문, messages: [{"role": "user"|"model", "text"}], schema: 받고 싶은 JSON 모양 → 받은 JSON(dict)"""
    body = {
        "systemInstruction": {"parts": [{"text": system}]},
        "contents": [{"role": m["role"], "parts": [{"text": m["text"]}]} for m in messages],
        # 답을 정해진 JSON 모양으로만 받습니다. 그래야 추천한 가게 번호를 코드가 확인할 수 있습니다.
        "generationConfig": {"responseMimeType": "application/json", "responseSchema": schema, "temperature": 0.6},
    }
    try:
        response = httpx.post(
            GEMINI_URL.format(model=settings.gemini_model),
            # 키는 주소(쿼리)가 아니라 헤더로 보냅니다. 주소는 로그에 남기 쉽습니다.
            headers={"x-goog-api-key": settings.gemini_api_key},
            json=body,
            timeout=TIMEOUT_SECONDS,
        )
        response.raise_for_status()
        text = response.json()["candidates"][0]["content"]["parts"][0]["text"]
        return json.loads(text)
    except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as error:
        # 오류 문구에 키가 섞이지 않도록 종류만 남깁니다.
        raise GeminiError(type(error).__name__) from error
