extends Node
## 끝없는 싸움 (메인 12-28, player_panel.md 49절): 때마다의 처치·맞음, 무엇에 맞았나, 영웅의 피해가 어느 기술에서 나왔나.
## surv_sim.gd가 판마다 root에 붙인다. 읽기만 한다: 난수·게임 값을 안 건드린다.
## 기술 가르기: 적의 체력이 깎이는 순간의 호출 차례(get_stack)에서 가장 안쪽 영웅 기술 파일 이름. 평타 탄은 CastFreeze가 평타로 센 동안,
## 기술 탄은 그 탄을 세운 때의 파일 (맞은 적에 가장 가까운 기술 탄). 넘친 피해는 안 센다 (applied).

const MARKS := [60, 120, 180, 300, 480]

var marks := {}  ## 초 → [처치, 맞은 번수, 잃은 체력, 남은 체력 %]
var by := {}  ## 기술 파일 → 준 피해
var kills := {}  ## 기술 파일 → 쓰러뜨린 수
var took := {}  ## "적:공격:까닭" → [번수, 잃은 체력]
var hits: Array = []  ## [초, 잃은 체력, 적:공격:까닭]
var _seen := {}
var _shots := {}  ## 기술 탄 → 세운 파일
var _p: Player
var _hp := -1
var _n := 0
var _lost := 0


func _ready() -> void:
	process_physics_priority = -1000
	get_tree().node_added.connect(_on_node)


func _on_node(n: Node) -> void:
	if n is Projectile and not (n as Projectile).basic:
		_shots[n] = where(get_stack())


func _physics_process(_dt: float) -> void:
	var m := get_tree().current_scene
	if m == null or not ("player" in m) or m.player == null or m.state == null:
		return
	if _p != m.player:
		_p = m.player
		_hp = _p.health.current
	_took()
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e and e.health and not _seen.has(e.get_instance_id()):
			_seen[e.get_instance_id()] = true
			e.health.damaged.connect(_dealt.bind(e))
	for t: int in MARKS:
		if not marks.has(t) and m.state.elapsed >= t:
			marks[t] = [m.state.kills, _n, _lost, roundi(100.0 * _p.health.current / maxf(_p.health.max, 1.0))]


## 지난 틱에 잃은 체력 (맞은 까닭은 체력이 깎인 다음에 적히므로 다음 틱에 본다).
func _took() -> void:
	var now := _p.health.current
	if now < _hp:
		var src := MetaRef.valid(_p.hit_log.src) as Enemy if _p.hit_log else null
		var a := src.attack.data if src and src.attack else null
		var k := "%s:%s:%s" % [src.data.id if src and src.data else &"-", String(EnemyAttackData.Kind.find_key(a.kind)).to_lower() if a else "-", _p.hit_log.final_cause if _p.hit_log else &"-"]
		var row: Array = took.get_or_add(k, [0, 0])
		row[0] += 1
		row[1] += _hp - now
		_n += 1
		_lost += _hp - now
		hits.append([snappedf(get_tree().current_scene.state.elapsed, 0.1), _hp - now, k])
	_hp = now


func _dealt(_ent: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int, e: Enemy) -> void:
	var st := get_stack()
	var k := where(st)
	if shared(st):
		k = "skill:" + _skill_id()
	elif k == "projectile.gd":
		k = "basic_shot" if CastFreeze._basic > 0 else _shot_of(e)
	by[k] = int(by.get(k, 0)) + absi(applied)
	if is_instance_valid(e) and e.health.is_dead():
		kills[k] = int(kills.get(k, 0)) + 1


func _shot_of(e: Enemy) -> String:
	var best := INF
	var out := "shot"
	for n: Variant in _shots.keys():
		if not is_instance_valid(n):
			_shots.erase(n)
			continue
		var d := (n as Node2D).global_position.distance_to(e.global_position)
		if d < best:
			best = d
			out = _shots[n]
	return out


## 순수: 호출 차례 → 기술 파일 이름. 영웅 기술 파일이 있으면 가장 안쪽 것, 없으면 투사체·근접, 그것도 없으면 가장 안쪽 게임 파일.
static func where(stack: Array) -> String:
	var files: Array = stack.map(func(f: Dictionary) -> String: return String(f["source"]))
	for want: String in ["scripts/heroes/", "melee_strike.gd", "projectile.gd", "scripts/run/", "dash_direction.gd"]:
		for f: String in files:
			if f.contains(want):
				return f.get_file()
	for f: String in files:
		if f.contains("res://scripts/") and not f.get_file() in ["skill_context.gd", "health.gd"]:
			return f.get_file()
	return "none" if files.is_empty() else "other"


## 순수: 여러 기술이 함께 쓰는 파일(긁기·장판·도는 글자)에서 친 것인가 (영웅 파일이 호출 차례에 없다).
static func shared(stack: Array) -> bool:
	var ctx := false
	for f: Dictionary in stack:
		var src := String(f["source"])
		if src.contains("scripts/heroes/"):
			return false
		ctx = ctx or src.get_file() == "skill_context.gd"
	return ctx


## 지금 치고 있는 SkillContext의 기술 이름표. 한 번에 몇 ms라 shared일 때만.
static func _skill_id() -> String:
	for b in Engine.capture_script_backtraces(true):
		for i in b.get_frame_count():
			if b.get_frame_file(i).get_file() != "skill_context.gd":
				continue
			for m in b.get_member_variable_count(i):
				if b.get_member_variable_name(i, m) == &"skill":
					var d := b.get_member_variable_value(i, m) as SkillDef
					return String(d.id) if d else "none"
	return "unknown"


func line(tag: String) -> String:
	if is_instance_valid(_p):
		_took()  # 쓰러뜨린 마지막 한 방
	return "[vs-surv-dmg] %s: %s" % [tag, JSON.stringify({"marks": marks, "by": by, "kills": kills, "took": took, "hits": hits})]
