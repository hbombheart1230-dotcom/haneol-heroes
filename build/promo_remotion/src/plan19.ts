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
