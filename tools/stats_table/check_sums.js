// 수치표 합친 값 검산 (메인 12-08: 정음진·풀벌레·낙뢰 셈 실수가 다시 나지 않게).
// 표 함수(heropower.js·calc.js)가 낸 값을 원본 데이터 칸으로 따로 다시 계산해 맞는지 본다. 틀리면 종료 코드 1.
// usage: node tools/stats_table/check_sums.js [build/stats_table] [판 키, 기본 = 마지막 판]
const fs = require("fs"), path = require("path");
const here = __dirname, dir = process.argv[2] || path.join(here, "..", "..", "build", "stats_table");
const DATA = JSON.parse(fs.readFileSync(path.join(dir, "stats.json"), "utf8"));
const src = ["calc.js", "growth.js", "heropower.js", "stages.js"].map(f => fs.readFileSync(path.join(here, f), "utf8")).join(";\n");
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
 const s1=R(k.counter);chk(h.id+" 반격 원본 그대로",JSON.stringify(R(R(h.kit).counter)).length,JSON.stringify(s1).length);
 // 7) 기술 나란히 (단계 사본, extract staged = 게임 scaled_def): 판정 크기 = 원본 × 단계 크기, 2단계(×1) 칸 = 기존 표 값 (크기 두 번 곱하지 않음)
 const G=growth();for(const [slot] of SLOTS){const d=stagedDefs(h,slot),s0=R(k[slot]);if(!d||!s0||!s0.growth)continue;
  for(const st of STAGES){for(const p of (G.hit_props||[]))if(typeof s0[p]==="number"&&s0[p]>0&&d[st]&&typeof d[st][p]==="number")chk(h.id+" "+slot+" "+st+"단계 "+p,d[st][p],s0[p]*G.size[st])}
  const c2=stageCell(h,slot,2),r2=slotRow(h,slot,undefined,2);if(c2&&r2){chk(h.id+" "+slot+" 2단계 한 번",c2.one,r2.i.one);chk(h.id+" "+slot+" 2단계 무리",c2.crowd,r2.crowd)}}
 // 8) 기 모으기 칸: 가득(3칸) = 기술 최대값, 칸이 오를수록 피해 합이 줄지 않음
 const dc=stagedDefs(h,"charge");if(dc)for(const st of STAGES){const s=dc[st],cs=csOf(s),v=[1,2,3].map(i=>chargeAt(h,st,i/3));if(!v[2])continue;
  if(s._class==="LightningSkill")chk(h.id+" "+st+"단계 가득 벼락 수",+v[2].max.match(/[0-9]+/)[0],s.max_bolts+(cs.full_count_bonus||0));
  if(s._class==="ConstellationSkill")chk(h.id+" "+st+"단계 가득 별 수",+v[2].max.match(/[0-9]+/)[0],s.max_stars);
  if(s._class==="HaeilSkill")chk(h.id+" "+st+"단계 가득 피해 합",v[2].sum,Math.round(s.max_damage*(cs.full_bonus??1))*(1+(s.extra_waves||0)));
  if(s._class==="CanvasSkill")chk(h.id+" "+st+"단계 가득 반경",+v[2].range.match(/[0-9.]+/)[0],Math.round(s.max_radius));
  chk(h.id+" "+st+"단계 한 대상 ≤ 피해 합",v.every(x=>x.one<=x.sum)?1:0,1);
  chk(h.id+" "+st+"단계 칸마다 늘어남",(v[0].sum<=v[1].sum&&v[1].sum<=v[2].sum)?1:0,1)}}`);
console.log(`[check_sums] 판 ${global.__ver}: 맞음 ${ok.length}, 틀림 ${fails.length}`);
fails.forEach(f => console.log("  틀림 " + f));
process.exit(fails.length ? 1 : 0);
