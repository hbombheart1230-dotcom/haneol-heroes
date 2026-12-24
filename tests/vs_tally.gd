class_name VsTally
extends RefCounted
## 게임·시뮬 견주기 칸 (시뮬 점검 2026-12-02, build/plan/sim_audit.md): 진짜 게임 판(tools/sim/game_autopilot.gd)과
## 시뮬 판(tests/test_game_vs_sim_sim.gd)이 같은 칸을 같은 식으로 센다. 읽기만 한다 (게임 코드·값은 그대로).
##   windups    적이 예고를 시작한 횟수 (잡몹·정예·우두머리 모두)
##   offscreen  그중 시작할 때 화면 밖이던 적의 예고 (봇은 화면 밖 예고도 보고 피한다 — 사람은 못 본다)
##   dashes     영웅 내닫기 시작 수
##   taken      실제로 깎인 체력 합 (Health.damaged의 applied: 체력 17에 40을 맞으면 17) — 12-20 측정 수정
##   over       넘친 피해 합 (위 예에서 23: 쓰러지는 타의 남는 몫)   healed  회복된 체력 합 (Health.healed applied)
##   offscreen  예고 시작 때 카메라 화면 밖 (sim_human.visible과 같은 기준: 카메라 화면 가운데 ± spawner.view_half). 카메라·화면 크기가 없으면 -1 = 미측정
##   bog        영웅이 바닥 장판(GroundPatch: 개구리 늪·얼음·흙먼지) 안에 있던 초 (보스 세션 2026-12-02 '늪이 안 걸리는 듯')
##   walls      한때 서 있던 세운 것(움직이지 않는 적: 목책·덩굴 기둥·깃발 빼고)의 최대 수 (경복궁 목책 3→2쌍)

## 세로 폰(720×1280)에 보이는 세계 크기: 무대 camera_zoom 1.09 (data/stages/*.tres). 카메라 끝 묶음·부드러움은 뺀 근사.
const VIEW := Vector2(720.0, 1280.0) / 1.09

var windups := 0
var offscreen := 0
var dashes := 0
var taken := 0
var over := 0
var healed := 0
var heal_by := {}
var heals := VsHealLog.new()  # 회복 한 건마다 (출처·그때 체력)
## 화면 크기 출처 (EnemySpawner.view_half). 없거나 카메라가 없으면 offscreen은 미측정 (-1).
var spawner: EnemySpawner
var _unmeasured := 0
## 게임 시계 (경과 초를 돌려주는 Callable, 예: main.state.elapsed). 없으면 틱마다 1/60 (시뮬: 고정 DT, 시간 배율 없음).
var clock: Callable
var _wall0 := -1
var _last := {}
var _was_dash := false
var bog := 0.0
var walls := 0
## 죽음 기록 (메인 2026-12-02 후속 ①: 같은 씨앗에서 게임·시뮬의 죽는 순간을 나란히): 맞을 때마다
## [게임 경과 초, 물리 프레임, 판 시작부터 실제 ms(녹화 시각), 물결, 깎인 체력, 넘친 몫, 까닭, 남은 체력, 친 적] (12-20).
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
var b_taken := 0
var b_start_hp := -1.0
var b_min_hp := 2.0


static func on_screen(at: Vector2, center: Vector2) -> bool:
	return absf(at.x - center.x) <= VIEW.x * 0.5 and absf(at.y - center.y) <= VIEW.y * 0.5


## 한 틱: 살아 있는 적 목록과 영웅.
func tick(list: Array, p: Player) -> void:
	if p == null or not is_instance_valid(p):
		return
	if _p != p:
		_p = p
		p.health.damaged.connect(_on_damaged)  # 무거운 맞음(take)·가벼운 맞음(light) 모두 — applied = 실제로 깎인 몫
		p.health.healed.connect(_on_healed)
		heals.bind(p)
		_wall0 = Time.get_ticks_msec()
	now = float(clock.call()) if clock.is_valid() else now + 1.0 / 60.0
	if wave != "" and not wave_at.has(wave):
		wave_at[wave] = snappedf(now, 0.1)  # 물결이 처음 보인 시각 (물결별 시간, sim_parity_12-03)
	_strikers.clear()
	if _last.size() > 4000:
		_last.clear()
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null:
			continue
		var st: int = e.attack.state
		if st == EnemyAttack.State.RECOVER and int(_last.get(e, -1)) == EnemyAttack.State.WINDUP:
			_strikers.append(e)
		if st == EnemyAttack.State.WINDUP and int(_last.get(e, -1)) != EnemyAttack.State.WINDUP:
			windups += 1
			if wave == "boss" and SimDodge.sees(e.attack, p.global_position):
				b_threats += 1
				if e.data and e.data.is_boss:
					b_boss_threats += 1
			var vis := _visible(e, p)
			if vis < 0:
				_unmeasured += 1
			elif vis == 0:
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
	if wave == "boss":
		var ratio := float(p.health.current) / maxf(float(p.health.max), 1.0)
		if b_start_hp < 0.0:
			b_start_hp = ratio
		b_min_hp = minf(b_min_hp, ratio)


## 1 화면 안, 0 밖, -1 미측정 (카메라나 화면 크기가 없음). sim_human.visible과 같은 기준.
func _visible(e: Node2D, p: Player) -> int:
	var half := spawner.view_half() if spawner and spawner.is_inside_tree() else Vector2.INF
	var cam := p.get_viewport().get_camera_2d() if p.is_inside_tree() else null
	if half == Vector2.INF or cam == null:
		return -1
	var d := e.global_position - cam.get_screen_center_position()
	return 1 if absf(d.x) <= half.x and absf(d.y) <= half.y else 0


## 피해 하나를 센다: 들어온 피해 dealt 중 실제로 깎인 applied와 넘친 몫(반환). 체력 17에 40 → taken +17, over +23.
func record_damage(dealt: int, applied: int) -> int:
	var extra := maxi(dealt - applied, 0)
	taken += applied
	over += extra
	if wave == "boss":
		b_hits += 1
		b_taken += applied
	return extra


func _on_healed(_ent: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	healed += applied
	heal_by[wave] = int(heal_by.get(wave, 0)) + applied  # 물결별 회복 (12-24 메인)
	heals.note(now, wave, applied)


## 맞음 하나 (Health.damaged): applied = 실제로 깎인 몫, 넘친 몫 = 들어온 피해 − applied.
## 공격 상태 갱신은 적 틱 안이라 이번 틱 앞 상태로 친 적을 찾는다 (가장 가까운 것).
func _on_damaged(_ent: Node, _type: int, amount: int, inc: int, mult: float, applied: int) -> void:
	var extra := record_damage(roundi((amount + inc) * mult), applied)
	if _p == null or not is_instance_valid(_p):
		return
	var who := "-"
	var best := INF
	var pos := _p.global_position
	for e in _strikers + _p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.is_queued_for_deletion() or en.data == null:
			continue
		var d := en.global_position.distance_to(pos) + (0.0 if _strikers.has(en) else 1000.0)  # 이번 틱에 친 적을 먼저
		if d < best:
			best = d
			who = "%s:%s" % [en.data.id, EnemyAttackData.Kind.find_key(en.attack.data.kind) if en.attack and en.attack.data else "-"]
	hits.append([snappedf(now, 0.01), Engine.get_physics_frames(), Time.get_ticks_msec() - _wall0, wave, applied, extra,
		String(_p.hit_log.last) if _p.hit_log else "?", _p.health.current, who])
	if hits.size() > 400:
		hits.pop_front()


## 죽음 줄: 마지막 n번 맞음 (죽지 않았으면 빈 줄).
func death_line(kind: String, stage: String, miss: float, s: int, n: int = 8) -> String:
	if _p == null or not is_instance_valid(_p) or not _p.is_dead():
		return ""
	var tail: PackedStringArray = []
	for h in hits.slice(maxi(hits.size() - n, 0)):
		tail.append("%.2fs f%d %dms %s -%d+%d %s hp%d %s" % h)  # -깎인 몫+넘친 몫
	return "[vs-death] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, " | ".join(tail)]


## 물결별 맞음 (까닭별 피해 합): [vs-hits] 줄.
func hits_line(kind: String, stage: String, miss: float, s: int) -> String:
	var by := {}
	for h in hits:
		var k := "%s %s" % [h[3], h[6]]
		by[k] = int(by.get(k, 0)) + int(h[4])
	return "[vs-hits] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, str(by)]


## 우두머리전 한 줄: 겨눈 예고·그중 우두머리 것·맞은 수·피해·시작/최저 체력 비율. 우두머리까지 못 갔으면 빈 줄.
func boss_line(kind: String, stage: String, miss: float, s: int) -> String:
	if b_start_hp < 0.0:
		return ""
	return "[vs-boss] %s %s miss %d%% seed %d: threats %d, boss_threats %d, hits %d, taken %d, start_hp %.2f, min_hp %.2f" % [kind, stage,
		roundi(miss * 100.0), s, b_threats, b_boss_threats, b_hits, b_taken, b_start_hp, b_min_hp]


## 물결별 회복 합: [vs-heal] 줄 (물결을 깬 숨 고르기·경지 오름·탕약 모두 — 그 물결 이름이 걸려 있던 동안 채운 몫).
func heal_line(kind: String, stage: String, miss: float, s: int) -> String:
	return "[vs-heal] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, str(heal_by)]


## 물결이 시작된 시각: [vs-waves] 줄 (게임·시뮬 같은 식).
func waves_line(kind: String, stage: String, miss: float, s: int) -> String:
	var parts: Array = []
	for k in wave_at:
		parts.append("%s %.1f" % [k, float(wave_at[k])])
	return "[vs-waves] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, ", ".join(parts)]


## 결과 한 줄 ([vs-game] / [vs-sim]): 같은 모양이라 tools/sim/vs_compare.py가 나란히 읽는다.
static func line(kind: String, stage: String, miss: float, s: int, r: Dictionary) -> String:
	return "[vs-%s] %s miss %d%% seed %d: %s total %.1f, boss_at %.1f, boss %.1f, hp %d/%d, taken %d, level %d, potions %d, hops %d, windups %d, offscreen %d, dashes %d, bog %.1f, walls %d, died %s, over %d, healed %d%s" % [
		kind, stage, roundi(miss * 100.0), s, r.get("result", "?"), float(r.get("total", 0.0)), float(r.get("boss_at", -1.0)),
		float(r.get("boss", 0.0)), int(r.get("hp", 0)), int(r.get("max_hp", 0)), int(r.get("taken", 0)), int(r.get("level", 1)),
		int(r.get("potions", 0)), int(r.get("hops", 0)), int(r.get("windups", 0)), int(r.get("offscreen", 0)), int(r.get("dashes", 0)),
		float(r.get("bog", 0.0)), int(r.get("walls", 0)), str(r.get("died", "")), int(r.get("over", 0)), int(r.get("healed", 0)),
		meta(kind, miss, r)]


static var _build := ""


## 지금 받아 둔 코드의 커밋 (12-24): Actions의 GITHUB_SHA는 시험한 커밋이 아니라 워크플로를 돌린 main의 커밋이라, 전후가 같은 build로 적혔다.
## .git을 바로 읽는다 (떼어 낸 HEAD · 가지 이름 · 작업 폴더 따로). 못 읽으면 "?"를 붙여 GITHUB_SHA.
static func build_of(git: String) -> String:
	if _build == "":
		_build = read_head(git)
		if _build == "":
			_build = "?" + OS.get_environment("GITHUB_SHA")
	return _build


static func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path).strip_edges() if FileAccess.file_exists(path) else ""


static func read_head(git: String) -> String:
	var link := _text(git)
	var dir := link.trim_prefix("gitdir:").strip_edges() if link.begins_with("gitdir:") else git
	var head := _text(dir + "/HEAD")
	if not head.begins_with("ref:"):
		return head
	var ref := head.trim_prefix("ref:").strip_edges()
	var common := _text(dir + "/commondir")
	var root := dir if common == "" else dir.path_join(common).simplify_path()
	var sha := _text(root + "/" + ref)
	if sha != "":
		return sha
	for l in _text(root + "/packed-refs").split("\n"):
		if l.ends_with(" " + ref):
			return l.get_slice(" ", 0)
	return ""


## 줄 끝 조건 꼬리 (12-20 측정 수정): 같은 조건끼리만 묶도록 빌드·런·모드·난이도·원래 miss·사람 모델·화면·속도·시간 제한·카드 전략.
## 값이 없으면 '-' (vs_compare.py가 키로 쓴다). r["_meta"]가 있으면 그 값을 먼저.
static func meta(kind: String, miss: float, r: Dictionary) -> String:
	var m: Dictionary = r.get("_meta", {})
	var env := func(k: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else "-"
	return " | meta build=%s run=%s mode=%s diff=%s miss=%s human=%s view=%s speed=%s limit=%s cards=%s hand=%s" % [build_of("res://.git").left(12),
		env.call("GITHUB_RUN_ID"), m.get("mode", kind), m.get("diff", env.call("HH_AP_DIFFICULTY")), str(miss), m.get("human", env.call("HH_HUMAN")),
		m.get("view", "-"), m.get("speed", "-"), m.get("limit", "-"), m.get("cards", "first"), env.call("HH_BOT")]


func write(r: Dictionary) -> void:
	r["windups"] = windups
	r["offscreen"] = offscreen if _unmeasured == 0 else -1  # 한 번이라도 못 잰 예고가 있으면 미측정
	r["dashes"] = dashes
	r["taken"] = taken
	r["over"] = over
	r["healed"] = healed
	r["bog"] = snappedf(bog, 0.1)
	r["walls"] = walls


## 진짜 게임 판에 붙인다: 화면 기준(spawner)·게임 시계·조건 꼬리. meta = mode·diff·view·speed·limit (나머지는 env).
func attach_game(m: Node, r: Dictionary, meta: Dictionary) -> void:
	spawner = m.spawner
	clock = func() -> float: return m.state.elapsed if is_instance_valid(m) else now
	meta["cards"] = "first"
	r["_meta"] = meta
	r["cards"] = []


## 고르기 한 번: 고른 것<제시된 것들>. 까닭은 늘 같은 전략(첫 장) — 줄의 strategy 칸.
static func note_cards(r: Dictionary, offered: Array, picked: int) -> void:
	var ids: Array = offered.map(func(u: Resource) -> String: return String(u.get("id")))
	if not r.has("cards"):
		r["cards"] = []
	(r["cards"] as Array).append("%s<%s>" % [ids[picked] if picked < ids.size() else "?", "/".join(ids)])


static func cards_line(kind: String, stage: String, miss: float, s: int, r: Dictionary) -> String:
	return "[vs-cards] %s %s miss %d%% seed %d: strategy %s | %s" % [kind, stage, roundi(miss * 100.0), s,
		(r.get("_meta", {}) as Dictionary).get("cards", "first"), ", ".join(r.get("cards", []))]


## 결과 줄 뒤에 붙는 줄들 (게임 판): hits·waves·cards·kills·boss·death (빈 줄은 뺀다).
func report_lines(kind: String, stage: String, miss: float, s: int, r: Dictionary) -> String:
	var k60 := "[vs-kills] %s %s miss %d%% seed %d: k60 %d" % [kind, stage, roundi(miss * 100.0), s, int(r.get("kills60", -1))]
	var all := [hits_line(kind, stage, miss, s), heal_line(kind, stage, miss, s), heals.line(kind, stage, miss, s), waves_line(kind, stage, miss, s), cards_line(kind, stage, miss, s, r), k60,
		boss_line(kind, stage, miss, s), death_line(kind, stage, miss, s)]
	return "\n".join(all.filter(func(x: String) -> bool: return x != ""))
