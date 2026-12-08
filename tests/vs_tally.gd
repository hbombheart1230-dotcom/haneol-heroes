class_name VsTally
extends RefCounted
## 게임·시뮬 견주기 칸 (시뮬 점검 2026-12-02, build/plan/sim_audit.md): 진짜 게임 판(tools/sim/game_autopilot.gd)과
## 시뮬 판(tests/test_game_vs_sim_sim.gd)이 같은 칸을 같은 식으로 센다. 읽기만 한다 (게임 코드·값은 그대로).
##   windups    적이 예고를 시작한 횟수 (잡몹·정예·우두머리 모두)
##   offscreen  그중 시작할 때 화면 밖이던 적의 예고 (봇은 화면 밖 예고도 보고 피한다 — 사람은 못 본다)
##   dashes     영웅 내닫기 시작 수
##   taken      받은 피해 합 (회복이 있어도 받은 만큼)
##   bog        영웅이 바닥 장판(GroundPatch: 개구리 늪·얼음·흙먼지) 안에 있던 초 (보스 세션 2026-12-02 '늪이 안 걸리는 듯')
##   walls      한때 서 있던 세운 것(움직이지 않는 적: 목책·덩굴 기둥·깃발 빼고)의 최대 수 (경복궁 목책 3→2쌍)

## 세로 폰(720×1280)에 보이는 세계 크기: 무대 camera_zoom 1.09 (data/stages/*.tres). 카메라 끝 묶음·부드러움은 뺀 근사.
const VIEW := Vector2(720.0, 1280.0) / 1.09
## 우두머리 물결 이름 (광폭 뒤는 "frenzy"로 따로 센다 — [vs-boss]는 둘 다).
const BOSS_WAVES := ["boss", "frenzy"]

var windups := 0
var offscreen := 0
var dashes := 0
var taken := 0
var _last := {}
var _was_dash := false
var _hp := -1
var bog := 0.0
var walls := 0
## 죽음 기록 (메인 2026-12-02 후속 ①: 같은 씨앗에서 게임·시뮬의 죽는 순간을 나란히): 맞을 때마다 [초, 물결, 피해, 까닭, 남은 체력, 친 적].
## 까닭 = Player.hit_log.last (attack·arrow·mark·lane·contact), 친 적 = 이번 틱에 공격을 끝낸(예고→회복) 가장 가까운 적의 id·종류.
var now := 0.0
var wave := ""
## 물결 이름 → 처음 보인 시각 (초). [vs-waves] 줄.
var wave_at := {}
var hits: Array = []
var _p: Player
var _strikers: Array = []
## 우두머리전 긴장감 (난이도 2026-12-04, 사용자 '보스 긴장감'): 우두머리 물결 동안 영웅을 겨눈 예고 수(threats, 봇이 맞을 것으로 보는 것 — SimDodge.sees),
## 그중 우두머리 것(boss_threats), 맞은 수·피해, 우두머리전 시작 체력과 가장 낮았던 체력(비율). [vs-boss] 줄.
var b_threats := 0
var b_boss_threats := 0
var b_hits := 0
## 맞을 때 내닫기 칸이 0이었던 수 (빠지고 치기형 짝, 메인 12-08).
var hits_nodash := 0
## 맞을 때 내닫기 칸이 1만 남았던 수 (Fold 기록의 0회/1회 남음과 맞대기, 메인 12-08).
var hits_one := 0
var hits_n := 0
## 우두머리 짧은 내닫기 수 (BossLeap — 빠져나오기·거리·회피 손잡이가 실제로 나왔는지).
var leaps := 0
var b_taken := 0
var b_start_hp := -1.0
var b_min_hp := 2.0
## 구간별 (메인·사용자 12-07 '물결마다 난이도'): 구간 이름(w1~w6·mid = 3물결 중간 셋이 살아 있는 동안·boss) → 시간·받은 피해·맞은 수·
## 그중 졸병(정예·우두머리 아닌 적)에게 맞은 수·구간 끝 체력 비율. [vs-seg] 줄. 읽기만.
var seg := {}
## 마지막으로 맞은 까닭 (boss·summon = 광폭이 부른 정예·elite·grunt·-): 죽은 판은 무엇에 쓰러졌나.
var last_by := "-"


static func on_screen(at: Vector2, center: Vector2) -> bool:
	return absf(at.x - center.x) <= VIEW.x * 0.5 and absf(at.y - center.y) <= VIEW.y * 0.5


## 한 틱: 살아 있는 적 목록과 영웅.
func tick(list: Array, p: Player) -> void:
	if p == null or not is_instance_valid(p):
		return
	if _p != p:
		_p = p
		p.hurt.connect(_on_hurt)
	now += 1.0 / 60.0
	if wave != "" and not wave_at.has(wave):
		wave_at[wave] = snappedf(now, 0.1)  # 물결이 처음 보인 시각 (물결별 시간, sim_parity_12-03)
	_strikers.clear()
	if _last.size() > 4000:
		_last.clear()
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null:
			continue
		if e.has_meta(BossLeap.META):
			var lp := MetaRef.live(e, BossLeap.META) as BossLeap
			if lp:
				leaps = maxi(leaps, lp.leaps)
		var st: int = e.attack.state
		if st == EnemyAttack.State.RECOVER and int(_last.get(e, -1)) == EnemyAttack.State.WINDUP:
			_strikers.append(e)
		if st == EnemyAttack.State.WINDUP and int(_last.get(e, -1)) != EnemyAttack.State.WINDUP:
			windups += 1
			if wave in BOSS_WAVES and SimDodge.sees(e.attack, p.global_position):
				b_threats += 1
				if e.data and e.data.is_boss:
					b_boss_threats += 1
			if not on_screen(e.global_position, p.global_position):
				offscreen += 1
		_last[e] = st
	var standing := 0
	for e: Enemy in list:
		if is_instance_valid(e) and e.data and e.data.move_speed <= 0.0 and not e.data.aura and not e.data.is_boss:
			standing += 1
	walls = maxi(walls, standing)
	for g in p.get_tree().get_nodes_in_group(GroundPatch.GROUP):
		var gp := g as GroundPatch
		if gp and not gp.is_queued_for_deletion() and gp.data and p.global_position.distance_to(gp.global_position) <= gp.data.radius:
			bog += 1.0 / 60.0
			break
	var d := p.is_dashing()
	if d and not _was_dash:
		dashes += 1
	_was_dash = d
	if wave != "":
		var g: Dictionary = _seg(wave)
		g["t"] = float(g["t"]) + 1.0 / 60.0
		g["end"] = float(p.health.current) / maxf(float(p.health.max), 1.0)
	var hp := p.health.current
	if _hp >= 0 and hp < _hp:
		taken += _hp - hp
		if wave in BOSS_WAVES:
			b_hits += 1
			b_taken += _hp - hp
	_hp = hp
	if wave in BOSS_WAVES:
		var ratio := float(hp) / maxf(float(p.health.max), 1.0)
		if b_start_hp < 0.0:
			b_start_hp = ratio
		b_min_hp = minf(b_min_hp, ratio)


## 맞음 하나 (Player.hurt). 공격 상태 갱신은 적 틱 안이라 이번 틱 앞 상태로 친 적을 찾는다 (가장 가까운 것).
func _on_hurt(amount: int) -> void:
	var who := "-"
	var best := INF
	var by: Enemy = null
	var pos := _p.global_position
	for e in _strikers + _p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.is_queued_for_deletion() or en.data == null:
			continue
		var d := en.global_position.distance_to(pos) + (0.0 if _strikers.has(en) else 1000.0)  # 이번 틱에 친 적을 먼저
		if d < best:
			best = d
			by = en
			who = "%s:%s" % [en.data.id, EnemyAttackData.Kind.find_key(en.attack.data.kind) if en.attack and en.attack.data else "-"]
	hits_n += 1
	if _p.dash and not _p.dash.can_consume():
		hits_nodash += 1
	elif _p.dash and _p.dash.charges == 1:
		hits_one += 1
	if wave != "":
		var g: Dictionary = _seg(wave)
		g["dmg"] = int(g["dmg"]) + amount
		g["hits"] = int(g["hits"]) + 1
		var src := _source(by)
		last_by = src
		g["grunt"] = int(g["grunt"]) + int(src == "grunt")
		if src == "summon":
			g["summon"] = int(g["summon"]) + 1
		elif src == "boss":
			g["boss_hits"] = int(g["boss_hits"]) + 1
	hits.append([snappedf(now, 0.1), wave, amount, String(_p.hit_log.last) if _p.hit_log else "?", _p.health.current, who])
	if hits.size() > 400:
		hits.pop_front()


## 죽음 줄: 마지막 n번 맞음 (죽지 않았으면 빈 줄).
func death_line(kind: String, stage: String, miss: float, s: int, n: int = 8) -> String:
	if _p == null or not is_instance_valid(_p) or not _p.is_dead():
		return ""
	var tail: PackedStringArray = []
	for h in hits.slice(maxi(hits.size() - n, 0)):
		tail.append("%.1fs %s -%d %s hp%d %s" % h)
	return "[vs-death] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, " | ".join(tail)]


## 물결별 맞음 (까닭별 피해 합): [vs-hits] 줄.
func hits_line(kind: String, stage: String, miss: float, s: int) -> String:
	var by := {}
	for h in hits:
		var k := "%s %s" % [h[1], h[3]]
		by[k] = int(by.get(k, 0)) + int(h[2])
	return "[vs-hits] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, str(by)]


## 우두머리전 한 줄: 겨눈 예고·그중 우두머리 것·맞은 수·피해·시작/최저 체력 비율. 우두머리까지 못 갔으면 빈 줄.
func boss_line(kind: String, stage: String, miss: float, s: int) -> String:
	if b_start_hp < 0.0:
		return ""
	return "[vs-boss] %s %s miss %d%% seed %d: threats %d, boss_threats %d, hits %d, taken %d, start_hp %.2f, min_hp %.2f" % [kind, stage,
		roundi(miss * 100.0), s, b_threats, b_boss_threats, b_hits, b_taken, b_start_hp, b_min_hp]


## 물결이 시작된 시각: [vs-waves] 줄 (게임·시뮬 같은 식).
func waves_line(kind: String, stage: String, miss: float, s: int) -> String:
	var parts: Array = []
	for k in wave_at:
		parts.append("%s %.1f" % [k, float(wave_at[k])])
	return "[vs-waves] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, ", ".join(parts)]


## 결과 한 줄 ([vs-game] / [vs-sim]): 같은 모양이라 tools/sim/vs_compare.py가 나란히 읽는다.
static func line(kind: String, stage: String, miss: float, s: int, r: Dictionary) -> String:
	return "[vs-%s] %s miss %d%% seed %d: %s total %.1f, boss_at %.1f, boss %.1f, hp %d/%d, taken %d, level %d, potions %d, hops %d, windups %d, offscreen %d, dashes %d, bog %.1f, walls %d, died %s" % [
		kind, stage, roundi(miss * 100.0), s, r.get("result", "?"), float(r.get("total", 0.0)), float(r.get("boss_at", -1.0)),
		float(r.get("boss", 0.0)), int(r.get("hp", 0)), int(r.get("max_hp", 0)), int(r.get("taken", 0)), int(r.get("level", 1)),
		int(r.get("potions", 0)), int(r.get("hops", 0)), int(r.get("windups", 0)), int(r.get("offscreen", 0)), int(r.get("dashes", 0)),
		float(r.get("bog", 0.0)), int(r.get("walls", 0)), str(r.get("died", ""))]


func write(r: Dictionary) -> void:
	r["windups"] = windups
	r["offscreen"] = offscreen
	r["dashes"] = dashes
	r["taken"] = taken
	r["bog"] = snappedf(bog, 0.1)
	r["walls"] = walls


func _seg(k: String) -> Dictionary:
	if not seg.has(k):
		seg[k] = {"t": 0.0, "dmg": 0, "hits": 0, "grunt": 0, "summon": 0, "boss_hits": 0, "end": 1.0}
	return seg[k]


## 친 적 종류: boss · summon (광폭이 부른 정예, BossFrenzyRoar.SUMMONED) · elite · grunt · - (못 찾음).
static func _source(en: Enemy) -> String:
	if en == null or not is_instance_valid(en) or en.data == null:
		return "-"
	if en.data.is_boss:
		return "boss"
	if en.has_meta(BossFrenzyRoar.SUMMONED):
		return "summon"
	return "elite" if en.data.is_elite else "grunt"


## 구간 줄: 구간마다 "이름 t초 dmg 피해 hits 맞음 grunt 졸병 end 끝체력 summon 부른 정예 boss 우두머리", 끝에 "last 마지막 맞은 까닭".
## 우두머리 구간은 boss(광폭 전)·frenzy(광폭 뒤, BossFrenzy.on부터)로 나눈다 (자동 플레이가 이름을 정함).
func seg_line(kind: String, stage: String, miss: float, s: int) -> String:
	var parts: Array = []
	for k in seg:
		var g: Dictionary = seg[k]
		parts.append("%s t%.1f dmg%d hits%d grunt%d end%.2f summon%d boss%d" % [k, float(g["t"]), int(g["dmg"]), int(g["hits"]), int(g["grunt"]),
			float(g["end"]), int(g["summon"]), int(g["boss_hits"])])
	return "[vs-seg] %s %s miss %d%% seed %d: %s | last %s" % [kind, stage, roundi(miss * 100.0), s, " | ".join(parts), last_by]


## 내닫기 줄: 맞은 수 · 그중 내닫기 칸 0일 때 (빠지고 치기형 짝).
func dash_line(kind: String, stage: String, miss: float, s: int) -> String:
	return "[vs-dash] %s %s miss %d%% seed %d: hits %d nodash %d one %d leaps %d" % [kind, stage, roundi(miss * 100.0), s, hits_n, hits_nodash, hits_one, leaps]
