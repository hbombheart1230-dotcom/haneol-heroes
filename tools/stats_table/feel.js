// 손맛 칸 (메인 2026-12-07, build/plan/research_standards.md 2절): 실측(사람 봇 탐침 [feel] 줄)을 앞에, 표 [추정]을 뒤에, 순신 대비 %.
// 순신 18이 '시원함의 높이' 기준 — 같은 높이를 자기 축의 방식으로 (순신처럼 빠르게가 아님). %는 맞추는 목표가 아니라 견주기.
// FEEL_REAL: tools/stats_table/probe/skill_share_ap.gd [feel] 줄의 씨앗 평균 (판 키 → 영웅 id → 칸). 새 판을 재면 여기에 더함.
const FEEL_REAL={v18:{"gwanggaeto":{"still":31.568,"atk_speed":0.438,"free_speed":0.578,"hits_s":8.765,"stop_pct":13.663,"stops_min":88.533,"shakes_min":167.767,"dash_min":21.457,"after_dash":34.242,"kills_min":94.281,"unseen_hit":1.122,"casts_min":41.737,"n":12,"win":5},"sejong":{"still":48.499,"atk_speed":0.257,"free_speed":0.253,"hits_s":14.557,"stop_pct":19.267,"stops_min":119.545,"shakes_min":254.068,"dash_min":25.823,"after_dash":42.004,"kills_min":115.022,"unseen_hit":0.0,"casts_min":72.532,"n":12,"win":4},"shin_saimdang":{"still":43.473,"atk_speed":0.311,"free_speed":0.434,"hits_s":16.29,"stop_pct":15.112,"stops_min":95.23,"shakes_min":114.731,"dash_min":18.694,"after_dash":22.422,"kills_min":86.702,"unseen_hit":0.0,"casts_min":42.513,"n":12,"win":9},"yi_sun_sin":{"still":28.826,"atk_speed":0.42,"free_speed":0.745,"hits_s":11.21,"stop_pct":19.57,"stops_min":91.142,"shakes_min":145.662,"dash_min":22.776,"after_dash":24.997,"kills_min":93.071,"unseen_hit":0.575,"casts_min":54.666,"n":12,"win":7}}};
const FEEL_REAL_NOTE={v18:"test/18 e598161e · 자기 1장 전장 보통 · 사람 봇 miss 0.2 · 세로 · 씨앗 12 · 싸운 시간 가중 평균 · 패는 봇이 첫 장 (12-07, 합치기 전 탐침 df54d7cf~92a71e2d 줄)"};
const FEEL_COLS=[["hits_s","초당 맞힌 수","적에게 피해가 들어간 횟수/초 (여러 적 = 여러 번)"],["kills_min","분당 잡몹 처치",""],
["stop_pct","히트스톱 %","싸우는 틱 중 GameTime 멈춤"],["stops_min","분당 히트스톱",""],["shakes_min","분당 흔들림","화면 trauma가 오른 횟수"],
["still","멈춰 있음 %","내닫기 밖 15px/초 미만"],["atk_speed","공격 중 속도","÷ move_speed, 피해가 들어간 뒤 0.25초"],["free_speed","그 밖 속도","÷ move_speed"],
["dash_min","분당 내닫기",""],["after_dash","내닫기 뒤 기술 %","기술 발동 중 내닫기 중·끝난 뒤 이음 창 안"],["casts_min","분당 기술",""],["unseen_hit","못 보고 맞음 %","[추정] 가장 가까운 적이 화면 밖"],["win","이긴 판 (12판 중)","miss 0.2"]];
const BASE_HERO="yi_sun_sin";
function feelEst(r){const h=r.h,k=R(h.kit)||{},a=R(h.attack)||{},L=a.chain_len||3,mel=a.use_melee!==false;
const loop=k.tap_combo&&r.sl.tap?r.sl.tap.ev:r.b.ev,hits=L+(k.tap_combo?1:0);
const slowFrac=mel?Math.min(1,L*(a.swing_slow_time||0)/loop):((a.throw_move_mult??1)<1?1:0),slowMult=mel?a.swing_move_mult:a.throw_move_mult;
let cover=0;const parts=[];for(const [slot] of SLOTS){const x=r.sl[slot];if(!x)continue;const s=x.i.s;
const t=s._class==="CritterSkill"?(s.bites||1)*(s.hit_interval||0.5):(s._class==="HaeilSkill"?s.lifetime:(s.duration||s.field_time||s.max_hold||0.3));
const ar=x.i.N/DENS;const c=ar*t/x.ev/1e4;cover+=c;parts.push(`${nm(s)} ${n(c,1)} (${n(ar/1e4,1)}만 px² × ${n(t,2)}초 ÷ ${n(x.ev)}초)`)}
return {hits_s:[hits/loop,`${hits}타 ÷ 한 바퀴 ${n(loop)}초 (4타 포함, 맞는 적 1)`],
slow:[1-slowFrac*(1-slowMult),`평균 속도 = 1 − 느린 몫 ${n(slowFrac*100,0)}% × (1 − ${slowMult}). ${mel?`휘두름마다 ${a.swing_slow_time}초 × ${L}타 ÷ ${n(loop)}초`:"쏘는 동안 내내"}, 속도 ×${slowMult}`],
cover:[cover,`만 px²·초 / 초 = Σ 기술 (판정 넓이 × 남는 시간 ÷ 간격): ${parts.join(", ")} [추정: 넓이 = 무리 모형의 맞는 수 ÷ 밀도 (상한 350px 원), 남는 시간 = duration·field_time·max_hold, 풀벌레는 물기 수 × 간격, 해일은 날아가는 lifetime, 없으면 0.3초]`]}}
function pctOf(v,b){return b>0?` <span class="k">(순신 ${Math.round(100*v/b)}%)</span>`:""}
function feelSection(rows){const key=Object.keys(S.versions).find(k=>S.versions[k]===V),real=FEEL_REAL[key]||null;const H=rows.map(r=>r.h);
let o=`<h3>축 아래 — 손맛 칸 (실측 먼저, 표는 [추정])</h3><p class="note">판단은 영웅마다 자기 축으로 (순신 속도 · 광개토 무게 · 세종 범위 · 사임당 시간·영역, research_standards.md 2절). '순신 대비 %'는 시험판 18 순신 = 시원함의 높이를 보는 참고 칸일 뿐, 맞추는 목표가 아님.</p>`;
const head=`<div class="wrap"><table><thead><tr><th class="t"></th>${H.map(h=>`<th>${esc(h.display_name)}</th>`).join("")}</tr></thead><tbody>`;
if(real){const b=real[BASE_HERO]||{};o+=`<h4>실측 (사람 봇, 판 ${esc(key)}) <span class="k">${esc(FEEL_REAL_NOTE[key]||"")}</span></h4>`+head+
FEEL_COLS.map(([c,l,f])=>`<tr><td class="t"><b>${l}</b>${f?`<div class="f">${esc(f)}</div>`:""}</td>${H.map(h=>{const v=(real[h.id]||{})[c];return `<td>${v==null?"—":n(v,2)+(h.id===BASE_HERO?"":pctOf(v,b[c]))}</td>`}).join("")}</tr>`).join("")+"</tbody></table></div>"}
else o+=`<p class="w">이 판은 아직 실측 없음 — probe/skill_share_ap.gd로 재서 feel.js FEEL_REAL에 넣기.</p>`;
const E=rows.map(feelEst),bi=rows.findIndex(r=>r.h.id===BASE_HERO);
o+=`<h4>표 [추정] — 데이터로 계산</h4>`+head+[["hits_s","초당 타수"],["slow","공격 중 평균 속도 배율"],["cover","기술이 남는 넓이×시간"]].map(([c,l])=>
`<tr><td class="t"><b>${l}</b></td>${E.map((e,i)=>`<td class="t">${n(e[c][0],c==="cover"?1:2)}${i===bi?"":pctOf(e[c][0],E[bi]?E[bi][c][0]:0)}<div class="f">${esc(e[c][1])}</div></td>`).join("")}</tr>`).join("")+"</tbody></table></div>";
return o}
