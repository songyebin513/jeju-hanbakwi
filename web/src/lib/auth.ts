// 로그인 표시용 순수 함수. 화면 없이 테스트합니다.

/** 머리띠에 보여 줄 짧은 이름: 이메일의 @ 앞부분, 길면 앞 12자 + "…". 이메일이 없으면 "나". */
export function displayName(email: string | null | undefined): string {
  const id = (email ?? "").split("@")[0].trim();
  if (!id) return "나";
  return id.length > 12 ? `${id.slice(0, 12)}…` : id;
}
