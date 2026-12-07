// 적 종류별 표에 더한 칸 (메인 12-08 '관리 표가 본체'): 사거리 · 공격 간격 · 제어 · 지도 칸 배율 · 광폭 값 · 광폭 손잡이(짝 시험) · 18.2 후보.
// 값은 stats.json(데이터 원본). 광폭 = 우두머리 boss_feel.frenzy (BossFrenzyData), 손잡이 값은 난이도 세션 evidence(knobs 칸)가 오면 채움.
const tierOf=e=>e.is_boss?"우두머리":R(e.boss_feel)&&!e.is_boss?"중간 우두머리":e.is_elite?"정예":"잡몹";
const atksOf=e=>[R(e.attack),...RL(e.patterns)].filter(Boolean);
const ccOf=a=>[a.kind==="Pull"||a.pull_distance?`끌기 ${a.pull_distance||""}px ${n(a.pull_time)}초`:"",a.root_time?`묶기 ${n(a.root_time)}초`:"",a.push_distance?`밀기 ${a.push_distance}px`:""].filter(Boolean).join(", ");
const frenzyOf=e=>{const bf=R(e.boss_feel);return bf?R(bf.frenzy):null};
// 광폭 손잡이 (난이도 세션 짝 시험 중, 메인 12-08): 칸만 먼저. evidence의 knobs = {적 파일 이름 또는 "all": {손잡이: 값}}.
const FZ_KNOBS=[["fz_cc","광폭 제어"],["fz_wind","광폭 예고"],["w12","물결 1·2"],["shove3","밀고 당기기 3초"],["shove5","밀고 당기기 5초"],["start18","광폭 시작 밀고 당기기 ×1.8"]];
function knobEv(){const L=(typeof EV!=="undefined"?EV:[]).filter(e=>e.knobs);return L.length?L[L.length-1]:null}
function enemyMoreCols(){const C=V.res["res://data/difficulty/curve.tres"]||{},kv=knobEv();const empty=`<span class="bad">빈칸</span>`;
return [["등급",e=>tierOf(e)],
["사거리",e=>{const a=R(e.attack)||{};const v=[a.trigger_range?`공격 ${a.trigger_range}`:"",e.reach_px?`닿음 ${e.reach_px}`:"",e.preferred_range?`머무름 ${e.preferred_range}`:""].filter(Boolean).join(" · ");return v?[v,a.trigger_range||e.reach_px||0]:"—"},{g:"d",t:1}],
["공격 간격(초)",e=>{const cs=atksOf(e).map(a=>a.cooldown).filter(x=>x!=null);return cs.length?[cs.map(x=>n(x)).join(" · "),Math.min(...cs)]:"—"},{g:"d"}],
["제어 기술",e=>atksOf(e).map(ccOf).filter(Boolean).join(" / ")||"—",{g:"d",t:1}],
["지도 칸 0→3 체력 · 피해",e=>[`${(C.hp_mult||[1]).map(m=>Math.round(e.max_hp*m)).join("/")} · ${(C.damage_mult||[1]).map(m=>Math.round((e.contact_damage||0)*m)).join("/")}`,e.max_hp],{g:"m",t:1,f:"난이도 곡선 hp_mult·damage_mult × 원본 (지도 칸 = 전장 차례)"}],
["광폭 문턱 · 쿨× · 회복× · 부르기",e=>{const f=frenzyOf(e);if(!f)return e.is_boss?empty:"—";const cn=f.cooldown_mult_normal>=0?`보통 ${n(f.cooldown_mult_normal)} / 어려움+ ${n(f.cooldown_mult)}`:n(f.cooldown_mult);
return [`${Math.round(f.hp_frac*100)}% · 쿨×${cn} · 몸 회복×${n(f.recovery_mult)} · ${n(f.summon_every)}초마다 (어려움 ${n(f.summon_every_hard)}) · 체력 ${Math.round((f.heal_frac||0)*100)}% 되찾음`,f.hp_frac]},{g:"d",t:1,f:"BossFrenzyData: hp_frac·cooldown_mult(_normal)·recovery_mult·summon_every·heal_frac"}],
["밀고 당기기",e=>{const f=frenzyOf(e);if(!f)return e.is_boss?empty:"—";const v=Object.entries(f).filter(([k,x])=>/shove|push|pull/.test(k)&&typeof x=="number");return v.length?v.map(([k,x])=>`${k} ${n(x)}`).join(", "):empty},{g:"d",t:1,f:"광폭 데이터의 shove·push·pull 칸 — 아직 없으면 빈칸 (짝 시험 중)"}],
...FZ_KNOBS.map(([k,l])=>[`${l} <span class="k">${k}</span>`,e=>{if(!e.is_boss)return "—";const v=kv&&(kv.knobs[base(e._p)]||kv.knobs.all);return v&&v[k]!=null?esc(String(v[k])):empty},{g:"b",f:"난이도 세션 짝 시험 손잡이 — evidence knobs가 오면 채움"}])]}
// ── 전장 표에 더한 칸: 물결 합 적 수 · 대형 · 우두머리 체력 영웅별 (boss_hp_mult) · 18.2 후보.
function stageWaveCount(s){const ws=R(s.waves)||{};let k=0;RL(ws.waves).forEach(w=>{k+=(w.enemies||[]).length+(w.elite_group||[]).length;RL(w.formations).forEach(f=>k+=f.count||1)});return k}
function stageForms(s){const ws=R(s.waves)||{},c={};const add=(f,tag)=>{const m=R(f.member);const k=`${m?nm(m):"?"}×${f.count||1}${f.shape?` ${f.shape}`:""}${tag}`;c[k]=(c[k]||0)+1};
RL(ws.waves).forEach(w=>{RL(w.formations).forEach(f=>add(f,""));RL(w.smarts_formations).forEach(f=>add(f," (똑똑함)"))});const cf=R(ws.call_formation);if(cf)add(cf," (부르기)");
return Object.entries(c).map(([k,v])=>`${esc(k)}${v>1?` ×${v}번`:""}`).join(", ")}
function stageMoreCols(){const C=V.res["res://data/difficulty/curve.tres"]||{},hs=heroes();
return [["적 수 (물결 합)",s=>stageWaveCount(s),{g:"d",f:"물결마다 enemies + 정예 무리 + 대형 member×count (부르기·똑똑함 대형 빼고)"}],
["대형",s=>stageForms(s)||"—",{g:"d",t:1}],
["우두머리 체력 영웅별",s=>{const b=R(s.boss);if(!b)return "—";const t=s._ow?s._ow.step:0,m=(C.hp_mult||[1])[Math.min(t,(C.hp_mult||[1]).length-1)];
return [hs.map(h=>`${esc(h.display_name)} ${Math.round(b.max_hp*m*(h.boss_hp_mult||1))}`).join(" · "),b.max_hp*m]},{g:"m",t:1,f:"우두머리 max_hp × 지도 칸 체력 배율 × 영웅별 boss_hp_mult"}]]}
// ── 측정 띠 (난이도): 전장 × 보통·어려움·지옥 칸에 '측정 · 띠 · 우두머리+광폭 진 몫'을 평가 칸(section 난이도)에서 모아 나란히. 없으면 빈칸.
// 칸 모양 둘을 읽음: ① cols에 보통·어려움·지옥이 있는 표 (bands-<판>: 영웅, 전장, 보통, 어려움, 지옥, <난이도> 우두머리+광폭 진 몫)
// ② 줄 글에 전장 이름·난이도 말이 든 표 (bands-36·mid-calls: miss50 / 대형 2 / 후 miss50 칸 + 띠 칸). 같은 칸은 날짜가 새 것이 이김.
const STAGE_ALIAS={chochungdo2_garden:["초충도2","초충도 다른 폭"],hansan_1592:["한산"],manchuria_395:["만주"],tsushima_1419:["대마도"],yodong_402:["요동"],silla_relief_400:["신라"],mukpodo_garden:["묵포도"],four_garrisons_1443:["4군"],gyeongbokgung_1433:["경복궁"]};
const MEAS_COLS=["miss50","후 miss50","대형 2"];
function stageHit(st,txt){const al=[st.title,st.id,...(STAGE_ALIAS[st.id]||[])].filter(Boolean);if(st.id==="chochungdo"&&/초충도2|다른 폭/.test(txt.replace(/초충도 보통|초충도 어려움|초충도 지옥/g,"")))return /초충도(?!2| 다른)/.test(txt);return al.some(a=>txt.includes(a))}
function bandGrid(){const sts=V.roots.stages.map(p=>V.res[p]).filter(s=>s&&s._class==="StageTheme"),evs=(typeof EV!=="undefined"?EV:[]).filter(e=>e.section==="난이도"&&e.table&&!e.superseded_by).sort((a,b)=>String(a.date).localeCompare(String(b.date)));
const cell={};const put=(sid,l,v)=>{cell[sid+"/"+l]=v};
for(const e of evs){const c=e.table.cols,ix=k=>c.indexOf(k);
for(const r of e.table.rows){const txt=r.slice(0,2).join(" ");
if(MODES.every(m=>ix(m)>=0)){for(const st of sts)if(stageHit(st,String(r[ix("전장")]??txt)))MODES.forEach((m,l)=>{const d=ix(`${m} 우두머리+광폭 진 몫`);put(st.id,l,{m:r[ix(m)],band:"",die:d>=0?r[d]:"",ev:e})});continue}
const mc=MEAS_COLS.map(ix).find(i=>i>=0),bc=ix("띠");if(mc==null||mc<0)continue;const ls=MODES.map((m,l)=>txt.includes(m)||String(r[ix("난이도")]??"")===m?l:-1).filter(l=>l>=0);
for(const st of sts)if(stageHit(st,txt))for(const l of ls)put(st.id,l,{m:r[mc],band:bc>=0?r[bc]:"",die:"",ev:e})}}
const empty=`<span class="bad">빈칸</span>`;
return table([["전장",s=>`${esc(s.title)}<div class="k">${s.id}</div>`,{t:1}],...MODES.map((m,l)=>[m,s=>{const v=cell[s.id+"/"+l];if(!v)return empty;
return [`<b>${esc(String(v.m))}</b>${v.band?` <span class="k">띠 ${esc(String(v.band))}</span>`:""}${v.die?`<div>우두머리+광폭 진 몫 ${esc(String(v.die))}</div>`:""}<div class="k" title="${esc(v.ev.build||"")}">${esc(v.ev.id)} · ${esc((v.ev.build||"").split(" (")[0].split(". ")[0])}</div>`,parseFloat(v.m)]},{t:1,g:"b"}])],sts)}
// ── 난이도: 보통·어려움·지옥에서 바뀌는 값 한눈에 (데이터에서). 적 체력·피해·속도는 난이도가 아니라 지도 칸 곡선으로만 오른다.
function modeSummary(){const L=V.res["res://data/difficulty/smarts_ladder.tres"]||{},G=growth(),F=V.res["res://data/combat/boss_frenzy.tres"]||{},P=V.res["res://data/combat/boss_frenzy_pressure.tres"]||{};
const cap=l=>(G.max_stage_by_mode||[])[l];const fz=(f,l)=>`쿨×${n(l===0&&f.cooldown_mult_normal>=0?f.cooldown_mult_normal:f.cooldown_mult)} · 틈 ${n(l===0&&f.gap_min_normal>=0?f.gap_min_normal:f.gap_min)}초 · 부르기 ${n(l===0?f.summon_every:f.summon_every_hard)}초 · 이어치기 ${l>=(f.chain_min_mode??9)?"예":"아니오"}`;
return `<h3>난이도마다 바뀌는 값 한눈에</h3>`+table([["난이도",r=>r.m],["똑똑함 덤",r=>(L.difficulty_smarts||[])[r.l]??"빈칸",{g:"d"}],["기술 단계 상한",r=>cap(r.l),{g:"d"}],["판정 크기 상한",r=>`×${G.size[cap(r.l)]}`,{g:"d"}],
["패 문턱 (3·4단계)",r=>`${(G.card_gate||[])[3]}장 · ${(G.card_gate||[])[4]}장${cap(r.l)<4?" (4단계 패는 안 나옴)":""}`,{g:"d"}],
["적 체력·피해·속도 배율",r=>`<span class="k">난이도로는 없음 — 지도 칸 곡선만</span>`,{t:1}],
["광폭 (보통 묶음)",r=>fz(F,r.l),{g:"d",t:1}],["광폭 (pressure: 사마귀·시마즈)",r=>fz(P,r.l),{g:"d",t:1}]],MODES.map((m,l)=>({m,l})))+`<p class="note">광폭 쿨 배율이 보통 ×0.7 < 어려움 ×0.85인 것은 일부러 (8cd5a73f, 12-05 메인 결정 f2): 보통은 광폭 이어치기(같은 공격 한 번 더)가 없고 어려움부터 켜지므로, 보통은 그 대신 쿨을 더 줄이고 바닥 틈 0.9초(어려움 1.2초)로 박자만 빠르게.</p>`}
