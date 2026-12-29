extends GdUnitTestSuite
## 적 공격 그림의 등급 (33): 틀 있는 적(정예·중장·대장)의 모든 공격은 치는 순간 보통보다 어려움에서 더 그려져야 한다
## (획·금·겹 수 또는 굵기·크기). 새 공격이나 새 그리기 길이 등급을 안 넘기면 여기서 걸린다.
## 정예·중장은 무대 원소를 빌려 그리므로 실제로 나오는 전장마다 그 무대를 입혀 잰다 (37, 손님 적 포함. 끝없는 싸움은 정예마다 제 전장 원소).
## 판정 없는 부르기(BossCallFx.is_call)와, 필살처럼 보통부터 끝 단계인 것은 뺀다. 표시(BossMark)·무대 위험물·날아가는 탄은 재지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DIR := "res://data/enemies"
const STAGES := "res://data/stages"

var _was: Feedback
var _mode: int
var _tier := 0  # 마지막으로 잰 등급


func before_test() -> void:
	_was = Feedback.instance
	_mode = SkillGrowthData.mode


func after_test() -> void:
	Feedback.instance = _was
	SkillGrowthData.mode = _mode
	EnemyFxSet.stage_now = null


func test_every_framed_attack_grows_on_hard() -> void:
	var flat: PackedStringArray = []
	var blank: PackedStringArray = []
	var seen := 0
	var top: PackedStringArray = []
	for row: Array in _cast():
		var d: EnemyData = row[0]
		if d.attack_fx == null or EnemyAttackFx.frame_of(d, d.attack_fx) == null:
			continue
		EnemyFxSet.stage_now = row[1]
		for a: EnemyAttackData in _attacks(d):
			var key := "%s@%s/%s" % [d.id, row[2], BossElementFx.move_id(a)]
			if BossCallFx.is_call(a):
				continue
			var lo := _draw(d, a, 0)
			var from := _tier
			var hi := _draw(d, a, 1)
			seen += 1
			if lo == Vector2.ZERO and hi == Vector2.ZERO:
				blank.append(key)
			elif from == _tier:  # 필살: 보통부터 끝 단계
				top.append(key)
			elif hi.x <= lo.x and hi.y <= lo.y * 1.005:
				flat.append("%s %s→%s %s" % [key, lo, hi, ",".join(_seen)])
	print("등급 셈: 공격 %d, 안 넘김 %d, 치는 순간 그림 없음 %d" % [seen, flat.size(), blank.size()])
	print("  보통부터 끝 단계: ", ", ".join(top))
	for s in flat:
		print("  안 넘김 ", s)
	for s in blank:
		print("  그림 없음 ", s)
	assert_int(seen).is_greater(50)
	assert_array(Array(flat)).is_empty()


## 누가 어느 무대에서 싸우나: [적 자료, 무대 원소, 전장]. 어느 전장에도 없는 적은 무대 없이.
func _cast() -> Array:
	var out: Array = []
	var seen := {}
	for file in DirAccess.get_files_at(STAGES):
		var res := load("%s/%s" % [STAGES, file.trim_suffix(".remap")])
		assert_object(res).override_failure_message("못 읽음: " + file).is_not_null()
		var st := res as StageTheme
		if st == null:  # 전장이 아닌 자료 (*_clarity)
			continue
		var paths: PackedStringArray = []
		for host in ["%s/%s" % [STAGES, file], "%s/guests/%s" % [STAGES, file]]:
			if ResourceLoader.exists(host):
				_foes(host, paths, 0)
		for p in paths:
			seen[p] = true
			var d := load(p) as EnemyData
			if d:
				out.append([d, st.element, st.id])
		if st.survival:
			for i in st.survival.elites.size():
				seen[st.survival.elites[i]] = true
				out.append([load(st.survival.elites[i]), load(st.survival.elite_elements[i]), st.id])
	for file in DirAccess.get_files_at(DIR):
		var p := "%s/%s" % [DIR, file.trim_suffix(".remap")]
		if p.ends_with(".tres") and not seen.has(p) and load(p) is EnemyData:
			out.append([load(p), null, "-"])
	return out


## path가 (진형·손님을 거쳐) 부르는 적 자료들.
static func _foes(path: String, out: PackedStringArray, deep: int) -> void:
	for x in ResourceLoader.get_dependencies(path):
		var p := x.get_slice("::", 2) if x.contains("::") else x
		if p.get_base_dir() == DIR:
			if not out.has(p):
				out.append(p)
		elif deep < 3 and p.ends_with(".tres") and (p.begins_with("res://data/formations/") or p.begins_with(STAGES)):
			_foes(p, out, deep + 1)


static func _attacks(d: EnemyData) -> Array:
	var out: Array = []
	var all: Array = [d.attack]
	all.append_array(d.patterns)
	for ph: BossPhaseData in d.phases:
		all.append_array(ph.patterns)
	for t in d.traits:
		all.append(t.get("habit_near_attack"))
		all.append(t.get("habit_far_attack"))
	var bf := d.boss_feel
	if bf:
		if bf.draw_pool:
			all.append_array(bf.draw_pool.skills)
		all.append_array([bf.frenzy_push, bf.frenzy_pull])
		if bf.frenzy_skill:
			all.append(bf.frenzy_skill.attack)
		if bf.big_beat:
			all.append(bf.big_beat.attack)
	for a: Variant in all:
		var q := a as EnemyAttackData
		while q != null and not out.has(q):
			out.append(q)
			q = q.follow_up
	return out


## 치는 순간 그려진 것: x = 수 (획·금·겹), y = 굵기·크기의 합.
func _draw(d: EnemyData, a: EnemyAttackData, mode: int) -> Vector2:
	_seen.clear()
	SkillGrowthData.mode = mode
	VfxRng.seed_for_test(7)
	var stage: Node2D = Node2D.new()
	add_child(stage)
	var fb: Feedback = Feedback.new()
	fb.fx = FxLayer.new()
	stage.add_child(fb.fx)
	stage.add_child(fb)
	Feedback.instance = fb
	var hero := Player.new()
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	stage.add_child(hero)
	hero.set_physics_process(false)
	hero.global_position = Vector2(0, 200)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	stage.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	e.target = hero
	e.attack.data = a
	e.attack.aim_dir = Vector2.DOWN
	e.attack.target_point = hero.global_position
	e.attack.windup_serial = 1
	e.attack.state = EnemyAttack.State.RECOVER
	e.attack.last_hit = true
	_tier = FxWeightData.tier_of(e, a)
	EnemyAttackFx.strike(e)
	var sum := _weigh(stage)
	Feedback.instance = _was
	stage.free()
	return sum


## 마지막으로 잰 그림의 마디 (안 넘김을 찾을 때).
static var _seen: PackedStringArray = []
## 굵기를 따로 안 재는 그림 마디: 있으면 하나로 센다.
const PLAIN := [&"FlowBurstFx", &"LassoSnareFx", &"PowderJarFx", &"IceSpikes", &"TrapSnapFx", &"BeeStream", &"BambooReapFx"]


static func _weigh(n: Node) -> Vector2:
	var sum := Vector2.ZERO
	var kind: StringName = (n.get_script() as Script).get_global_name() if n.get_script() else &""
	if n is ElementStrokeFx:
		var s := n as ElementStrokeFx
		sum = Vector2(1, s.width + s.hold_add * 100.0)
	elif n is BladeCutFx:
		sum = Vector2(1, (n as BladeCutFx).data.depth * (n as BladeCutFx)._w)
	elif n is PushStrokeFx:
		sum = Vector2(1, (n as PushStrokeFx).data.depth * (n as PushStrokeFx)._w)
	elif n is FlowRibbonFx:
		sum = Vector2(1, (n as FlowRibbonFx)._w)
	elif n is RoadFx:
		sum = Vector2((n as RoadFx).winds, (n as RoadFx).width * (n as RoadFx).bold)
	elif n is AxeSplitFx:
		var x := n as AxeSplitFx
		sum = Vector2(x._sides.size() + x._stones.size(), x.radius)
	elif n is BossHitFx:
		var b := n as BossHitFx
		for l in b.layers():
			sum += Vector2(l.live(), b.d.thick * l.live())
		sum += Vector2(b._puffs.size(), b.d.dust_size * b._puffs.size())
	elif n is VfxDecals:
		for it: Dictionary in (n as VfxDecals)._items:
			var v := it["data"] as SkillVfxData
			sum += Vector2(1 + (v.stack.layers.size() if v.stack else 0), float(it["size"]) + float(it["life"]) * 100.0)
		for it: Dictionary in (n as VfxDecals)._strips:
			sum += Vector2(1, float(it["w"]) + float(it["life"]) * 100.0)
	elif n is GroundHitFx:
		var g := n as GroundHitFx
		for i in g._n:
			if g._t[i] >= 0.0:
				sum += Vector2(1, g._size[i].x)
	elif PLAIN.has(kind):
		sum = Vector2(1, 0)
	elif n is VfxPieces:
		var p := n as VfxPieces
		for it: Dictionary in p._sets:
			var v := it.get("data") as SkillVfxData
			sum += Vector2(1 + (v.stack.layers.size() if v and v.stack else 0), float(it.get("size", 0.0)))
	if sum != Vector2.ZERO:
		_seen.append("%s%s" % [kind, sum])
	for c in n.get_children():
		sum += _weigh(c)
	return sum
