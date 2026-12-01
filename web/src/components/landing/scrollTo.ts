// 같은 화면 안의 구역(id)으로 부드럽게 이동합니다. 버튼 여러 곳에서 함께 씁니다.
// 거르기와 함께 부르면 목록 길이가 바뀌어 페이지 높이가 달라지는데, 그 전에 이동을 시작하면
// 브라우저가 이동을 멈춰 버립니다. 그래서 다음 화면 그리기(requestAnimationFrame) 뒤에 이동합니다.
export function scrollToId(id: string) {
  requestAnimationFrame(() => {
    document.getElementById(id)?.scrollIntoView({ behavior: "smooth", block: "start" });
  });
}
