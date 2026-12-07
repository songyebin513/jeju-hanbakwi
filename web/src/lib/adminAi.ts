// 관리자 AI 도우미(/admin 의 "AI 에게 시키기")의 순수 함수: 변경안 → 적용할 수 있는지 · 서버로 보낼 몸 · 결과 요약.
// 서버(docs/api.md 의 /admin/ai/*)가 안을 만들고 확인합니다. 화면은 보여 주고, 관리자가 고른 안만 보냅니다.

export type AiOp = "create" | "update" | "hide" | "show" | "add_item" | "edit_item";

/** AI 가 채우거나 바꾸는 칸. update 는 바꿀 칸만 있습니다. */
export type AiFields = {
  name?: string | null;
  category?: string | null;
  area?: string | null;
  address?: string | null;
  kakao_category?: string | null;
  one_liner?: string | null;
  // 물품(파는 것 · 체험 · 입장권) 추가 · 고치기 (add_item · edit_item)
  item_name?: string | null;
  item_price?: string | null;
  item_new_name?: string | null;
};

export type AiAction = {
  op: AiOp;
  place_id: string | null;
  place_name: string | null;
  summary: string;
  fields: AiFields | null;
  problem: string | null; // 있으면 적용할 수 없음
  warning: string | null; // 적용은 되지만 확인이 필요함
};

export type AiProposal = { reply: string; actions: AiAction[] };

export type AiApplyBody = { actions: { op: AiOp; place_id: string | null; fields: AiFields | null }[] };

export type AiApplyResult = { op: AiOp; place_id: string | null; ok: boolean; error: string | null };

/** 한 번에 보낼 수 있는 안의 수 (서버와 같은 값) */
export const AI_MAX_ACTIONS = 10;
/** 관리자가 입력창에 쓸 수 있는 글자 수 (서버와 같은 값) */
export const AI_MESSAGE_MAX = 500;

/** 문제(problem)가 없는 안만 적용할 수 있습니다. */
export function canApply(action: AiAction): boolean {
  return !action.problem;
}

/** 처음에 체크해 두는 안: 문제 없고 경고도 없는 것. (경고가 있는 안은 관리자가 직접 체크해야 함) */
export function defaultSelected(actions: AiAction[]): number[] {
  return actions.flatMap((a, i) => (canApply(a) && !a.warning ? [i] : []));
}

/** 체크한 안(순서 번호)만 서버로 보낼 몸으로. 문제 있는 안은 체크돼 있어도 뺍니다. */
export function applyBody(actions: AiAction[], selected: number[]): AiApplyBody {
  const chosen = actions.filter((a, i) => selected.includes(i) && canApply(a)).slice(0, AI_MAX_ACTIONS);
  return { actions: chosen.map((a) => ({ op: a.op, place_id: a.place_id, fields: a.fields })) };
}

/** 안 한 줄에 붙이는 이름표 */
export function opLabel(op: AiOp): string {
  return { create: "추가", update: "고치기", hide: "숨기기", show: "보이기", add_item: "물품 추가", edit_item: "물품 고치기" }[op];
}

/** 적용 결과 → "3개 중 2개 적용, 1개 실패" */
export function resultSummary(results: AiApplyResult[]): string {
  const ok = results.filter((r) => r.ok).length;
  const failed = results.length - ok;
  return failed === 0 ? `${ok}개를 적용했어요.` : `${results.length}개 중 ${ok}개 적용, ${failed}개 실패했어요.`;
}
