extends PilsalWindowRig
## 적장 사냥의 싸움 (사용자 12-24): 졸병은 어느 길로도 안 나오고, 열두 대장 모두 필살 없이 평소 공격만으로 싸운다.
## 대장은 게임 길 (BossStaging·BossBigBeat)로 세운다. 걷는 터는 벌판 것.

const FIELD := "res://data/stages/survival_field.tres"
const GRUNT := "res://data/enemies/waegun_soldier.tres"


func after_test() -> void:
	FoeHunt.stop()
	super.after_test()


func _foes(b: Enemy) -> Array:
	return sp.get_children().filter(func(n: Node) -> bool: return n is Enemy and n != b and not n.is_queued_for_deletion())


func _grunts(b: Enemy) -> PackedStringArray:
	var out := PackedStringArray()
	for e: Enemy in _foes(b):
		if FoeHuntOnly.grunt(e.data):
			out.append(String(e.data.id))
	return out


## 사냥 중: 졸병은 만들기도 예고도 안 되고, 적장이 세우는 물건과 정예는 된다. 사냥이 아니면 그대로.
func test_grunts_cannot_be_spawned_while_hunting() -> void:
	var b := _open(load("res://data/enemies/waegun_commander.tres"), false, false)
	var grunt: EnemyData = load(GRUNT)
	assert_object(sp.spawn_at(grunt, Vector2(300, 0))).is_not_null()  # 보통 판
	FoeHunt._active = true
	assert_bool(FoeHuntOnly.blocked(grunt)).is_true()
	assert_object(sp.spawn_at(grunt, Vector2(300, 0))).is_null()
	var before := sp._warnings
	sp.warn_spawn(grunt, Vector2(300, 0))
	assert_int(sp._warnings).is_equal(before)  # 예고 자리도 없다
	assert_object(sp.spawn_at(load("res://data/enemies/waegun_flag.tres"), Vector2(300, 0))).is_not_null()
	assert_object(sp.spawn_at(load("res://data/enemies/my_vice_admiral.tres"), Vector2(300, 0))).is_not_null()
	assert_array(FoeHuntOnly.kept([grunt, load("res://data/enemies/my_vice_admiral.tres")])).has_size(1)
	assert_int(_grunts(b).size()).is_equal(1)  # 사냥 전에 만든 하나뿐
	_drop()


## 주기 부르기: 부를 것이 졸병뿐이면 외침 박자 없이 바로 공격 (빈 목록), 정예·중장은 그대로 부른다.
func test_summon_lists_lose_their_grunts() -> void:
	var seen := 0
	for d in _bosses():
		var b := _open(d, false, false)
		var all := BossStaging.rhythm_list(b)
		FoeHunt._active = true
		var left := BossStaging.rhythm_list(b)
		for e in left:
			assert_bool(FoeHuntOnly.grunt(e)).override_failure_message(String(d.id)).is_false()
		assert_int(left.size()).is_equal(all.filter(func(e: Variant) -> bool: return not FoeHuntOnly.grunt(e)).size())
		seen += all.size() - left.size()
		FoeHunt._active = false
		_drop()
	assert_int(seen).is_greater(0)


## 열두 대장: 사냥에서는 필살이 통째로 없다 (사용자 12-24 "필살 답은 없애고 싸움만") — 큰 박자가 안 붙고, 싸우다 체력이 깎여
## (단계·광폭)도 답 창이 안 열리고 졸병도 없다. 대장은 게임 길 (StageApply.boss_kit 끝의 FoeHuntBody)로 차린다.
func test_no_boss_uses_a_pilsal_while_hunting() -> void:
	var bad := PackedStringArray()
	for d in _bosses():
		FoeHunt._active = true
		var b := _open(FoeHuntBody.fit(d, FoeHunt.data()), false, false)
		if BossBigBeat.of(b) != null:
			bad.append("%s 큰 박자가 붙음" % d.id)
		for frac: float in [0.6, 0.3, 0.1]:
			_hurt_to(b, frac)
			_step(b, 240)
			if BossBigBeat.active(b) or BossPilsalAnswer.answering(b) or PilsalCounterAnswer.on(b):
				bad.append("%s 필살 %.1f" % [d.id, frac])
		for id in _grunts(b):
			bad.append("%s 졸병 %s" % [d.id, id])
		_drop()
		FoeHunt._active = false
	assert_int(_bosses().size()).is_greater_equal(11)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()
