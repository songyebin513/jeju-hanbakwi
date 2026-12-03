"""주소(라우터)들이 함께 쓰는 "주입할 것"들. (의존성 주입)

FastAPI 의 Depends(...) 에 넣는 함수입니다. 주소는 "무엇이 필요한지"만 적고,
실제로 무엇을 줄지는 여기서 정합니다. 그래서 테스트에서는 가짜로 바꿔 끼울 수 있습니다.

  DB  → repo.get_repo
  AI  → get_chat_ai (챗봇이 Gemini 에 묻는 함수)

앞으로 주소들이 함께 쓸 것이 생기면 여기에 함수를 더합니다.
"""

from services import gemini


def get_chat_ai():
    """Gemini 에 묻는 함수 ask_json(system, messages, schema, api_key=None) 를 줍니다.
    어떤 키로 물을지(서버 키 · 본인 키 · 안 물음)는 services/chat_quota 가 정합니다."""
    return gemini.ask_json
