// 영웅 힘 셈 (compare.html에서 옮김 — index·compare가 같이 씀): 평타 basic, 기술 칸 slotRow, 영웅 줄 heroRows, 합 sumOf.
// 반격은 회피 성공 COUNTER_EVERY초에 한 번 [추정]. calc.js 다음에 읽는다.
const COUNTER_EVERY=6;
const ai=()=>V.res["res://data/enemies/enemy_ai.tres"]||{boss_cc_scale:0.25,cc_dr_step:0.5,cc_dr_reset:4};
// 평타: 타별 피해·부채꼴 넓이로 혼자·무리. 원거리(세종)는 맞은 적 + 번짐 ×배율.
function basic(h){const a=R(h.attack)||{},L=a.chain_len||3,g=a.step_gap_mults||[],mel=a.use_melee!==false,iv=mel?a.melee_interval:a.ranged_interval;
let cyc=0,sum=0,crowd=0;for(let i=0;i<L;i++){cyc+=iv*(g[i]??1);const d=(mel?a.melee_damage:a.ranged_damage)*(i===L-1&&mel?(a.heavy_damage_mult||1):1);sum+=d;
if(mel){const r=a.melee_range*((a.step_range_mults||[])[i]??1),arc=Math.min(360,a.melee_arc_degrees*((a.step_arc_mults||[])[i]??1));crowd+=d*Math.min(CROWD,Math.max(1,DENS*Math.PI*r*r*arc/360))}
else{const sp=a.ranged_splash_radius||0;crowd+=d*(1+(a.ranged_splash_mult||0)*DENS*Math.PI*sp*sp)}}
return {one:sum,ev:cyc,solo:sum/cyc,crowd:crowd/cyc,boss:sum/cyc,reach:mel?a.melee_range:a.ranged_range,
fx:mel?`${a.melee_damage}×${L-1} + ${n(a.melee_damage*(a.heavy_damage_mult||1),1)} 막타, 부채꼴 ${a.melee_range}px·${a.melee_arc_degrees}° (타별 ×${(a.step_arc_mults||[]).join("/")})`:`쏘기 ${a.ranged_damage}×${L}, ${a.ranged_range}px, 번짐 ${a.ranged_splash_radius}px ×${a.ranged_splash_mult} [추정 넓이]`}}
// 기술 하나를 비교 칸으로: 반격은 회피 성공 6초에 한 번 [추정], 4번은 쿨 + 다 모으는 시간.
function slotRow(h,slot,free,stage){const i=skillInfo(h,slot,free,stage);if(!i)return null;const k=R(h.kit)||{},s=i.s,A=ai();let ev=i.ev,evt=i.evt;
if(slot==="counter"){ev=COUNTER_EVERY;evt=`회피 성공 ${COUNTER_EVERY}초에 한 번 [추정]`}
if(slot==="charge"){ev=(s.cooldown||0)+(k.full_charge_time||1);evt=`쿨 ${s.cooldown} + 다 모으기 ${k.full_charge_time}초`}
let bossOne=i.one,bossNote="";if(s._class==="CritterSkill"){const b=s.boss_bite_scale??1;bossOne=i.one*b;bossNote=`우두머리 물기 ×${b} (실효 ×${n((s.bite_scale??1)*b)}), 우두머리가 벌레를 털어 냄`}
if(s._class==="ConstellationSkill"){bossOne=i.one*(1+s.core_damage_mult);bossNote=`별 하나 + 다 모은 가운데 큰 별 ×${s.core_damage_mult} [추정: 우두머리에 둘 다 박힘]`}
const stun=s.stun_time||(s._class==="CanvasSkill"?s.max_hold:0),slow=s.slow_factor?(s.slow_time||s.duration||0):s.field_time>0&&(s.field_slow??1)<1?s.field_time:(s.mark_by_stage||[]).length?s.mark_by_stage[s.mark_by_stage.length-1]:0;
return {i,ev,evt,solo:i.one/ev,crowd:i.one*i.N/ev,boss:bossOne/ev,bossNote,stun,slow,
stunPct:stun/ev,slowPct:slow/ev,bossStun:stun*(s.boss_stun_mult??1)*A.boss_cc_scale,push:i.push}}
function heroRows(free){return heroes().map(h=>({h,b:basic(h),sl:Object.fromEntries(SLOTS.map(([k])=>[k,slotRow(h,k,free&&(h.id==="sejong"||h.id==="shin_saimdang")?true:undefined)]))}))}
const sumOf=(r,f)=>f(r.b)+SLOTS.reduce((t,[k])=>t+(r.sl[k]?f(r.sl[k]):0),0);
// ── 영웅 기본 수치 표에 더한 칸 (메인 12-08). 값은 stats.json(데이터 원본)에서, 합친 값은 위 basic·slotRow 식.
// 영웅 축 (build/plan/research_standards.md 2절): 축대로 일부러 다른 칸은 색을 칠하지 않는다.
const HERO_AXIS={yi_sun_sin:"속도",gwanggaeto:"무게",sejong:"범위",shin_saimdang:"시간·영역"};
function heroBase(h){const a=R(h.attack)||{},k=R(h.kit)||{};const L=a.chain_len||3,g=a.step_gap_mults||[];
const mel=a.use_melee!==false,iv=mel?a.melee_interval:a.ranged_interval;let cyc=0;for(let i=0;i<L;i++)cyc+=iv*(g[i]??1);
const hps=L/cyc,dps=mel?a.melee_damage*(L-1+(a.heavy_damage_mult||1))/cyc:a.ranged_damage*L/cyc;
return Object.assign(h,{_hero:h.id,_a:a,_k:k,_hps:hps,_dps:dps,_cyc:cyc,_mel:mel})}
// 합친 값: heroRows 한 줄 (평타 + 기술 넷). 우두머리 1초는 영웅별 우두머리 체력 배율로 나눈 '실효'도.
const heroSum=h=>{const r={h,b:basic(h),sl:Object.fromEntries(SLOTS.map(([k])=>[k,slotRow(h,k)]))};return {crowd:sumOf(r,x=>x.crowd||0),boss:sumOf(r,x=>x.boss||0)}};
const guardOf=h=>{const g=R(h.swing_guard);return g?g.damage_taken_mult??1:1};
const evadeRoom=h=>(h.max_dash_charges||0)/Math.max(h.dash_recharge_time||1,0.01);
function heroMoreCols(){return [
["영웅 축",h=>HERO_AXIS[h.id]||"빈칸",{t:1}],
["공격 중 걷기 %",h=>{const v=h._mel?h._a.swing_move_mult:h._a.throw_move_mult;return v==null?"빈칸":[`${Math.round(v*100)}%`,v]},{g:"d",axis:"속도·무게 — 순신 35는 휘두를 때 무게로 일부러 (12-07)",f:"휘두르는 동안 이동 속도 배율 (원거리는 throw_move_mult)"}],
["휘두름 느려짐(초)",h=>h._mel?h._a.swing_slow_time:"—",{g:"d"}],
["연계 끊김(초)",h=>[`평타 ${n(h._a.chain_window)} · 탭 ${n(h._k.combo_window)}`,h._a.chain_window],{g:"d",f:"chain_window(평타 1·2·3타 이음) · combo_window(4타 탭 이음)"}],
["1·2·3타 한 바퀴(초)",h=>[n(h._cyc),h._cyc],{g:"m",f:"Σ 간격×타별 간격 배율",spread:1}],
["타별 넉백",h=>h._mel?[(h._a.step_knockback_mults||[]).map((m,i)=>n(h._a.melee_knockback*m*(i===(h._a.chain_len||3)-1?(h._a.heavy_knockback_mult||1):1),0)).join(" · "),h._a.melee_knockback]:`쏘기 ${h._a.ranged_knockback}`,{g:"d",axis:"무게"}],
["타별 전진 px",h=>h._mel?`붙기 ${(h._a.step_in_px||[]).join("·")} / 내딛기 ${(h._a.lunge_px||[]).join("·")}`:"—",{g:"d",t:1}],
["버팀 (받는 피해×)",h=>R(h.swing_guard)?[`${n(guardOf(h))}${h.id==="gwanggaeto"?` <span class="k">후보 버티기: ×0.85/×0.7·밀림 ×0.5, 내닫기 0칸일 때만</span>`:""}`,guardOf(h)]:"없음",{g:"d",f:"swing_guard.damage_taken_mult — 휘두르는 동안 받는 피해 배율. 18.2 후보 광개토 버티기(340e6aff): 피해 ×0.85/×0.7 · 밀고 당기기 거리 ×0.5, 내닫기 0칸일 때만 켜짐"}],
["4타 뒤 평타 막힘(초)",h=>h._k.finisher_recover==null?"빈칸":h._k.finisher_recover<0?"시전 동작 끝까지":h._k.finisher_recover,{g:"d"}],
["4타 자동",h=>{const af=V.res[((V.roots.autofinish||[])[0])||""];if(af&&af.on){const t=h._cyc+(af.wait||0);return [`자동 (전 영웅), 약 ${n(t)}초마다 <span class="k">한 바퀴 ${n(h._cyc)} + 기다림 ${n(af.wait)} · 닿는 거리 ×${n(h._mel?af.melee_reach_mult:af.ranged_reach_mult)}</span>`,t]}
return h._k.combo_auto_counts?[`자동, ${n(h._cyc+(h._k.finisher_after_strike||0))}초마다`,h._cyc]:"탭으로 (자동 평타는 안 셈)"},{g:"m",t:1,f:"data/feel/auto_finish.tres(AutoFinishData) on이면 자동 3타가 닿을 때 마무리 — 한 바퀴 + wait [추정: 적이 늘 닿음]. 없으면 kit.combo_auto_counts"}],
["맞을 때 몸 반응 (영웅 제어 B)",h=>{const c=V.res[((V.roots.herocc||[])[0])||""];return c?`${c.show?"보임":"끔"} · 휘청 ${n(c.lean_deg)}° ${n(c.lean_time)}초 · 큰 한 방 밀림 ${n(c.big_push_px)}px ${n(c.big_push_time)}초`:"없음"},{g:"d",t:1,f:"data/feel/hero_cc_feel.tres(HeroCcFeelData) — 전 영웅 공통"}],
["내닫아 치기",h=>h._k.dash_auto?`피해 ×${h._k.dash_auto_damage_mult} · ${h._k.dash_auto_cone_deg}°`:"없음",{g:"d"}],
["내닫기 회피 여유 (칸/초)",h=>[n(evadeRoom(h)),evadeRoom(h)],{g:"m",spread:1,f:"내닫기 칸 ÷ 다시 차는 시간"}],
["생존 지표",h=>{const v=h.max_hp/guardOf(h)*evadeRoom(h);return [n(v,0),v]},{g:"m",spread:1,f:"체력 × (1 ÷ 버팀 배율) × 회피 여유 — 견줌용 [추정]"}],
["무리 1초 피해 합",h=>{const v=heroSum(h).crowd;return [n(v,0),v]},{g:"m",axis:"범위",f:"평타 + 기술 넷의 무리 1초 (기술 표 식, 보통 끝 단계)"}],
["우두머리 1초 피해 합",h=>{const s=heroSum(h).boss,e=s/(h.boss_hp_mult||1);return [`${n(s,1)} <span class="k">실효 ${n(e,1)} (÷${h.boss_hp_mult})</span>`,e]},{g:"m",spread:1,f:"평타 + 기술 넷의 우두머리 1초. 실효 = ÷ 영웅별 우두머리 체력 배율"}]]}
// ── 기술 끝판 값 (메인 12-08 '끝에 가면 반격이 어마무시'): 그 칸 패를 다 쌓고(큰 변형 ★은 한 판 하나라 따로) 보통 끝 3단계 / 어려움·지옥 4단계.
// 패 적용은 growth.js withMods (run_build처럼 Mul 곱·Add 더함·scale_with 같이). 4단계 '하나 더'(top_plus)는 같은 총 피해를 나누기만 해 셈에 없음.
const cardMods=(u,slot)=>RL(u.mods).filter(m=>m.target===slot||(m.target==="kit"&&((slot==="charge"&&m.property==="full_charge_time")||(slot==="counter"&&m.property==="counter_window"))));
function slotEnd(h,slot,st,major){let hh=h;const used=[];for(const [pool,isMajor] of [[R(h.upgrade_pool),false],[R(h.major_pool),true]]){if(isMajor&&!major)continue;
for(const u of RL(pool&&pool.upgrades)){const mods=cardMods(u,slot);if(!mods.length)continue;hh=withMods(hh,mods,u.max_stacks||1);used.push(`${u.title}${isMajor?" ★":""} ×${u.max_stacks||1}`)}}
return {r:slotRow(hh,slot,undefined,st),used}}
// 실제로 쓴 몫: 평가 칸(evidence) 중 share 칸이 있는 것 — {영웅 id: {칸: {runs_casts, trash_pct, boss_pct}}}, 이 판 키와 같은 것 먼저, 없으면 가장 새 것.
function shareEv(){const L=(typeof EV!=="undefined"?EV:[]).filter(e=>e.share);if(!L.length)return null;const key=Object.keys(S.versions).find(k=>S.versions[k]===V);return L.filter(e=>e.version===key).pop()||L[L.length-1]}
function skillEndSection(){const G=growth(),cap=G.max_stage_by_mode||[3,4,4],ev=shareEv(),rows=[];
for(const h of heroes()){const ctr=slotEnd(h,"counter",cap[1]).r;for(const [slot,label] of SLOTS){const r0=slotRow(h,slot,undefined,0);if(!r0)continue;
const e3=slotEnd(h,slot,cap[0]),e4=slotEnd(h,slot,cap[1]),sh=ev&&ev.share[h.id]&&ev.share[h.id][slot];rows.push({_hero:h.id,h,slot,label,r0,e3,e4,ctr,sh})}}
const cell=x=>x&&x.i?`${n(x.i.one,0)} · ${esc(dimOf(x.i))} · <b>${n(x.crowd,0)}</b>`:"—";
const wait=`<span class="k">측정 대기</span>`;
return `<h2>기술 끝판 값 — 패 다 붙임 · 반격 비율 · 실제로 쓴 몫</h2><p class="note">칸 = 한 번 피해 · 판정 크기 · <b>무리 1초</b> (위 기술 표와 같은 식) [표 추정]. 끝판 = 그 칸 일반 패를 다 쌓음 (★ 큰 변형은 한 판 하나라 뺌) + 보통 끝 ${cap[0]}단계 / 어려움·지옥 ${cap[1]}단계. 반격 ÷ 이 기술 = 끝판(${cap[1]}단계) 무리 1초 비. 실제로 쓴 몫 = 사람 봇 [봇 실측]${ev?` (${esc(ev.id)}, ${esc(ev.build||"")})`:""} — 없으면 측정 대기.</p>`+
table([["영웅",x=>esc(x.h.display_name),{t:1}],["칸",x=>x.label,{t:1}],["기술",x=>esc(nm(x.r0.i.s)),{t:1}],["0단계",x=>[cell(x.r0),x.r0.crowd],{g:"m"}],
[`보통 끝 ${cap[0]}단계 + 패`,x=>[cell(x.e3.r),x.e3.r.crowd],{g:"m"}],[`어려움·지옥 ${cap[1]}단계 + 패`,x=>[cell(x.e4.r)+` <span class="k">우두머리 1초 ${n(x.e4.r.boss,1)}</span>`,x.e4.r.crowd],{g:"m"}],
["0→끝 ×",x=>[`×${n(x.e4.r.crowd/Math.max(x.r0.crowd,1e-9),1)}`,x.e4.r.crowd/Math.max(x.r0.crowd,1e-9)],{g:"m"}],
["반격 ÷ 이 기술",x=>x.slot==="counter"?"—":[`×${n(x.ctr.crowd/Math.max(x.e4.r.crowd,1e-9),1)}`,x.ctr.crowd/Math.max(x.e4.r.crowd,1e-9)],{g:"m",f:"끝판 무리 1초: 반격 ÷ 이 기술"}],
["붙인 패",x=>x.e4.used.map(t=>`<span class="chip">${esc(t)}</span>`).join(" ")||"없음",{t:1}],
["한 판 쓴 수",x=>x.sh&&x.sh.casts!=null?[n(x.sh.casts,1),x.sh.casts]:wait,{g:"b"}],["잡몹 피해 몫",x=>x.sh&&x.sh.trash!=null?[`${n(x.sh.trash,1)}%`,x.sh.trash]:wait,{g:"b"}],
["우두머리 피해 몫",x=>x.sh&&x.sh.boss!=null?[`${n(x.sh.boss,1)}%`,x.sh.boss]:wait,{g:"b"}]],rows)}
