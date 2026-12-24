extends PilsalWindowRig
## 적장 사냥의 싸움 (사용자 12-24): 졸병은 어느 길로도 안 나오고, 열두 대장의 필살 답이 공통 벌판에서 졸병 없이 열리고 풀린다.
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


## 열두 대장: 벌판에서 졸병 없이 큰 필살의 답 창이 열리고, 답에 쓰는 물건 (도장·통·사슬)이 벌판 안에 서고,
## 풀고 난 뒤 (기꺾) · 체력이 깎인 뒤 (단계·광폭 부르기)에도 졸병이 하나도 없다.
func test_every_boss_answer_works_on_the_field_without_grunts() -> void:
	var field: StageTheme = load(FIELD)
	var box := Rect2()
	for p in field.walk_area:
		box = Rect2(p, Vector2.ZERO) if box == Rect2() else box.expand(p)
	var bad := PackedStringArray()
	var opened := 0
	var things := {}
	for d in _bosses():
		FoeHunt._active = true
		var b := _open(d, false, false)
		sp.walk_area = field.walk_area
		var flag := sp.spawn_at(load("res://data/enemies/waegun_flag.tres"), Vector2(200, 0))  # 와키 필살은 제가 꽂은 군기가 서 있어야
		flag.set_physics_process(false)
		b.set_meta(BossFrame.PLANTS, [weakref(flag)])
		var ad := BossPilsalAnswer.data_of(b)
		if ad and not ad.big_first:
			_lent = ad
			ad.big_first = true
		_arm(b)
		if not _waiting(b):
			bad.append("%s 답 창이 안 열림" % d.id)
		else:
			opened += 1
		for e: Enemy in _foes(b):
			if e != flag:
				things[d.id] = int(things.get(d.id, 0)) + 1
			if not box.grow(8.0).has_point(e.global_position):
				bad.append("%s %s 벌판 밖 %s" % [d.id, e.data.id, e.global_position])
		_solve(b)
		_step(b, 90)
		_hurt_to(b, 0.3)
		_step(b, 240)
		for id in _grunts(b):
			bad.append("%s 졸병 %s" % [d.id, id])
		_drop()
		FoeHunt._active = false
	assert_int(opened).is_equal(_bosses().size())
	assert_int(opened).is_greater_equal(11)
	for id: StringName in [&"yodong_murongxi", &"tsushima_pirate_chief"]:  # 도장 · 화약통 (구루시마 사슬은 갈고리가 물린 뒤에 선다)
		assert_int(int(things.get(id, 0))).override_failure_message("%s 답 물건이 안 섬" % id).is_greater(0)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()
