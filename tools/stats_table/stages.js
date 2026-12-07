// 기술 나란히 (메인 12-08 사용자 '기술 단계마다 값'): 영웅 넷 × 기술 넷 줄마다 단계 0~4 값, 그리고 4번 기 모으기 칸(1·2·3칸)별 값.
// 단계 사본은 extract.gd가 게임 코드 SkillGrowthData.scaled_def로 뽑은 것(V.staged) — 판정 크기·4단계 '하나 더'를 여기서 흉내 내지 않는다.
// 모으기 식은 게임 코드를 옮김 (판 18.2 기준, 줄 번호는 80efeea5):
//  모은 정도 c = (누른 시간 − 문턱) ÷ full_charge_time (skill_input.gd:60), 문턱 = 단추 hold_threshold · 손짓 gesture_hold_threshold.
//  ChargeScaling (charge_scaling.gd:46~80): 계단이면 k = 칸 ÷ stages, 아니면 k = c^exponent; between = lerp(lo, hi, k); 가득 = c ≥ 0.999.
const STAGE_NAMES=["0단계","1단계","2단계","3단계 (보통 끝)","4단계 (어려움·지옥만)"];
function stagedDefs(h,slot){const st=V.staged&&V.staged[h._p];return st&&st[slot]?st[slot]:null}
// 단계 사본을 꽂은 영웅 사본: 사본은 이미 그 단계 크기라 growth를 꺼서 표 함수가 크기를 두 번 곱하지 않게.
function heroAtStage(h,slot,k){const d=stagedDefs(h,slot);if(!d||!d[k])return null;const kit=Object.assign({},R(h.kit));kit[slot]=Object.assign({},d[k],{growth:false});return Object.assign({},h,{kit})}
// 최대 맞는 수: 기술 코드에 상한이 있는 것만 수, 나머지는 판정 안 전부. 4단계 '하나 더' 칸(top_plus_props)은 값을 붙여 보인다.
const MAXHIT={LightningSkill:s=>`벼락 ${s.max_bolts}개(+가득 ${(R(s.charge_scaling)||{}).full_count_bonus||0}) × 번짐 안 전부`,ConstellationSkill:s=>`별 ${s.max_stars}개 (선·떨어짐 안, 적마다 한 번)`,
 HaeilSkill:s=>`물결 ${1+(s.extra_waves||0)}개 × 적 최대 ${s.rake_max_targets}`,CanvasSkill:()=>"원 안 전부 (가둠)",PadoSkill:s=>`띠 안 전부 × ${s.hit_count}타`,
 JeongeumSkill:s=>`가운데 + 글자 ${s.glyphs?[...s.glyphs].length:"?"}개 둘레`,CritterSkill:s=>`벌레 ${s.critter_count??s.count??"?"}마리 × 무는 둘레`,ThunderTrailSkill:()=>"길 안 전부 (끌어옴)",InkBleedSkill:()=>"띠 안 전부"};
const TP_NAME={beats:"박자",cuts:"베기",sweeps:"바퀴",count:"한 번에 부름",max_alive:"최대 살아 있음",extra_stars:"덤 별",bloom_count:"번짐 꽃",hits_by_stage:"조이기 타수(칸별)",glyphs:"글자"};
function maxHit(s){const f=MAXHIT[s._class];let t=f?f(s):"원 안 전부";const tp=(s.top_plus_props||[]).filter(p=>s[p]!=null&&!/^(max_bolts|max_stars|extra_waves|hit_count|glyphs)$/.test(p));
if(tp.length)t+=" · "+tp.map(p=>`${TP_NAME[p]||p} ${Array.isArray(s[p])?s[p].join("·"):s[p]}`).join(" · ");return t}
function ccText(i){return [i.stun&&"기절 "+i.stun,i.slow&&"느림 "+i.slow,i.push].filter(Boolean).join(" · ")||"—"}
function stageCell(h,slot,k){const hh=heroAtStage(h,slot,k);if(!hh)return null;const r=slotRow(hh,slot,undefined,k);if(!r)return null;const s=r.i.s;
return {one:r.i.one,dim:dimOf(r.i),max:maxHit(s),ev:r.ev,cc:ccText(r.i),crowd:r.crowd,s}}
function stageSideSection(){const G=growth(),rows=[];for(const h of heroes())for(const [slot,label] of SLOTS){const c=STAGES.map(k=>stageCell(h,slot,k));if(!c[0])continue;rows.push({h,slot,label,c})}
if(!rows.length)return `<h2>기술 나란히 — 단계 0~4</h2><p class="note">이 판은 단계 사본이 없음 (extract.gd staged, 18.2부터 뽑음).</p>`;
const cell=x=>x?`${n(x.one,1)} · ${esc(x.dim)}<br>${esc(x.max)}<br>${n(x.ev,2)}초 · ${esc(x.cc)}`:"—";
return `<h2>기술 나란히 — 단계 0~4 (게임 코드 단계 사본)</h2><p class="note">칸 = 한 번 피해 · 범위 / 최대 맞는 수 / 쓰는 간격 · 제어. 단계 사본 = extract.gd가 게임 코드 SkillGrowthData.scaled_def로 뽑은 기술 (판정 크기 ×${(G.size||[]).join("·")} · 4단계 '하나 더'). 패는 안 붙임 — 끝판(패 다 붙임)은 아래 '기술 끝판 값'. <b>4단계는 어려움·지옥에서만 열림</b> (보통 끝 ${(G.max_stage_by_mode||[3])[0]}단계). 모아 쓰기는 가득 모았을 때.</p>`+
table([["영웅",x=>esc(x.h.display_name),{t:1}],["칸",x=>x.label,{t:1}],["기술",x=>esc(nm(x.c[0].s)),{t:1}],...STAGES.map(k=>[STAGE_NAMES[k],x=>cell(x.c[k]),{t:1,g:"d"}])],rows)}
// ---- 4번 기 모으기: 칸(1·2·3)마다 ----
function csOf(s){return R(s.charge_scaling)||null}
function csK(cs,c){c=Math.min(Math.max(c,0),1);if(cs&&cs.stepped)c=csStage(cs,c)/Math.max(cs.stages||1,1);return Math.pow(c,Math.max(cs?cs.exponent??1.5:1,0.01))}
function csStage(cs,c){const n=Math.max(cs.stages||1,1);return c>=0.999?n:Math.min(Math.max(Math.floor(c*n),0),n-1)}
const csBetween=(cs,lo,hi,c)=>cs?lo+(hi-lo)*csK(cs,c):lo+(hi-lo)*Math.min(Math.max(c,0),1);
const isFull=c=>c>=0.999,rnd=Math.round;
const byStage=(cs,t,c,d)=>(!t||!t.length||!cs)?d:t[Math.min(Math.max(csStage(cs,c),0),t.length-1)];
// 기술마다: 피해 합 = 줄기(벼락·별·물결·조임)마다 적 하나에 맞을 때 합 · 범위 · 최대 맞는 수. 줄 번호 = 판 18.2 코드.
const CHARGE={
LightningSkill:(s,c)=>{const cs=csOf(s),f=isFull(c),b=rnd(csBetween(cs,s.min_bolts,s.max_bolts,c))+(f?(cs.full_count_bonus||0):0),lp=f?(s.linger_pulses||0):0,ld=lp*Math.max(rnd(s.damage*(s.linger_hit_ratio??0.34)),1),big=f&&s.last_radius_mult>1;
 return {sum:b*s.damage+ld,one:s.damage+ld,parts:`벼락 ${b} × ${s.damage}${lp?` + 여운 ${lp} × ${Math.max(rnd(s.damage*(s.linger_hit_ratio??0.34)),1)}`:""}`,range:`번짐 ${n(s.splash_radius,0)}${big?` · 끝 큰 벼락 ${n(s.splash_radius*s.last_radius_mult,0)}`:""} · 찾는 거리 ${n(s.search_radius,0)}`,max:`벼락 ${b}개 × 번짐 안 전부`,src:"lightning_skill.gd:56 bolt_count, :82 가득 큰 벼락, :154 여운"}},
ConstellationSkill:(s,c)=>{const cs=csOf(s),f=isFull(c),st=rnd(csBetween(cs,s.min_stars,s.max_stars,c)),line=st*s.damage,sh=s.shower?(st-(f?1:0))*rnd(s.damage*(s.shower_damage_mult??1))+(f?rnd(s.damage*s.core_damage_mult):0):0,
 hold=byStage(cs,s.hold_by_stage,c,(s.hold_by_stage||[]).slice(-1)[0]||0),pulses=s.hold_pulse>0?Math.floor((hold+0.008)/Math.max(s.hold_pulse,0.05)):0,hd=pulses*Math.max(rnd(s.damage*(s.hold_hit_ratio??0.5)),1);
 const pp=Math.max(rnd(s.damage*(s.hold_hit_ratio??0.5)),1);return {meas:f&&pulses>=3?`실제(60fps) ${s.damage+(s.shower?rnd(s.damage*(s.shower_damage_mult??1)):0)+hd-pp+(s.shower?rnd(s.damage*s.core_damage_mult):0)} (펄스 ${pulses-1}번) — 프레임 따라 다름 (버그: constellation_hold.gd:44 끝 여유 -0.008이 60fps 마지막 틱 오차를 못 덮어 셋째 펄스가 빠짐, 240fps는 3번; 스킬 세션 12-08)`:"",sum:line+sh+hd,one:s.damage+(s.shower?rnd(s.damage*(s.shower_damage_mult??1)):0)+hd+(f&&s.shower?rnd(s.damage*s.core_damage_mult):0),parts:`선 ${st} × ${s.damage}${s.shower?` + 떨어짐 ${st-(f?1:0)} × ${rnd(s.damage*(s.shower_damage_mult??1))}${f?` + 큰 별 ${rnd(s.damage*s.core_damage_mult)}`:""}`:""}${pulses?` + 남는 별자리 ${pulses} × ${Math.max(rnd(s.damage*(s.hold_hit_ratio??0.5)),1)} (${n(hold,2)}초)`:""}`,
 range:`선 폭 ${n(s.line_width,0)} · 떨어짐 ${n(s.splash_radius,0)}${f?` · 큰 별 ${n(s.splash_radius*s.core_radius_mult,0)}`:""} · 부채 ${byStage(cs,s.spread_by_stage,c,s.spread_degrees)}° · 닿는 거리 ${n(s.reach,0)}`,max:`별 ${st}개 (선·떨어짐마다 적은 한 번)`,src:"constellation_skill.gd:136 star_count, :236 _by_stage, star_shower.gd:153, constellation_hold.gd:44·56"}},
CanvasSkill:(s,c)=>{const cs=csOf(s),r=csBetween(cs,s.min_radius,s.max_radius,c),hold=csBetween(cs,s.min_hold,s.max_hold,c),hits=Math.max(rnd(byStage(cs,s.hits_by_stage,c,s.squeeze_hits)),1),d=rnd(s.damage*(s.damage_mult??1));
 return {sum:d,one:d,parts:`가둔 적마다 ${d} (조이기 ${hits}타로 나눔)`,range:`반경 ${n(r,0)} · 가둠 ${n(hold,2)}초`,max:`원 안 전부 (가둠 ${n(hold,1)}초)`,src:"canvas_skill.gd:50 반경, :54 가둠, :90 조이기 타수"}},
HaeilSkill:(s,c)=>{const cs=csOf(s),f=isFull(c),d=Math.max(rnd(csBetween(cs,s.min_damage,s.max_damage,c)*(f?(cs.full_bonus??1):1)),1),w=1+(s.extra_waves||0),k=cs?csK(cs,c):c,rk=s.rake_hits||[1,1],nh=Math.max(rnd(rk[0]+(rk[1]-rk[0])*k),1),sc=csBetween(cs,s.min_scale,s.max_scale,c);
 return {sum:d*w,one:d,near:d*w,parts:`물결 ${w} × ${d} (적마다 ${nh}타로 나눔)`,range:`물결 크기 ×${n(sc,2)} · 밀침 ${n(cs?cs.knockback[0]+(cs.knockback[1]-cs.knockback[0])*k:0,0)}`,max:`물결 ${w}개 × 적 최대 ${s.rake_max_targets}`,src:"haeil_skill.gd:141 rake_count, :167 damage_at, :168 크기"}}};
function chargeAt(h,k,c){const d=stagedDefs(h,"charge");if(!d||!d[k])return null;const f=CHARGE[d[k]._class];return f?f(d[k],c):null}
function chargeTimes(h){const kit=R(h.kit)||{},T=kit.full_charge_time??1,b=kit.hold_threshold??0.2,g=kit.gesture_hold_threshold??0.3;return [1,2,3].map(i=>({i,c:i/3,btn:b+T*i/3,ges:g+T*i/3}))}
function chargeSection(){const hs=heroes().filter(h=>stagedDefs(h,"charge"));if(!hs.length)return "";
return `<h2>4번 기 모으기 — 칸마다 × 단계 0~4</h2><p class="note">줄 = 단추가 차는 칸 (괄호 = 단추로 누른 시간 · 손짓은 +${n(((R(hs[0].kit)||{}).gesture_hold_threshold??0.3)-((R(hs[0].kit)||{}).hold_threshold??0.2),1)}초). 모은 정도 c = (누른 시간 − 문턱) ÷ 가득 시간 (skill_input.gd:60). 계단 기술은 칸마다 k = 칸 ÷ 3, 순신 해일검기는 계단이 없어 k = c^지수를 같은 시점(c = ⅓·⅔·1)에서 끊음. 칸 = 피해 합 (줄기마다 적 하나에 맞을 때) · 한 대상 (적 하나가 받는 피해, 스킬 세션 실측과 같은 정의) · 범위 · 최대 맞는 수. 패 없음.</p>`+
hs.map(h=>{const d0=stagedDefs(h,"charge")[0],cs=csOf(d0);return `<h3>${esc(h.display_name)} · ${esc(nm(d0))} <span class="k">${cs&&cs.stepped?`계단 ${cs.stages}칸`:`계단 없음 (지수 ${cs?cs.exponent:"-"})`} · 가득 ${n((R(h.kit)||{}).full_charge_time,2)}초</span></h3>`+
table([["칸",x=>`${x.i}칸${x.i===3?" (가득)":""} <span class="k">(${n(x.btn,3)}초)</span>`,{t:1}],...STAGES.map(k=>[STAGE_NAMES[k],x=>{const v=chargeAt(h,k,x.c);return v?`<b>${n(v.sum,0)}</b> · 한 대상 ${n(v.one,0)}${v.near&&v.near!==v.one?` (가까우면 ${n(v.near,0)})`:""}${v.meas?` <span class="w">${esc(v.meas)}</span>`:""} <span class="k">${esc(v.parts)}</span><br>${esc(v.range)}<br>${esc(v.max)}`:"—"},{t:1,g:"d"}])],chargeTimes(h))}).join("")}
