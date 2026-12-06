// 평가 정본 (메인 2026-12-07 "모아"): tools/stats_table/evidence/*.json 한 파일 = 한 칸 → bundle_evidence.py → evidence.json.
// 칸마다 근거 등급(사용자 체감 / 사람 데이터 / 사람 봇 / 표 추정)과 판·날짜를 붙여 보인다. 넣는 법: evidence/README.md.
let EV=[];
const EV_GRADE={user:["사용자 체감","g"],human:["사람 데이터","g"],bot:["사람 봇","w"],model:["표 추정","k"]};
const EV_STATUS={"처리됨":"g","진행 중":"w","남음":"b"};
const EV_ORDER=["체감","북극성","난이도","축","어긋난 칸","손맛","피해 몫","맞대기","고칠 것"];
const evBadge=(g,build,date)=>{const [l,c]=EV_GRADE[g]||[g||"?","k"];return `<span class="chip ${c}">${esc(l)}</span>${build?` <span class="k">${esc(build)}</span>`:""}${date?` <span class="k">${esc(date)}</span>`:""}`};
const evHero=id=>{const h=heroes().find(x=>x.id===id);return h?h.display_name:id};
function evTable(t){return `<div class="wrap"><table><thead><tr>${t.cols.map((c,i)=>`<th${i?"":` class="t"`}>${esc(c)}</th>`).join("")}</tr></thead><tbody>`+
t.rows.map(r=>`<tr>${r.map((c,i)=>`<td class="t">${i===0?esc(evHero(String(c))):esc(String(c))}</td>`).join("")}</tr>`).join("")+"</tbody></table></div>"}
function evCard(e){let o=`<div class="card" id="ev-${esc(e.id)}"><b>${esc(e.title)}</b> ${evBadge(e.grade,e.build,e.date)}`;
if(e.summary)o+=`<div><b class="b">${esc(e.summary)}</b></div>`;if(e.table)o+=evTable(e.table);
if(e.items)o+="<ul>"+e.items.map(it=>`<li>${it.status?`<span class="chip ${EV_STATUS[it.status]||""}">${esc(it.status)}</span> `:""}${esc(it.text)}${it.grade&&it.grade!==e.grade?` ${evBadge(it.grade)}`:""}</li>`).join("")+"</ul>";
if(e.notes)o+=`<p class="note">${esc(e.notes)}</p>`;o+=`<p class="note">${e.by?esc(e.by)+" · ":""}${e.source?"근거: "+esc(e.source)+" · ":""}파일 evidence/${esc(e.id)}.json</p></div>`;return o}
const evOf=sec=>EV.filter(e=>e.section===sec);
function evSection(sec){return evOf(sec).map(evCard).join("")}
// 정해지지 않은 절 이름의 칸도 버리지 않고 맨 끝에.
function evRest(){return EV.filter(e=>!EV_ORDER.includes(e.section)).map(evCard).join("")}
function evIndex(){return `<p class="note">근거 등급: ${Object.values(EV_GRADE).map(([l,c])=>`<span class="chip ${c}">${l}</span>`).join(" ")} (위가 셈: 사용자 체감 &gt; 사람 데이터 &gt; 사람 봇 &gt; 표 추정, build/plan/research_standards.md). 칸 ${EV.length}개.</p>`}
