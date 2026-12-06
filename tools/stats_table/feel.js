// 손맛 칸 (메인 2026-12-07, build/plan/research_standards.md 2절): 실측(사람 봇 탐침 [feel] 줄)을 앞에, 표 [추정]을 뒤에, 순신 대비 %.
// 순신 18이 '시원함의 높이' 기준 — 같은 높이를 자기 축의 방식으로 (순신처럼 빠르게가 아님). %는 맞추는 목표가 아니라 견주기.
// 실측은 평가 칸(evidence/*.json)의 feel 칸 — section "손맛", version = 판 키 (예: v18), feel = {영웅 id: {칸: 값}}.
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
function feelSection(rows){const key=Object.keys(S.versions).find(k=>S.versions[k]===V),ev=(typeof EV!=="undefined"?EV:[]).filter(e=>e.feel&&e.version===key).pop(),real=ev?ev.feel:null;const H=rows.map(r=>r.h);
let o=`<h3>축 아래 — 손맛 칸 (실측 먼저, 표는 [추정])</h3><p class="note">판단은 영웅마다 자기 축으로 (순신 속도 · 광개토 무게 · 세종 범위 · 사임당 시간·영역, research_standards.md 2절). '순신 대비 %'는 시험판 18 순신 = 시원함의 높이를 보는 참고 칸일 뿐, 맞추는 목표가 아님.</p>`;
const head=`<div class="wrap"><table><thead><tr><th class="t"></th>${H.map(h=>`<th>${esc(h.display_name)}</th>`).join("")}</tr></thead><tbody>`;
if(real){const b=real[BASE_HERO]||{};o+=`<h4>실측 (판 ${esc(key)}) ${evBadge(ev.grade,ev.build,ev.date)}</h4>${ev.summary?`<div><b class="b">${esc(ev.summary)}</b></div>`:""}<p class="note">${esc(ev.notes||"")} · 파일 evidence/${esc(ev.id)}.json</p>`+head+
FEEL_COLS.map(([c,l,f])=>`<tr><td class="t"><b>${l}</b>${f?`<div class="f">${esc(f)}</div>`:""}</td>${H.map(h=>{const v=(real[h.id]||{})[c];return `<td>${v==null?"—":n(v,2)+(h.id===BASE_HERO?"":pctOf(v,b[c]))}</td>`}).join("")}</tr>`).join("")+"</tbody></table></div>"}
else o+=`<p class="w">이 판은 아직 실측 없음 — probe/skill_share_ap.gd로 재서 evidence/에 feel 칸을 넣기 (evidence/README.md).</p>`;
const E=rows.map(feelEst),bi=rows.findIndex(r=>r.h.id===BASE_HERO);
o+=`<h4>표 [추정] — 데이터로 계산 ${evBadge("model",V.meta.label,V.meta.date)}</h4>`+head+[["hits_s","초당 타수"],["slow","공격 중 평균 속도 배율"],["cover","기술이 남는 넓이×시간"]].map(([c,l])=>
`<tr><td class="t"><b>${l}</b></td>${E.map((e,i)=>`<td class="t">${n(e[c][0],c==="cover"?1:2)}${i===bi?"":pctOf(e[c][0],E[bi]?E[bi][c][0]:0)}<div class="f">${esc(e[c][1])}</div></td>`).join("")}</tr>`).join("")+"</tbody></table></div>";
return o}
