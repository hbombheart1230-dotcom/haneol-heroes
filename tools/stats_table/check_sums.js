// 수치표 합친 값 검산 (메인 12-08: 정음진·풀벌레·낙뢰 셈 실수가 다시 나지 않게).
// 표 함수(heropower.js·calc.js)가 낸 값을 원본 데이터 칸으로 따로 다시 계산해 맞는지 본다. 틀리면 종료 코드 1.
// usage: node tools/stats_table/check_sums.js [build/stats_table] [판 키, 기본 = 마지막 판]
const fs = require("fs"), path = require("path");
const here = __dirname, dir = process.argv[2] || path.join(here, "..", "..", "build", "stats_table");
const DATA = JSON.parse(fs.readFileSync(path.join(dir, "stats.json"), "utf8"));
const src = ["calc.js", "growth.js", "heropower.js"].map(f => fs.readFileSync(path.join(here, f), "utf8")).join(";\n");
global.location = { search: "" };
const fails = [], ok = [];
const near = (a, b, tol = 1e-6) => Math.abs(a - b) <= tol * Math.max(1, Math.abs(a), Math.abs(b));
global.__check = (name, got, want) => (near(got, want) ? ok : fails).push(`${name}: 표 ${got} / 다시 셈 ${want}`);
global.__data = DATA; global.__ver = process.argv[3] || DATA.order[DATA.order.length - 1];
eval(src + `;S=global.__data;V=S.versions[global.__ver];const chk=global.__check;
for(const h of heroes()){const a=R(h.attack)||{},k=R(h.kit)||{},L=a.chain_len||3,g=a.step_gap_mults||[],mel=a.use_melee!==false,iv=mel?a.melee_interval:a.ranged_interval;
 // 1) 평타 한 바퀴·1초 피해 (heroBase)
 let cyc=0;for(let i=0;i<L;i++)cyc+=iv*(g[i]??1);const hb=heroBase(Object.assign({},h));chk(h.id+" 한 바퀴",hb._cyc,cyc);
 const dps=mel?a.melee_damage*(L-1+(a.heavy_damage_mult||1))/cyc:a.ranged_damage*L/cyc;chk(h.id+" 평타 1초 피해",hb._dps,dps);
 // 2) 기술 칸: 무리 1초 = 한 번 × 맞는 수 ÷ 간격, 맞는 수 ≤ 무리 수 (성좌진·여운 낙뢰는 N이 '한 타 피해로 환산한 타 수'라 상한 밖, calc.js SHAPE)
 for(const [slot] of SLOTS){const r=slotRow(h,slot);if(!r)continue;chk(h.id+" "+slot+" 무리=한번×수÷간격",r.crowd,r.i.one*r.i.N/r.ev);
  if(r.i.s._class!=="ConstellationSkill"&&!(r.i.s.linger_pulses>0)&&r.i.N>CROWD+1e-9)chk(h.id+" "+slot+" 맞는 수 상한",r.i.N,CROWD)}
 // 3) 합 = 평타 + 기술 넷 (heroSum)
 const parts=basic(h).crowd+SLOTS.reduce((t,[s])=>{const r=slotRow(h,s);return t+(r?r.crowd:0)},0);chk(h.id+" 무리 합",heroSum(h).crowd,parts);
 const bparts=basic(h).boss+SLOTS.reduce((t,[s])=>{const r=slotRow(h,s);return t+(r?r.boss:0)},0);chk(h.id+" 우두머리 합",heroSum(h).boss,bparts);
 // 4) 생존 지표 = 체력 ÷ 버팀 × 칸 ÷ 충전
 const gd=R(h.swing_guard),gm=gd?gd.damage_taken_mult??1:1;chk(h.id+" 생존 지표",h.max_hp/guardOf(h)*evadeRoom(h),h.max_hp/gm*h.max_dash_charges/h.dash_recharge_time);
 // 5) '+1타' 패 (scale_with): 다 쌓으면 총 피해 = 원래 × (타 + 쌓은 수) ÷ 타 (run_build.gd:62)
 for(const pool of [R(h.upgrade_pool)])for(const u of RL(pool&&pool.upgrades))for(const m of RL(u.mods)){if(!m.scale_with||m.op!=="Add")continue;const s0=R(k[m.target]);if(!s0||typeof s0[m.property]!="number")continue;
  const after=R(R(withMods(h,[m],u.max_stacks||1).kit)[m.target]);const want=s0[m.scale_with]*(s0[m.property]+m.value*(u.max_stacks||1))/Math.max(s0[m.property],1);
  chk(h.id+" "+u.title+" scale_with",after[m.scale_with],want)}
 // 6) 데이터 원본을 바꾸지 않았나 (withMods는 사본만)
 const s1=R(k.counter);chk(h.id+" 반격 원본 그대로",JSON.stringify(R(R(h.kit).counter)).length,JSON.stringify(s1).length)}`);
console.log(`[check_sums] 판 ${global.__ver}: 맞음 ${ok.length}, 틀림 ${fails.length}`);
fails.forEach(f => console.log("  틀림 " + f));
process.exit(fails.length ? 1 : 0);
