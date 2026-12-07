// 수치표 공용 계산 (viewer.html·compare.html): stats.json 리소스 읽기 도우미, 표 그리기, 기술 피해·간격·무리 어림.
// 전역 V = 지금 판(stats.json의 versions[키]).
const SLOTS=[["tap","1번 4타"],["dash","2번 내닫기 뒤"],["counter","3번 반격"],["charge","4번 모아 쓰기"]];
const R=x=>x&&x._ref?V.res[x._ref]:x, RL=a=>(a||[]).map(R).filter(Boolean);
const esc=s=>String(s??"").replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
const n=(v,d=2)=>v==null||v===""?"":typeof v=="number"?String(+v.toFixed(d)):esc(v);
const base=p=>p.split("/").pop().replace(".tres","");
const nm=o=>o?(o.display_name||o.title||o.label||o.id||""):"";
const enemyName=p=>{const o=V.res[p];return (o&&(o.display_name||o.id))||base(p)};
// 표 하나: cols=[[머리, row=>값, {t:글자칸,f:식 설명}]], rows=[{...,_hero}]
function table(cols,rows,opt={}){const rawOf=v=>Array.isArray(v)?v[1]:v,sp=cols.map(c=>{if(!(c[2]&&c[2].spread))return null;const v=rows.map(r=>{try{return +rawOf(c[1](r))}catch(e){return NaN}}).filter(x=>isFinite(x)&&x>0);
if(v.length<2)return null;const hi=Math.max(...v),lo=Math.min(...v);return hi/lo>=SPREAD?{hi,lo,k:hi/lo}:null});
let h='<div class="wrap"><table><thead><tr>'+cols.map(c=>`<th class="${c[2]&&c[2].t?"t":""}" title="${esc(c[2]&&c[2].f||"")}">${c[0]}${c[2]&&c[2].g?GRADE_MARK[c[2].g]||"":""}${c[2]&&c[2].axis?` <span class="k">[축: ${esc(c[2].axis)}]</span>`:""}</th>`).join("")+"</tr></thead><tbody>";
for(const r of rows){h+=`<tr${r._hero?` data-hero="${r._hero}"`:""}>`+cols.map((c,ci)=>{let v=c[1](r);const raw=Array.isArray(v)?v[1]:v;const txt=Array.isArray(v)?v[0]:(typeof v=="number"?n(v):(v??""));
const s=sp[ci],hit=s&&(+raw===s.hi||+raw===s.lo);
return `<td class="${c[2]&&c[2].t?"t":""}${hit?" spread":""}"${hit?` title="영웅 사이 ×${n(s.k)} 벌어짐"`:""} data-v="${esc(typeof raw=="number"?raw:String(raw).replace(/<[^>]+>/g,""))}">${txt}</td>`}).join("")+"</tr>"}
return h+"</tbody></table></div>"}
const heroes=()=>V.roots.heroes.map(p=>Object.assign({_p:p},V.res[p])).filter(h=>h.playable!==false);
const growth=()=>V.res[V.roots.growth[0]]||{size:[0.75,0.88,1,1.3,1.45],max_stage_by_mode:[3,4,4],card_gate:[0,0,0,3,4]};
const res=cls=>Object.entries(V.res).filter(([p,o])=>o._class===cls);
// ── 기술: 적 하나가 한 번 시전에 받는 피해 [값, 식]. m = 4타 배율 (정수 피해는 게임처럼 round(v×m), 최소 1)
const rd=(v,m)=>m===1?v:Math.max(1,Math.round(v*m)),split=(s,m,k)=>[rd(s.damage,m),`${rd(s.damage,m)} (${s[k]}타로 나눔)`];
const SPEC={
HaeryongSkill:(s,m)=>[rd(s.damage,m)*s.beats,`${rd(s.damage,m)}×${s.beats}베기`],QuakeSkill:(s,m)=>split(s,m,"beats"),ThunderTrailSkill:(s,m)=>split(s,m,"beats"),ConquerorSkill:(s,m)=>split(s,m,"beats"),
LightningSkill:(s,m)=>[rd(s.damage,m),`벼락 하나 ${rd(s.damage,m)}, 벼락 ${s.min_bolts}~${s.max_bolts}개 (모은 만큼)`],
JeongeumSkill:(s,m)=>{const t=Math.floor(s.duration/s.hit_interval);return [rd(s.damage,m)*t,`${rd(s.damage,m)}×${t}틱 (${s.duration}초÷${s.hit_interval}, 가운데 적)`]},
MeteorSkill:(s,m)=>split(s,m,"beats"),SundialSkill:(s,m)=>[rd(s.damage,m),`${rd(s.damage,m)} + 느림`],
ConstellationSkill:(s,m)=>[rd(s.damage,m),`별 하나 ${rd(s.damage,m)} (${s.twinkle_hits}타로 나눔), 별 ${s.min_stars}~${s.max_stars}개, 가운데 ×${s.core_damage_mult}`],
CritterSkill:(s,m)=>{const b=rd(s.damage,m)*(s.bite_scale??1);return [b*s.bites*s.count,`${n(b)}×${s.bites}물기×${s.count}마리 (물기 ${rd(s.damage,m)}×${s.bite_scale??1})`]},
InkBleedSkill:(s,m)=>{const t=Math.floor(s.duration/s.interval);return [rd(s.damage,m)*t,`${rd(s.damage,m)}×${t}틱 (${s.duration}초÷${s.interval})`]},
PlumBlossomSkill:(s,m)=>split(s,m,"beats"),CanvasSkill:(s,m)=>split(s,m,"squeeze_hits"),
PadoSkill:(s,m)=>[s.hit_count*rd(s.damage_per_hit,m),`${rd(s.damage_per_hit,m)}×${s.hit_count}타`],CounterSlashSkill:(s,m)=>[rd(s.damage,m),`${rd(s.damage,m)}`],
HaeilSkill:(s,m)=>[rd(Math.round(s.max_damage*((R(s.charge_scaling)||{}).full_bonus??1)),m),`${s.min_damage}~${s.max_damage} (모은 만큼), 다 모으면 ×${(R(s.charge_scaling)||{}).full_bonus??1}`]};
// 무리: 졸병 22마리가 영웅 둘레 350px 원에 고르게 (build/plan/skill4_compare_12-05.md 가정) → 판정 넓이(적 몸 20px 더함) 비례, 상한 22.
const CROWD=22,CLOUD=350,DENS=CROWD/(Math.PI*CLOUD*CLOUD),body=20;
const fromArea=(ar,txt)=>[Math.min(CROWD,DENS*ar),txt];
const SHAPE={JeongeumSkill:(s,k)=>{const R=s.radius*k,r=(s.glyph_hit_radius||30)*k+body,g=[...(s.glyphs||"ㄱㄴㄷㅁㅅㅇ")].length,band=Math.min(CROWD,DENS*Math.PI*((R+r)**2-Math.max(0,R-r)**2)),cov=Math.min(1,g*r/(Math.PI*R));return [Math.min(CROWD,1+band*cov),`가운데 1 + 고리 띠 ${n(band,1)}마리 × 글자가 덮는 몫 ${n(cov,2)} (글자 ${g}개, 판정 반경 ${n(r,0)}px, 고리 ${n(R,0)}px) [추정: 띠 안 적이 머문다고 봄]`]},
CritterSkill:(s,k)=>{const b=s.bite_radius>0?s.bite_radius*k+body:0,per=b?1+Math.min(CROWD-1,DENS*Math.PI*b*b):1;return [per,b?`문 적 1 + 그 둘레 범위 물기 반경 ${n(b,0)}px ${n(per-1,1)}마리 = 한 입에 ${n(per,1)}마리 (원 가운데가 문 적이라 그 적은 늘 듦, 우두머리급 빠짐), 무는 거리 ${n((s.touch_radius||0)*k,0)}px${s.trail_slow_radius?`, 지나간 자리 느림 ×${s.trail_slow} ${s.trail_slow_time}초 (반경 ${n(s.trail_slow_radius*k,0)}px)`:""}`:"벌레 수가 상한 (여럿이면 갈라 물어 합은 같음)"]},
LightningSkill:(s,k)=>{const b=s.max_bolts+((R(s.charge_scaling)||{}).full_count_bonus||0),r=s.splash_radius*k+body,per=1+DENS*Math.PI*r*r,lm=s.last_radius_mult>1?s.last_radius_mult:1,rl=s.splash_radius*lm*k+body,pl=1+DENS*Math.PI*rl*rl;const lp=s.linger_pulses||0,lr=s.splash_radius*lm*(s.linger_radius_k??1)*k+body,lq=lp?lp*Math.max(Math.round(s.damage*(s.linger_hit_ratio??0.34)),1)/Math.max(s.damage,1)*Math.min(CROWD,1+DENS*Math.PI*lr*lr):0;return [Math.min(CROWD,(b-1)*per+pl)+lq,`벼락 ${b}개 (다 모음, 적에게 떨어짐) × 벼락마다 맞은 적 1 + 둘레 = ${n(per,1)}마리 (반경 ${n(r,0)}px)${lm>1?`, 끝 큰 벼락 ×${lm} 반경 ${n(rl,0)}px ${n(pl,1)}마리`:""}${lp?` + 끝 여운 ${lp}번 × 한 타 ${n(s.linger_hit_ratio)} 몫 × 반경 ${n(lr,0)}px 안 = 벼락 ${n(lq,1)}개 몫 (LightningSkill._linger)`:""}`]},
CounterSlashSkill:(s,k)=>{const r=s.radius*k+body;if(!(s.cone_deg>0))return fromArea(Math.PI*r*r,`원 반경 ${n(r,0)}px`);const deg=Math.min(360,s.cone_deg+2*8.6);return fromArea(Math.PI*r*r*deg/360,`앞 부채 ${s.cone_deg}°(+여유 0.15rad씩) 반경 ${n(r,0)}px, ${s.cuts}번 벰 (피해 합 그대로 나눔)`)},
ConstellationSkill:(s,k)=>{const r=s.splash_radius*s.core_radius_mult*k+body,nc=Math.min(CROWD,DENS*Math.PI*r*r)/2;return [(s.damage*s.core_damage_mult*nc+s.damage*s.max_stars)/s.damage,`별 ${s.max_stars}개 + 큰 별(반경 ${n(r,0)}px, ×${s.core_damage_mult}) ${n(nc,1)}마리 [추정: 겨눈 적 자리라 무리의 절반] — 별 하나 피해로 환산`]},
ThunderTrailSkill:(s,k)=>{const r=(s.gather_radius||0)*k;return r?fromArea(Math.PI*r*r,`길 둘레 ${n(r,0)}px 안 적을 끌어와 침 [추정: 중장·정예는 덜 끌림]`):strip(s,k)},
HaeilSkill:(s,k)=>{const L=Math.min(CLOUD,s.speed*s.lifetime),W=(s.wave_art_size||[0,56])[1]*((s.hit_body||[])[3]??1)*s.max_scale*k+2*body;return fromArea(L*W,`물결 ${n(L,0)}×${n(W,0)}px`)}};
const RADII=["radius","outer_radius","max_radius"];
function crowdOf(s,k){const sp=SHAPE[s._class];if(sp)return sp(s,k);const rk=RADII.find(x=>s[x]>0);
if(rk){const r=s[rk]*k+body;return fromArea(Math.PI*r*r,`원 반경 ${n(r,0)}px`)}
return s.width>0?strip(s,k):[1,"한 마리"]}
// 띠: 무리 원(반경 CLOUD) 안에 든 길이만 셈.
function strip(s,k){const L=Math.min(CLOUD,(s.length||s.min_length||200)*k),W=s.width*k+2*body;return fromArea(L*W,`띠 ${n(L,0)}×${n(W,0)}px (무리 원 안 길이)`)}
const AREA=["radius","outer_radius","max_radius","width","length","line_width","splash_radius","search_radius","glyph_hit_radius","bite_radius","gather_radius","reach","critter_size","fall_size","star_burst_radius","end_burst_radius"];
// 쓰는 간격: 1번이 4타(tap_combo)면 연타 한 바퀴 — 쿨 없는 마무리(combo_finisher_free)는 한 바퀴마다, 아니면 max(쿨×비율, 한 바퀴).
function every(h,slot,s,free){const k=R(h.kit)||{},a=R(h.attack)||{};
if(slot!=="tap"||!k.tap_combo)return [s.cooldown||0,s.cooldown?"쿨":"쿨 없음"];
const iv=a.use_melee===false?a.ranged_interval:a.melee_interval,g=a.step_gap_mults||[];let loop=0;for(let i=0;i<(k.combo_hits||3);i++)loop+=iv*(g[i]??1);
loop+=(k.finisher_after_strike||0)+Math.max(k.finisher_recover??0,0);const lt=`한 바퀴 ${n(loop)}초 = Σ(${a.use_melee===false?"쏘기":"평타"} 간격 ${iv}×타별 배율) + ${k.finisher_after_strike} + 마무리 ${k.finisher_recover}`;
if(free??k.combo_finisher_free)return [loop,`연타 끝마다 (쿨 없음). ${lt}`];const c=s.cooldown*(k.combo_finisher_cd_ratio??1);
return [Math.max(c,loop),`4타 뒤 쿨 ${s.cooldown}×${k.combo_finisher_cd_ratio} = ${n(c)}초 (${lt})`]}
function skillInfo(h,slot,free,stage){const k=R(h.kit)||{},s=R(k[slot]);if(!s)return null;const four=slot==="tap"&&k.tap_combo,auto=slot==="dash"&&k.dash_auto,m=four?(k.combo_finisher_mult??1):auto?(k.dash_auto_damage_mult??1):1;
const sp=SPEC[s._class];let one=null,fx="";if(sp){[one,fx]=sp(s,m)}else{one=rd(s.damage??s.damage_per_hit??0,m);fx="(이 종류는 식 없음: damage 값)"}
if(four)fx=`4타 ×${m}: `+fx;if(auto&&m!==1)fx=`내닫아 치기 ×${m}: `+fx;const G=growth(),gk=s.growth?G.size[stage??G.max_stage_by_mode[0]]:1;
const area=AREA.filter(x=>typeof s[x]=="number"&&s[x]>0).map(x=>[x,s[x]]);const [ev,evt]=every(h,slot,s,free);const [N,Nt]=crowdOf(s,gk);
const solo=one!=null&&ev>0?one/ev:null;
return {s,one,fx,area,ev,evt,N,Nt,gk,solo,crowd:solo!=null?solo*N:null,
stun:s.stun_time?`${s.stun_time}초${s.boss_stun_mult!=null&&s.boss_stun_mult!==1?` (우두머리 ×${s.boss_stun_mult})`:""}`:"",slow:s.slow_factor?`×${s.slow_factor}${s.slow_time?` ${s.slow_time}초`:""}`:"",
push:[s.knockback&&!Array.isArray(s.knockback)?`밀침 ${s.knockback}`:"",s.launch_px?`띄움 ${s.launch_px}`:"",s.final_push?`막타 밀침 ${s.final_push}`:"",s.whirl_pull?`끌어당김 ${s.whirl_pull}`:""].filter(Boolean).join(", ")}}
function cardsFor(h,slot){const out=[];for(const pool of [R(h.upgrade_pool),R(h.major_pool)]){for(const u of RL(pool&&pool.upgrades)){if(RL(u.mods).some(m=>m.target===slot))out.push(u.title+(pool===R(h.major_pool)?" ★":""))}}return out}
const MODES=["보통","어려움","지옥"];
// 전장(또는 아무 리소스) 아래에서 닿는 적 파일들 (다른 적을 거쳐 가지는 않음).
function stageEnemies(st){const found=new Set(),seen=new Set();(function walk(o,d){if(!o||d>8||typeof o!="object")return;if(o._ref){const p=o._ref;if(/\/data\/enemies\/[^/]+\.tres$/.test(p)){found.add(p);return}if(seen.has(p))return;seen.add(p);return walk(V.res[p],d+1)}
for(const v of Array.isArray(o)?o:Object.values(o))walk(v,d+1)})(st,0);return found}
// ── 칸 덧붙임 (메인 12-08 '관리 표가 본체'): 근거 등급 표시 · 영웅 사이 크게 벌어진 칸 · 18.2 후보 열.
// 근거 등급: 칸 이름 끝 표시. d = 데이터 값 (파일 그대로), m = 표 추정 (식·가정), b = 봇 실측 (evidence).
const GRADE_MARK={d:"",m:` <span class="k">[표 추정]</span>`,b:` <span class="k">[봇 실측]</span>`};
const txtOf=v=>{const t=Array.isArray(v)?v[0]:(typeof v=="number"?n(v):(v??""));return String(t).replace(/<br>/g," / ").replace(/<[^>]+>/g,"").trim()};
// 18.2 후보 판: 판 키가 c18.2- 로 시작하는 것 (make.sh로 뽑음). 빼 둔 것은 CAND_SKIP (교체 예정).
const CAND_SKIP={"c18.2-yimotion":"순신 4타·광개토 4타 모양 교체 예정 (12-08 사용자: 순신 퍼지는 물결 부채+한 발 베기, 광개토 뛰어올라 내려찍는 고리 — 만드는 중)"};
const candKeys=()=>((typeof S!=="undefined"&&S&&S.order)||[]).filter(k=>k.startsWith("c18.2-")&&!CAND_SKIP[k]);
// 후보마다 비교할 바탕 판 (그 가지가 갈라진 곳). 없으면 지금 보는 판. 바탕이 다른 판이면 18→18.1b 같은 남의 바뀜이 후보 몫으로 보이지 않게.
const CAND_DEF="v18.1b";// 후보 바탕 기본 = 18.1b (18.2가 나와 맨 끝 판이 바뀌어도 후보는 18.1b와 견줌)
const CAND_BASE={"c18.2-boltlong":"b18-boltbase","c18.2-boltwide":"b18-boltbase","c18.2-brace":"c18.2-herocc"};
const CAND_NOTE={"c18.2-boltlong":"18 바탕","c18.2-boltwide":"18 바탕","c18.2-brace":"영웅 제어 B 위"};
// 후보 열: 후보 판마다 같은 줄(keyOf)을 같은 칸 식으로 그 후보와 바탕 판에서 다시 계산해, 후보가 바탕에서 바꾼 칸만 "후보 · 칸 바탕→후보". 없는 줄은 건너뜀.
function candCol(cols,rowsOf,keyOf){const ks=candKeys(),cur=V,memo={},calcIn=k=>{if(memo[k])return memo[k];V=S.versions[k];const m={};try{for(const r of rowsOf())m[keyOf(r)]=cols.map(c=>{try{return txtOf(c[1](r))}catch(e){return "?"}})}catch(e){}V=cur;return memo[k]=m};
const curKey=Object.keys(S.versions).find(k=>S.versions[k]===cur);for(const k of ks){calcIn(k);calcIn(CAND_BASE[k]&&S.versions[CAND_BASE[k]]?CAND_BASE[k]:(S.versions[CAND_DEF]?CAND_DEF:curKey))}V=cur;
return [`18.2 후보 (바뀐 칸)<div class="k">${ks.map(k=>k.slice(6)+(CAND_NOTE[k]?` (${CAND_NOTE[k]})`:"")).join(" · ")||"후보 판 없음"}</div>`,r=>{const out=[];
for(const k of ks){const bk=CAND_BASE[k]&&S.versions[CAND_BASE[k]]?CAND_BASE[k]:(S.versions[CAND_DEF]?CAND_DEF:curKey),m=memo[k][keyOf(r)],b=memo[bk][keyOf(r)];if(!m||!b)continue;
cols.forEach((c,i)=>{if(i===cols.length-1&&/18.2 후보/.test(c[0]))return;if(m[i]!==b[i])out.push(`<b>${esc(k.slice(6))}</b> ${txtOf(c[0])}: ${esc(b[i]||"빈칸")} → ${esc(m[i]||"빈칸")}`)})}
return out.length?out.join("<br>"):`<span class="k">같음</span>`},{t:1}]}
// 영웅 사이 크게 벌어진 칸: 칸 opt.spread면 숫자의 최대÷최소 ≥ SPREAD일 때 최대·최소 칸에 색 (table). 축대로 일부러 다른 칸은 spread 없이 opt.axis로 칸 이름에 '축' 표시.
const SPREAD=1.6;
