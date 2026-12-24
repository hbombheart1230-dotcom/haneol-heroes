class_name WakiRelief
extends RefCounted
## 12-22 와키 군기 완화 후보 (제안용, 도구만 — 게임 코드·데이터 파일은 그대로, 메모리·살아 있는 우두머리만 바꿈).
## HH_AP_WAKI_RELIEF = 하나:
##   gapN    다시 꽂기 기다림을 N초로 (데이터 Boss_flag.reuse_after 40 대신 — 꽂은 뒤 used_at을 N−40만큼 미룸)
##   cap2    한 싸움에 꽂기 두 번까지 (두 번째 꽂기 뒤 used_at을 아주 먼 뒤로)
##   one     처음엔 셋, 다시 꽂을 때는 하나 (첫 꽂기 뒤 틀 flag_count 3 → 1)
##   floorX  막는 중에도 X% 는 들어감 (틀 guard_by_left 각 값을 max(값, X/100)으로)
## 판마다 RushAp.apply_if_asked가 reset, 우두머리가 나오면 RushAp._maybe가 on_boss. 꽂기마다 [waki-relief] 한 줄.

const BOSS_ID := &"waegun_commander"

static var _mode := ""
static var _boss: Enemy
static var _frame: BossFrameData
static var _orig_left := PackedFloat32Array()
static var _orig_count := -1
static var _seen := {}
static var _events := 0
static var _seed := 0
static var _tree: SceneTree


static func reset(tree: SceneTree, seed: int) -> void:
	_mode = OS.get_environment("HH_AP_WAKI_RELIEF")
	_seed = seed
	_boss = null
	_seen = {}
	_events = 0
	if _frame:  # 앞 판에서 바꾼 틀 되돌리기 (load 캐시라 다음 판에도 남는다)
		_frame.guard_by_left = _orig_left
		_frame.flag_count = _orig_count
		_frame = null
	if _mode != "" and _tree == null:
		_tree = tree
		tree.physics_frame.connect(_tick)


static func on_boss(e: Enemy) -> void:
	if _mode == "" or e == null or e.data == null or e.data.id != BOSS_ID:
		return
	_boss = e
	_frame = BossFrame.of(e)
	if _frame == null:
		return
	_orig_left = _frame.guard_by_left.duplicate()
	_orig_count = _frame.flag_count
	if _mode.begins_with("floor"):
		var lo := float(_mode.trim_prefix("floor")) / 100.0
		var out := PackedFloat32Array()
		for v in _orig_left:
			out.append(maxf(v, lo))
		_frame.guard_by_left = out
	print("[waki-relief] seed %d: mode %s on, guard_by_left %s flag_count %d" % [_seed, _mode, str(_frame.guard_by_left), _frame.flag_count])


static func _flag_key() -> Variant:
	for a in _boss.attack.patterns:
		var d := a as EnemyAttackData
		if d and d.spawn_on_strike != null:
			return BossPatternPicker.key_of(d)
	return "군기 꽂기"


static func _tick() -> void:
	if _boss == null or not is_instance_valid(_boss) or _boss.attack == null:
		return
	var fresh := 0
	for w: WeakRef in _boss.get_meta(BossFrame.PLANTS, []):
		var f := w.get_ref() as Object
		if f and not _seen.has(f.get_instance_id()):
			_seen[f.get_instance_id()] = true
			fresh += 1
	if fresh == 0:
		return
	_events += 1
	var a := _boss.attack
	var key: Variant = _flag_key()
	if _mode.begins_with("gap"):
		var base := 40.0
		for d in a.patterns:
			if d is EnemyAttackData and (d as EnemyAttackData).spawn_on_strike != null:
				base = (d as EnemyAttackData).reuse_after
		a.used_at[key] = a.age + float(_mode.trim_prefix("gap")) - base
	elif _mode == "cap2" and _events >= 2:
		a.used_at[key] = 1.0e12
	elif _mode == "one" and _frame:
		_frame.flag_count = 1
	print("[waki-relief] seed %d: plant %d +%d age %.1f" % [_seed, _events, fresh, a.age])
