// 19.0 세로 광고 컷 목록. 시각은 초. 녹화 = public/v19/*.mp4 (시험판 19.0 82ceee2a, promo/ad-19 촬영).
import { Plan19 } from "./v19";

const YI = "#9fd2ff", GW = "#ffd34a";
const v = (n: string) => `v19/${n}.mp4`;

export const plan19: Plan19 = {
  shots: [
    // 0: 첫 2초 — 왜군 떼 한가운데 베기, 순신 대사 컷인, 하얀 터짐
    { src: v("yi_waves"), from: 3.0, len: 2.0, bottom: "한 손으로 떼를 쓸어 낸다", color: YI, punch: 1.25, flash: false, thumb: [{ kind: "flick", at: 0.0 }, { kind: "flick", at: 0.9 }],
      fx: [["w_sword_1", 0.05, 0.85], ["hit_1", 0.05, 0.85], ["slash_1", 0.45, 0.85], ["hit_3", 0.45, 0.8], ["w_heavy_1", 1.25, 0.6], ["hit_4", 1.25, 0.85], ["mat_water_1", 1.3, 0.8]] },
    // 1: 광개토 3번 — 王 도장 반격
    { src: v("gw_waves"), from: 29.6, len: 1.5, top: "광개토", bottom: "王 도장으로 되받고", color: GW, punch: 0.45,
      fx: [["counter_1", 0.4, 0.9], ["e_heavy_1", 0.45, 0.85], ["mat_lightning_1", 0.95, 0.8], ["counter_1", 1.4, 0.8]] },
    // 2: 광개토 1번 — 앞으로 갈라지는 번개 금
    { src: v("gw_waves"), from: 31.6, len: 1.3, bottom: "앞으로 번개를 가르고", color: GW, punch: 0.4,
      fx: [["w_spear_2", 0.05, 0.85], ["mat_blunt_2", 0.1, 0.85], ["mat_lightning_2", 0.4, 0.9], ["hit_4", 0.4, 0.85]] },
    // 3: 광개토 — 벼락 줄
    { src: v("gw_waves"), from: 13.1, len: 1.2, bottom: "벼락 길로 내닫는다", color: GW, thumb: [{ kind: "flick", at: 0.0 }],
      fx: [["dash_1", 0.0, 0.9], ["mat_lightning_1", 0.15, 0.9], ["mat_lightning_2", 0.55, 0.85]] },
    // 4: 우두머리 등장 — 화면 가득 누끼 + 칭호·이름 (음악이 우두머리 곡으로)
    { src: v("yi_boss2"), from: 2.4, len: 2.9, flash: false, fx: [["e_heavy_2", 0.15, 0.9]] },
    // 5: 순신 대사 컷인
    { src: v("yi_boss2"), from: 6.4, len: 1.5, fx: [["dash_1", 0.05, 0.6]] },
    // 6: 칼바람 — 제자리에서 몰아치는 베기
    { src: v("yi_boss2"), from: 13.0, len: 2.0, top: "순신", bottom: "제자리에서 몰아치는 칼바람", color: YI, punch: 1.2,
      fx: [["slash_1", 0.1, 0.85], ["hit_1", 0.1, 0.8], ["slash_2", 0.4, 0.85], ["hit_2", 0.4, 0.8], ["slash_3", 0.7, 0.85], ["hit_3", 0.7, 0.8], ["w_sword_2", 1.2, 0.85], ["hit_4", 1.2, 0.85], ["mat_blade_1", 1.6, 0.85]] },
    // 7: 두 번째 적장 등장 — 갈로한
    { src: v("gw_boss2"), from: 3.0, len: 2.3, flash: false, fx: [["e_heavy_1", 0.1, 0.9], ["mat_lightning_1", 1.4, 0.6]] },
    // 8: 광개토 대사 컷인
    { src: v("gw_boss2"), from: 6.9, len: 1.3, fx: [["dash_2", 0.05, 0.6]] },
    // 9: 적장에게 王 도장
    { src: v("gw_boss"), from: 0.4, len: 1.2, bottom: "적장도 꺾는다", color: GW, punch: 0.5,
      fx: [["counter_1", 0.45, 0.9], ["e_heavy_2", 0.5, 0.85]] },
    // 10: 광폭한 적장과 떼 속 난전
    { src: v("yi_boss2"), from: 61.0, len: 2.4, bottom: "붉은 예고를 읽고 받아친다", color: YI, punch: 1.6,
      fx: [["slash_1", 0.2, 0.85], ["hit_2", 0.2, 0.8], ["w_sword_1", 0.8, 0.85], ["hit_3", 0.8, 0.8], ["slash_2", 1.6, 0.85], ["hit_4", 1.6, 0.85], ["w_heavy_1", 2.0, 0.6]] },
    // 11: 적장 퇴각 · 승리
    { src: v("yi_boss2"), from: 64.8, len: 2.3, flash: false, fx: [["e_heavy_1", 0.4, 0.9], ["confirm_kill_2", 1.2, 0.6]] },
  ],
  bossShot: 4,
  title: 3.4,
  recruit: 0.7,
};

// v2 (12-09 사용자 "광고에 제미나이 영상 넣어 줘야지"): 제미나이 장면 → 게임 장면 박자로 엮은 30초. 게임 장면 20초 (67%).
// 제미나이는 표시(오른쪽 아래)를 남긴다: 세로는 통째로, 가로는 오른쪽 끝에 붙여 자르거나(right) 흐린 바탕 위 통째로(letterbox).
const g = (n: string) => `gem/${n}.mp4`;
const p1 = plan19.shots;
export const plan19v2: Plan19 = {
  // v1 순서·박자 그대로 + 세로 제미나이 장면만 사이사이 (자르기·확대 없음, 워터마크 그대로)
  shots: [
    // 0: 제미나이 — 순신이 물소용돌이로 망령을 벤다, 0.9초 뒤 게임으로
    { src: g("yi_vs"), from: 4.1, len: 0.9, flash: false, fx: [["mat_water_1", 0.05, 0.8]] },
    // 1: 게임 — 떼 한가운데 베기 + 엄지 튕김
    { ...p1[0], thumb: [{ kind: "flick", at: 0.0 }, { kind: "flick", at: 0.9 }] },
    // 2: 제미나이 — 만주 벌판으로 몰려오는 망령 기병
    { src: g("manchuria"), from: 6.2, len: 1.3, bottom: "만주 벌판에 망령이 몰려온다", color: GW },
    // 3: 제미나이 — 광개토가 벼락을 내린다
    { src: g("gw_vs"), from: 1.1, len: 1.2, flash: false, fx: [["mat_lightning_1", 0.2, 0.8]] },
    // 4–6: 게임 — 앞으로 번개 금(영상 벼락을 바로 게임 기술로 받음), 王 도장 반격, 벼락 길 (엄지 튕김)
    { ...p1[2], top: "광개토" }, { ...p1[1], top: undefined }, p1[3],
    // 7: 제미나이 — 노량 밤바다, 불화살
    { src: g("noryang"), from: 5.5, len: 1.5, bottom: "망령의 함대가 깨어났다", color: "#bfe9e0", fx: [["mat_fire_1", 0.1, 0.6]] },
    // 8–10: 게임 — 적장 등장 카드, 순신 대사, 칼바람
    p1[4], p1[5], p1[6],
    // 11–13: 게임 — 갈로한 등장 카드, 광개토 대사, 적장 곁 王 도장
    p1[7], p1[8], p1[9],
    // 14–15: 제미나이 — 경복궁 별자리, 초충도 (다음 전장)
    { src: g("gyeongbok"), from: 7.0, len: 1.2, bottom: "네 영웅, 네 전장", color: "#ffe9a8", fx: [["mat_glyph_1", 0.05, 0.6]] },
    { src: g("chochung"), from: 7.4, len: 1.2, flash: false, fx: [["mat_ink_1", 0.1, 0.6]] },
    // 16–17: 게임 — 광폭한 적장과 떼 속 난전, 적장 퇴각 · 승리
    p1[10], p1[11],
  ],
  bossShot: 8,
  title: 3.4,
  recruit: 0.7,
  mid: "안드로이드 · 무료로 시작 · 광고 없음",
};

// v3: 네 영웅 모두 — v2에서 '네 영웅, 네 전장' 분위기 컷을 빼고, 세종·사임당 (제미나이 세로 1.3초 → 게임 3.5초)을 결승 앞에
const SJ = "#ffd98a", SD = "#dcb8ff";
const p2 = plan19v2.shots;
export const plan19v3: Plan19 = {
  shots: [
    // 0: 첫 제미나이 컷은 0.5초로 (Codex: 게임을 더 빨리)
    { ...p2[0], len: 0.5 },
    ...p2.slice(1, 14),
    // 14: 제미나이 — 세종이 별자리를 불러낸다
    { src: g("sj_vs"), from: 2.6, len: 1.3, flash: false, fx: [["mat_glyph_1", 0.1, 0.7]] },
    // 15: 게임 — 세종 대사 컷인, 정음진 고리, 별비
    { src: v("sj_cut"), from: 1.5, len: 3.5, top: "세종", bottom: "정음진에 묶고 별을 내린다", color: SJ, textAt: 1.4,
      fx: [["mat_glyph_1", 1.5, 0.85], ["hit_3", 1.6, 0.8], ["mat_lightning_2", 2.6, 0.6], ["hit_4", 2.9, 0.8]] },
    // 16: 제미나이 — 사임당 먹 붓질
    { src: g("sd_vs"), from: 2.2, len: 1.3, flash: false, fx: [["mat_ink_1", 0.1, 0.8]] },
    // 17: 게임 — 사임당 대사 컷인, 먹 고리, 붓 베기
    { src: v("sd_cut"), from: 1.2, len: 3.4, top: "사임당", bottom: "붓 한 획에 떼가 쓸린다", color: SD, textAt: 1.0,
      fx: [["mat_ink_1", 1.2, 0.85], ["slash_1", 2.0, 0.8], ["hit_3", 2.1, 0.8], ["mat_ink_1", 2.6, 0.7]] },
    // 18–19: 게임 — 광폭한 적장과 떼 속 난전, 적장 퇴각 · 승리
    ...p2.slice(16),
  ],
  bossShot: 8,
  title: 3.4,
  recruit: 0.7,
  mid: "안드로이드 · 무료로 시작 · 광고 없음",
};

// v4: 원정 함께 싸우기 — 주인 영웅을 불러 둘이 한 화면에서 같이 친다 (19.2c 촬영, 클라우드).
// v3에서 갈로한 소개 카드·광개토 대사·19.0 광개토 적장 컷을 빼고, 사임당 뒤·결승 앞에 둘이 싸우는 컷.
const p3 = plan19v3.shots;
export const plan19v4: Plan19 = {
  shots: [
    ...p3.slice(0, 11),
    ...p3.slice(14, 18),
    // 원정: 경복궁에서 순신이 세종을 부른다 — 별비 + 순신 컷인, 둘이 나란히
    { src: v("duo_yi_sj"), from: 2.5, len: 1.9, bottom: "전장의 주인을 불러 함께 싸운다", color: "#ffe9a8", textAt: 0.2,
      fx: [["mat_glyph_1", 0.1, 0.8], ["hit_3", 0.4, 0.8], ["w_sword_1", 2.0, 0.8]] },
    // 원정 (20.0 촬영): 한산에서 광개토가 순신을 부른다 — 순신 칼바람 + 광개토 창, 둘이 와키자카를 함께 친다
    { src: v("duo_gw_yi"), from: 0.5, len: 1.9, bottom: "둘이 한 적장을 친다", color: "#ffe9a8", textAt: 0.2,
      fx: [["w_sword_1", 0.3, 0.8], ["mat_lightning_1", 1.1, 0.7], ["hit_4", 1.3, 0.8]] },
    // 원정: 초충도에서 세종이 사임당을 부른다 — 붓 휘두름, 먹 고리, 정음진 고리 안에 둘이
    { src: v("duo_sj_sd"), from: 3.0, len: 2.6, bottom: "영웅들이 함께 친다", color: "#ffe9a8", textAt: 0.2,
      fx: [["mat_ink_1", 0.1, 0.8], ["slash_1", 0.3, 0.8], ["mat_glyph_1", 1.6, 0.8], ["hit_4", 1.8, 0.8]] },
    ...p3.slice(18),
  ],
  bossShot: 8,
  title: 3.4,
  recruit: 0.7,
  mid: "안드로이드 · 무료로 시작 · 광고 없음",
};
