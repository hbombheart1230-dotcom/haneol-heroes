// 비교 분석 5장: 기술 단계(0~4)와 패로 무엇이 얼마나 커지나. compare.html이 부른다 (calc.js, compare.html의 slotRow·heroes를 씀).
const STAGES=[0,1,2,3,4];
function dimOf(i){const a=i.area[0];if(!a)return i.s.max_scale?`물결 크기 ×${n(i.s.max_scale*i.gk,2)}`:"판정 크기 없음";const nmk={width:"폭",length:"길이",line_width:"선 폭",critter_size:"벌레 그림",splash_radius:"번짐",max_radius:"반경",bite_radius:"무는 반경",radius:"반경"}[a[0]]||a[0];return `${nmk} ${n(a[1]*i.gk,0)}`}
function stageTable(slot,label){const G=growth(),cap=G.max_stage_by_mode||[3,4,4];
const head=STAGES.map(k=>`<th>단계 ${k} <span class="k">×${G.size[k]}${k===cap[0]?" 보통 끝":""}${k===cap[1]?" 어려움·지옥 끝":""}</span></th>`).join("");
const body=heroes().map(h=>{const st=STAGES.map(k=>slotRow(h,slot,undefined,k));if(!st[0])return "";const r=(a,b)=>a&&b&&a.crowd>0?b.crowd/a.crowd:null;
const g13=r(st[1],st[3]),g34=r(st[3],st[4]);return `<tr><td class="t"><b>${esc(h.display_name)}</b> ${esc(nm(st[0].i.s))}${st[0].i.s.growth?"":` <span class="k">(성장 끔)</span>`}</td>`+
st.map(x=>`<td class="t">${esc(dimOf(x.i))}<br>${n(x.i.N,1)}마리 · <b>${n(x.crowd,0)}</b></td>`).join("")+
`<td class="${g13!=null&&g13<1.15?"w":""}">×${n(g13,2)}</td><td class="${g34!=null&&g34<1.05?"w":""}">×${n(g34,2)}</td></tr>`}).join("");
return `<h3>${label}</h3><div class="wrap"><table><thead><tr><th class="t">영웅·기술</th>${head}<th>1→3 무리</th><th>3→4 무리</th></tr></thead><tbody>${body}</tbody></table></div>`}
// 패: 그 칸 기술(또는 kit) 속성을 max_stacks만큼 고친 사본으로 3단계 값을 다시 계산 (run_build: Mul은 곱, Add는 더함, scale_with는 같은 비율로).
function withMods(h,mods,times){const kit=JSON.parse(JSON.stringify(R(h.kit)||{}));
for(let t=0;t<times;t++)for(const m of mods){const obj=m.target==="kit"?kit:R(kit[m.target]);if(!obj||typeof obj[m.property]!=="number")continue;
const before=obj[m.property];obj[m.property]=m.op==="Mul"?before*m.value:before+m.value;
if(m.scale_with&&typeof obj[m.scale_with]==="number")obj[m.scale_with]=obj[m.scale_with]*obj[m.property]/Math.max(before,1)}
return Object.assign({},h,{kit})}
function cardRows(h,slot){const out=[];for(const [pool,major] of [[R(h.upgrade_pool),false],[R(h.major_pool),true]])for(const u of RL(pool&&pool.upgrades)){
const mods=RL(u.mods).filter(m=>m.target===slot||(m.target==="kit"&&((slot==="charge"&&m.property==="full_charge_time")||(slot==="counter"&&m.property==="counter_window"))));
if(!mods.length)continue;const a=slotRow(h,slot,undefined,3),b=slotRow(withMods(h,mods,u.max_stacks||1),slot,undefined,3);out.push({u,major,mods,a,b})}return out}
function cardTable(slot,label){const rows=heroes().flatMap(h=>cardRows(h,slot).map(x=>Object.assign({h},x)));
return `<h3>${label} — 패 (3단계에서 그 패를 다 쌓았을 때)</h3>`+table([["영웅",x=>esc(x.h.display_name),{t:1}],["패",x=>`${esc(x.u.title)}${x.major?" ★":""}<div class="f">${esc(x.mods.map(m=>`${m.property} ${m.op==="Mul"?"×":"+"}${m.value}`).join(", "))} × ${x.u.max_stacks}장</div>`,{t:1}],
["한 번 피해",x=>`${n(x.a.i.one,1)} → ${n(x.b.i.one,1)}`],["맞는 수",x=>`${n(x.a.i.N,1)} → ${n(x.b.i.N,1)}`],["간격",x=>`${n(x.a.ev,2)} → ${n(x.b.ev,2)}`],
["무리 1초",x=>{const k=x.b.crowd/x.a.crowd;return Math.abs(k-1)<0.01?`<span class="k">그대로 — 이 계산 밖 (모양·시간·덤 효과)</span>`:`${n(x.a.crowd,0)} → <b>${n(x.b.crowd,0)}</b> (×${n(k,2)})`},{t:1}]],rows)}
function looksTable(){const G=growth();return `<h3>단계마다 보이는 모습 (모든 기술 같은 표)</h3>`+table([["단계",r=>r.k],["vfx_level부터",r=>(G.stage_from||[])[r.k]],["그 기술 패 문턱",r=>(G.card_gate||[])[r.k]?`${G.card_gate[r.k]}장`:"—"],["판정·그림 크기",r=>"×"+G.size[r.k]],["입자 수",r=>"×"+(G.count||[])[r.k]],["겹",r=>(G.layers||[])[r.k]],["금빛 고리",r=>r.k>=(G.ring_stage??2)?"예":""],["컷인",r=>r.k>=3?"예 (기본값 3)":""]],STAGES.map(k=>({k})))}
function growthSection(){return `<h2>4. 기술 단계별 성장</h2><p class="note">칸마다: 판정 크기(보통 끝 3단계 ×1.3까지, 어려움·지옥 4단계 ×1.45) · 맞는 적 수 · <b>무리 1초 피해</b>. 판정 크기를 받는 속성은 hit_props만 (radius·width·length·line_width·splash_radius·min/max_radius·min/max_scale·critter_size 등) — 피해·횟수·시간은 단계로 안 큼. 무리 원(22마리) 상한에 닿으면 더 커져도 맞는 수가 그대로.</p>`+
looksTable()+SLOTS.map(([k,l])=>stageTable(k,l)).join("")+GROWTH_NOTE+`<h2>5. 패로 커지는 것</h2><p class="note">3단계 기준, 그 패만 끝까지 쌓았을 때 (★ 큰 변형은 한 장). '이 계산 밖'은 소용돌이·감전 지대·여진·세 갈래처럼 이 표의 식(한 번 피해·맞는 수·간격)에 안 잡히는 덤 효과 — 없다는 뜻이 아님.</p>`+SLOTS.map(([k,l])=>cardTable(k,l)).join("")}
// 성장 분석 글 (2026-12-06 16.1로 쓰고 18 판에서 고침 — 숫자가 바뀌면 위 표가 정본).
const GROWTH_NOTE=`<h3>분석 — "3단계가 늘 같아 보인다"</h3><ul>
<li><b>모습은 정말 같다.</b> 단계 모습 표는 기술마다 따로가 아니라 하나: 3단계면 어느 기술이든 크기 ×1.3, 입자 ×2.2, 겹 2, 금빛 고리(2단계부터), 컷인. 그래서 '3단계가 됐다'는 신호가 열여섯 기술 모두 같은 꼴 — 사용자 체감과 맞음.</li>
<li><b>효과는 기술마다 크게 다르다 (1→3 무리 1초).</b> 둥근 판정 기술은 ×2.0 안팎 (해룡참·뇌진격·유성·발묵·매화·강화 반격), 벽력돌파 ×2.2·정음진 ×1.8 (글자 판정 glyph_hit_radius·끌기 반경 gather_radius도 hit_props라 같이 큼, 4dac00c8부터), 해시계 ×1.1·화폭 ×1.35·해일 ×1.4·성좌진 ×1.5는 무리 원(22마리) 상한에 먼저 닿아 덜 크고, <span class="w">풀벌레 ×1.3</span> (문 적 1 + 범위 물기 bite_radius 둘레) [이 페이지의 무리 모형으로 계산]. (12-06 첫 글의 '셋은 ×1'은 뽑기가 glyph·trail 이름 칸을 빼서 생긴 틀림 — 고침.)</li>
<li><b>보통 끝(3) ↔ 어려움·지옥 끝(4)은 거의 같다.</b> 크기 ×1.3→×1.45 (1.12배), 겹 2→2, 입자 2.2→2.6. 무리 1초도 최대 ×1.22이고, 반격 넷 중 둘·화폭·성좌진은 ×1 (이미 상한). 4단계가 '끝 모습'으로 따로 보이지 않음.</li>
<li><b>3단계는 그 기술 패 3장을 고른 뒤에만 열린다</b> — 그래서 3단계의 실제 차이는 단계가 아니라 고른 패에서 옴. 피해·횟수 패는 ×2~×4 (순신 겹물결 ×4 → 무리 145→580, 광개토 거듭 울림 ×2.5, 사임당 조임 ×1.75), 넓이 패는 ×1.2~×2.3, 기절·날림·기회·회복·★ 덤은 이 표에 안 잡힘. 단계의 ×1.3은 패 몫에 묻혀 '단계로 달라진 것'이 안 보임.</li>
<li><b>영웅 사이 성장 폭 차이</b>: 1번에서 순신·광개토는 단계(×2)와 패(×2.5~×4)가 다 크고, 세종 정음진도 단계 ×1.8·패 최대 ×1.9, 사임당 풀벌레만 단계 ×1.3·패 ×1.5~×2. 표의 무리 1초는 순신 수백 vs 사임당 수십이지만, 실제 판(사람 봇) 잡몹 피해 몫은 풀벌레 25%·해룡참 30%로 비슷 — 무리 칸은 빽빽한 떼 상한.</li></ul>
<h3>고칠 방향 (값이 아니라 방향)</h3><ul>
<li>3단계를 기술마다 <b>다른 모양의 한 수</b>로 (같은 ×1.3 + 같은 고리 대신): 예) 해룡참 둘째 물결 고리, 뇌진격 땅 갈라짐, 정음진 글자 수·고리 두 겹, 풀벌레 한 마리 더 — 화려함이 기술 개성을 따라가게.</li>
<li>풀벌레는 단계 판정(무는 거리·범위 물기·지나간 자리 느림)이 이미 있지만 반경이 작아 무리에선 거의 안 큼 — 크게 할 거면 <b>머무는 자리·시간</b> 쪽.</li>
<li>4단계(어려움·지옥 끝)에 <b>눈에 보이는 마지막 표시</b> (겹·입자만 조금 더가 아니라 새 요소), 아니면 3과 4를 하나로 합치는 것도 안.</li>
<li>무리 원 상한에 이미 닿는 반격·화폭은 단계가 넓이 대신 <b>시간</b>(묶음·느림·꽃 자리)으로 크게.</li></ul>`;
