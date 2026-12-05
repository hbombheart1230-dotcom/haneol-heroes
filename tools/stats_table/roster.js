// 적 배치표 (roster.html): 장 × 전장 물결 구성, 적 × 전장 매트릭스(장·시대 규칙), 난이도별로 켜지는 것. calc.js를 씀.
// 장 나눔과 적의 '본디 전장'은 아래 표 (전장 id·적 파일 이름 앞머리) — 새 전장이 생기면 여기에 한 줄.
const CHAPTERS=[[1,["hansan_1592","manchuria_395","gyeongbokgung_1433","chochungdo"]],[2,["myeongnyang_1597","yodong_402","tsushima_1419","chochungdo2_garden"]],[3,["noryang_1598","silla_relief_400","four_garrisons_1443","mukpodo_garden"]]];
const HOME_PREFIX=[["hansan_1592",["waegun_","hansan_"]],["manchuria_395",["archer","boss_general","chaser","elite_warrior","heavy","khitan_","manchuria_"]],["gyeongbokgung_1433",["jurchen_","gyeongbok_"]],
["chochungdo",["cc_"]],["myeongnyang_1597",["myeong_","myeongnyang_"]],["yodong_402",["yodong_"]],["tsushima_1419",["tsushima_"]],["chochungdo2_garden",["cc2_","chochungdo2_"]],
["noryang_1598",["noryang_"]],["silla_relief_400",["silla_"]],["four_garrisons_1443",["fg_","four_garrisons_"]],["mukpodo_garden",["mk_","mukpodo_"]]];
const chapOf=id=>{for(const [c,ids] of CHAPTERS)if(ids.includes(id))return c;return 0};
const stageById=id=>V.res[`res://data/stages/${id}.tres`];
const ownerOf=id=>{for(const h of heroes()){const i=RL((R(h.campaign)||{}).slots).findIndex(s=>s.id===id);if(i>=0)return {h,step:i}}return null};
const homeOf=p=>{const b=base(p);for(const [sid,pre] of HOME_PREFIX)if(pre.some(x=>b.startsWith(x)))return sid;return null};
// 전장 하나에서 적마다 몇 번 나오나 (물결 적·정예 무리·대형 member×count·똑똑함 대형은 따로·우두머리·부르기 대형).
function stageCounts(st){const c={},smart={},add=(m,p,k)=>{if(p)m[p]=(m[p]||0)+k};const ws=R(st.waves)||{};
RL(ws.waves).forEach(w=>{(w.enemies||[]).forEach(e=>add(c,e&&e._ref,1));(w.elite_group||[]).forEach(e=>add(c,e&&e._ref,1));
RL(w.formations).forEach(f=>add(c,f.member&&f.member._ref,f.count||1));RL(w.smarts_formations).forEach(f=>add(smart,f.member&&f.member._ref,f.count||1))});
const cf=R(ws.call_formation);if(cf)add(c,cf.member&&cf.member._ref,cf.count||1);[st.boss,st.elite].forEach(e=>add(c,e&&e._ref,1));
for(const p of stageEnemies(st))if(!c[p]&&!smart[p])c[p]=0;return {c,smart}}
const ename=p=>{const o=V.res[p]||{};return o.display_name||o.id||base(p)};
const tally=list=>{const c={};list.forEach(e=>{if(e&&e._ref)c[e._ref]=(c[e._ref]||0)+1});return Object.entries(c).map(([p,k])=>`${esc(ename(p))}×${k}`).join(", ")};
const fmt=f=>`${esc(ename(f.member&&f.member._ref))}×${f.count} <span class="k">${f.shape||""}</span>`;
// 규칙: 그 전장보다 뒤 장의 적이면 어긋남, 다른 영웅(시대) 줄의 적이면 확인.
// 사용자가 허용한 예외 (전장 id, 적 파일 앞머리, 까닭) — 표에선 '허용된 예외'로 보이고 어긋남 목록에서 빠진다.
const ALLOWED=[["tsushima_1419",["waegun_"],"허용된 예외: 대마도 한산 왜군 = 같은 '왜' (사용자 12-06)"],
["silla_relief_400",["tsushima_archer"],"허용된 예외: 신라 구원 부르기 대형 왜 궁수 빌림 (제 왜 궁수는 정예, 사용자 12-06)"]];
function ruleOf(p,sid){const b=base(p),ok=ALLOWED.find(([s,pre])=>s===sid&&pre.some(x=>b.startsWith(x)));if(ok)return {cls:"allow",why:ok[2]};
const home=homeOf(p);if(!home)return {cls:"",why:"본디 전장 모름"};const hc=chapOf(home),sc=chapOf(sid);const ho=ownerOf(home),so=ownerOf(sid);
if(home===sid)return {cls:"own",why:"제 전장"};if(hc>sc)return {cls:"bad",why:`${hc}장 적이 ${sc}장에`};
if(ho&&so&&ho.h.id!==so.h.id)return {cls:"warn",why:`다른 시대: ${ho.h.display_name} 줄(${stageById(home).title}) 적`};return {cls:"mix",why:`${hc}장 적 섞임`}}
function hz(z){const b=[z._class.replace("Data","")];if(z.hero_damage!=null)b.push(`영웅 피해 ${z.hero_damage}`);if(z.period)b.push(`${z.period}초마다`);if(z.burn_time)b.push(`불 ${z.burn_time}초`);if(z.slow_mult)b.push(`느림 ×${z.slow_mult}`);return b.join(" · ")}
function stageRow(sid){const st=stageById(sid);if(!st)return null;const ws=R(st.waves)||{},zs=RL(st.zones),own=ownerOf(sid),boss=R(st.boss),cf=R(ws.call_formation);
const hzs=[...RL(st.hazards),...zs.flatMap(z=>RL(z.hazards))];const hc={};hzs.forEach(z=>{const t=hz(z);hc[t]=(hc[t]||0)+1});
const mids=new Set();RL(ws.waves).forEach(w=>RL(w.elite_group).forEach(e=>mids.add(nm(e))));
return {sid,st,ws,own,boss,cf,mids:[...mids],hz:Object.entries(hc).map(([t,k])=>`${t}${k>1?` (구역 ${k}곳)`:""}`),bf:R((boss||{}).boss_feel)||{}}}
function overview(){let o="";for(const [c,ids] of CHAPTERS){const rows=ids.map(stageRow).filter(Boolean);
o+=`<h3>${c}장${c===1?" <span class=\"k\">(참고)</span>":""}</h3>`+table([["전장",r=>`<b>${esc(r.st.title)}</b> <span class="k">${esc(r.st.year_label)}</span>`,{t:1}],["영웅·칸",r=>r.own?`${r.own.h.display_name} ${r.own.step}`:"길에 없음"],
["물결",r=>RL(r.ws.waves).length],["동시",r=>`${r.ws.max_alive}${r.ws.alive_cap_add?`+${r.ws.alive_cap_add}`:""}`],["정예·중간 우두머리",r=>esc(r.mids.join(", ")),{t:1}],
["우두머리",r=>`${esc(nm(r.boss))} <span class="k">체력 ${(r.boss||{}).max_hp}, 단계 ${((r.boss||{}).phases||[]).length}</span>`,{t:1}],
["호위·부르기",r=>[r.cf?`${fmt(r.cf)} «${esc(r.ws.call_label||"")}» 체력 ${(r.ws.boss_call_hp||[]).map(x=>x*100+"%").join("/")}`:"",r.bf.max_minions?`부하 최대 ${r.bf.max_minions}${r.bf.summon_every?`, ${r.bf.summon_every}초마다`:""}`:""].filter(Boolean).join("<br>"),{t:1}],
["바닥 위험",r=>r.hz.map(t=>`<span class="chip">${esc(t)}</span>`).join(""),{t:1}]],rows)}return o}
function waveDetail(r){const L=V.res["res://data/difficulty/smarts_ladder.tres"]||{},step=r.own?r.own.step:0;
let o=`<details><summary>${esc(r.st.title)} — 물결별 구성 · 난이도별로 켜지는 것</summary>`+table([["물결",w=>w.i+1],["적 구성",w=>tally(w.enemies||[]),{t:1}],["처음·동시",w=>`${w.first_count} / ${w.max_alive||r.ws.max_alive}`],
["정예·중간 우두머리",w=>tally(w.elite_group||[])+(RL(w.elite_group).length?` <span class="k">(남은 ${w.elite_when_left}${w.elite_last?", 마지막":""})</span>`:""),{t:1}],
["대형",w=>RL(w.formations).map(fmt).join("<br>"),{t:1}],["어려움부터 대형 (s≥)",w=>RL(w.smarts_formations).map((f,k)=>`${fmt(f)} s≥${(w.smarts_formation_from||[])[k]??1}`).join("<br>"),{t:1}]],RL(r.ws.waves).map((w,i)=>Object.assign({i},w)));
const ens=[...stageEnemies(r.st)].map(p=>V.res[p]).filter(Boolean),tl=[...RL(r.st.grunt_traits),...ens.flatMap(e=>RL(e.traits))];
const dp=R(r.bf.draw_pool);
o+=table([["난이도",x=>x.m],["똑똑함 s",x=>x.s],["켜지는 대형",x=>RL(r.ws.waves).map((w,i)=>RL(w.smarts_formations).filter((f,k)=>((w.smarts_formation_from||[])[k]??1)<=x.s).map(f=>`물결${i+1} ${fmt(f)}`).join(", ")).filter(Boolean).join("<br>")||"—",{t:1}],
["켜지는 성질",x=>[...new Set(tl.filter(t=>!(t.hell_only&&x.l<2)&&t.min_level<=x.s).map(t=>(t.hell_only?"🔥":"")+(t.label||t.id)))].join(", ")||"—",{t:1}],
["우두머리 뽑기",x=>dp?(dp.draws_by_level||[])[Math.min(x.s,(dp.draws_by_level||[1]).length-1)]:"—"],["우두머리 단계 하나 더",x=>r.bf.extra_phase&&x.l>=r.bf.extra_phase_from?"예":""]],
MODES.map((m,l)=>({m,l,s:step+((L.difficulty_smarts||[0])[l]||0)})));return o+"</details>"}
function matrix(){const sids=CHAPTERS.flatMap(([,ids])=>ids).filter(stageById);const counts=Object.fromEntries(sids.map(s=>[s,stageCounts(stageById(s))]));
const all=new Set();sids.forEach(s=>{Object.keys(counts[s].c).forEach(p=>all.add(p));Object.keys(counts[s].smart).forEach(p=>all.add(p))});
const ens=[...all].filter(p=>V.res[p]&&V.res[p]._class==="EnemyData").sort((a,b)=>{const ha=homeOf(a),hb=homeOf(b);return (chapOf(ha)-chapOf(hb))||sids.indexOf(ha)-sids.indexOf(hb)||a.localeCompare(b)});
const bad=[];let h=`<div class="wrap"><table class="mx"><thead><tr><th class="t">적</th><th>본디</th>${sids.map(s=>`<th>${chapOf(s)}장<br>${esc(stageById(s).title)}</th>`).join("")}</tr></thead><tbody>`;
for(const p of ens){const home=homeOf(p),e=V.res[p];h+=`<tr><td class="t">${esc(ename(p))}${e.is_boss?" 👑":e.is_elite?" ◆":""}<div class="k">${base(p)}</div></td><td class="t">${home?`${chapOf(home)}장 ${esc(stageById(home).title)}`:"?"}</td>`;
for(const s of sids){const n1=counts[s].c[p],n2=counts[s].smart[p];if(n1==null&&n2==null){h+="<td></td>";continue}const rl=ruleOf(p,s);if(rl.cls==="bad"||rl.cls==="warn"||rl.cls==="allow")bad.push({p,s,rl});
h+=`<td class="${rl.cls}" title="${esc(rl.why)}">${n1?n1:n1===0?"•":""}${n2?`<span class="k">+${n2}</span>`:""}</td>`}h+="</tr>"}
h+="</tbody></table></div>";const list=bad.length?`<ul>${bad.map(b=>`<li class="${b.rl.cls==="bad"?"b":b.rl.cls==="allow"?"k":"w"}">${esc(stageById(b.s).title)} (${chapOf(b.s)}장): ${esc(ename(b.p))} — ${esc(b.rl.why)}</li>`).join("")}</ul>`:"<p>어긋난 칸 없음.</p>";
return {h,list,bad}}
// 우두머리 부르기 외침·대형이 시대와 맞나: 철포·조총은 1543년(전래) 전 전장에 있으면 어긋남, 부르는 대형 적은 위 규칙과 같게.
function callChecks(){const out=[];for(const [,ids] of CHAPTERS)for(const sid of ids){const r=stageRow(sid);if(!r||!r.cf)continue;const y=parseInt(r.st.year_label)||0,lab=r.ws.call_label||"";
if(/철포|조총/.test(lab)&&y&&y<1543)out.push({cls:"b",t:`${r.st.title} (${y}년): 우두머리 부르기 외침 «${lab}» — 철포·조총 전래(1543) 전`});
const p=r.cf.member&&r.cf.member._ref,rl=p?ruleOf(p,sid):null;if(rl&&(rl.cls==="bad"||rl.cls==="warn"||rl.cls==="allow"))out.push({cls:rl.cls==="bad"?"b":rl.cls==="allow"?"k":"w",t:`${r.st.title}: 부르는 대형 ${ename(p)}×${r.cf.count} — ${rl.why}`})}
return out}
