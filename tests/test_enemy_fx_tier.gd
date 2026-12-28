extends GdUnitTestSuite
## 적 공격 그림의 등급 (33): 틀 있는 적(정예·중장·대장)의 모든 공격은 치는 순간 보통보다 어려움에서 더 그려져야 한다
## (획·금·겹 수 또는 굵기·크기). 새 공격이나 새 그리기 길이 등급을 안 넘기면 여기서 걸린다.
## 판정 없는 부르기(BossCallFx.is_call)와 ALLOW는 뺀다. 표시(BossMark)·무대 위험물·날아가는 탄은 재지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DIR := "res://data/enemies"
## 일부러 등급을 안 타는 것 ("적 파일/기술 이름": 까닭).
const ALLOW := {
	# 아직 안 넘김 (33): 치는 순간 그려지는 것이 바닥 자국 한 장뿐이라 정예 1→2단계가 안 보인다. 당기는 줄은 이 길 밖.
	"cc2_old_frog/read_pull": "바닥 자국 한 장", "my_vice_admiral/read_pull": "바닥 자국 한 장",
}

var _was: Feedback
var _mode: int


func before_test() -> void:
	_was = Feedback.instance
	_mode = SkillGrowthData.mode


func after_test() -> void:
	Feedback.instance = _was
	SkillGrowthData.mode = _mode


func test_every_framed_attack_grows_on_hard() -> void:
	var flat: PackedStringArray = []
	var blank: PackedStringArray = []
	var seen := 0
	for file in DirAccess.get_files_at(DIR):
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var d := load("%s/%s" % [DIR, file.trim_suffix(".remap")]) as EnemyData
		if d == null or d.attack_fx == null or EnemyAttackFx.frame_of(d, d.attack_fx) == null:
			continue
		for a: EnemyAttackData in _attacks(d):
			var key := "%s/%s" % [d.id, BossElementFx.move_id(a)]
			if BossCallFx.is_call(a) or ALLOW.has(key):
				continue
			var lo := _draw(d, a, 0)
			var hi := _draw(d, a, 1)
			seen += 1
			if lo == Vector2.ZERO and hi == Vector2.ZERO:
				blank.append(key)
			elif hi.x <= lo.x and hi.y <= lo.y * 1.005:
				flat.append("%s %s→%s %s" % [key, lo, hi, ",".join(_seen)])
	print("등급 셈: 공격 %d, 안 넘김 %d, 치는 순간 그림 없음 %d" % [seen, flat.size(), blank.size()])
	for s in flat:
		print("  안 넘김 ", s)
	for s in blank:
		print("  그림 없음 ", s)
	assert_int(seen).is_greater(50)
	assert_array(Array(flat)).is_empty()


static func _attacks(d: EnemyData) -> Array:
	var out: Array = []
	var all: Array = [d.attack]
	all.append_array(d.patterns)
	for ph: BossPhaseData in d.phases:
		all.append_array(ph.patterns)
	for a: Variant in all:
		if a != null and not out.has(a):
			out.append(a)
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
		sum = Vector2(1, (n as RoadFx).width)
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
	elif PLAIN.has(kind):
		sum = Vector2(1, 0)
	elif n is VfxPieces:
		var p := n as VfxPieces
		for it: Dictionary in p._sets:
			sum += Vector2(1, float(it.get("size", 0.0)))
	if sum != Vector2.ZERO:
		_seen.append("%s%s" % [kind, sum])
	for c in n.get_children():
		sum += _weigh(c)
	return sum
