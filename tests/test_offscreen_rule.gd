extends CardsV4Rig
## 화면 밖 규칙 (사용자 12-27), 네 영웅 × 네 기술 × (패 없음, 줄 가득 + 변형 둘):
## 화면 밖이라도 그림이 닿는 자리의 적은 맞고, 화면 안에 적이 없으면 화면 밖 적을 겨누지 않는다.

const AIMED_ONE := ["major_focus"]  ## 큰 벌레 하나가 고른 적만 문다
const HEROES :=["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]


func before_test() -> void:
	super()
	CardFree.cap_all = true


func after_test() -> void:
	CardFree.cap_all = false
	super()


## 패 없음 하나, 그리고 그 기술 줄을 다 채우고 변형 하나씩 (완성은 게임처럼 변형과 함께 얹힌다).
func _loadouts(h: HeroData, slot: StringName) -> Array:
	var full := {}
	for u: UpgradeDef in h.upgrade_pool.upgrades:
		if u.row != &"" and u.weight > 0.0 and u.mods[0].target == slot:
			full[u.id] = SkillRows.full()
	var out := [["패 없음", {}]]
	for u: UpgradeDef in h.upgrade_pool.upgrades + h.major_pool.upgrades:
		if u.side != &"" and u.form_of == slot:
			var cards := full.duplicate()
			cards[u.id] = 1
			out.append([String(u.id), cards])
	return out


## 카메라를 원점에 붙들어 둔다 (전장 끝에 막혀 영웅을 못 따라온 셈). 반환: 화면.
func _pin_camera() -> Rect2:
	var cam := Camera2D.new()
	player.add_child(cam)
	cam.top_level = true
	cam.global_position = Vector2.ZERO
	cam.make_current()
	cam.force_update_scroll()
	return CameraView.rect(get_viewport())


func _clear() -> void:
	for n in get_children():
		if n is Node2D:
			n.free()
	enemies = []
	SynergyState.reset()


## 영웅과 적 둘을 화면 오른쪽 끝에 세우고 쓴다. off = false면 카메라를 옮겨 셋 다 화면 안. 반환: 바깥쪽 적이 맞은 수.
func _edge_hits(h: HeroData, slot: StringName, cards: Dictionary, label: String, off: bool) -> int:
	var rb := _build(h, cards)
	var edge := _pin_camera().end.x
	player.facing = Vector2.RIGHT
	player.position = Vector2(edge - 110.0, 0)
	_foe(Vector2(edge - 40.0, 0), SOLDIER)
	var out := _foe(Vector2(edge + 25.0, 0), SOLDIER)
	if not off:
		var cam := get_viewport().get_camera_2d()
		cam.global_position = Vector2(400, 0)
		cam.force_update_scroll()
	assert_bool(StrongestFoe.seen(out)).override_failure_message(label + " 바깥쪽 적이 보이나").is_equal(not off)
	await _use(rb, slot, 3.0)
	var n := int(out.get_meta(&"n"))
	_clear()
	return n


func _case(hero: String, slot: StringName) -> void:
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	var loadouts := _loadouts(h, slot)
	assert_int(loadouts.size()).override_failure_message("%s %s 변형 둘" % [hero, slot]).is_equal(3)
	for row: Array in loadouts:
		var label := "%s %s %s" % [hero, slot, row[0]]
		# 1) 화면 끝을 걸친 자리: 화면 안이었다면 맞았을 적은 바로 밖이어도 맞는다. 같은 자리를 카메라만 옮겨 먼저 잰다.
		var seen_hits := await _edge_hits(h, slot, row[1], label, false)
		var off_hits := await _edge_hits(h, slot, row[1], label, true)
		if seen_hits == 0 or row[0] in AIMED_ONE:  # 그림이 그 자리까지 안 닿거나, 고른 하나만 무는 것 (겨누는 것은 보이는 적만)
			print("[offscreen] %s 견주지 않음 (안 %d, 밖 %d)" % [label, seen_hits, off_hits])
		else:
			assert_int(off_hits).override_failure_message(label + " 화면 밖 맞음").is_greater(0)
		# 2) 화면 안에 적이 없다: 그림이 닿지 않는 뒤쪽 먼 적을 겨누지도, 그리로 가지도 않는다
		var rb := _build(h, row[1])
		var view := _pin_camera()
		player.facing = Vector2.RIGHT
		var far := _foe(Vector2(view.position.x - 1200.0, 0), SOLDIER)
		await _use(rb, slot, 3.0)
		assert_int(int(far.get_meta(&"n"))).override_failure_message(label + " 먼 적").is_equal(0)
		assert_float(player.global_position.x).override_failure_message(label + " 먼 적 쪽으로 감").is_greater_equal(-1.0)
		_clear()


@warning_ignore("unused_parameter")
func test_yi(timeout := 600000) -> void:
	for slot: StringName in SLOTS:
		await _case(HEROES[0], slot)


@warning_ignore("unused_parameter")
func test_gwanggaeto(timeout := 600000) -> void:
	for slot: StringName in SLOTS:
		await _case(HEROES[1], slot)


@warning_ignore("unused_parameter")
func test_sejong(timeout := 600000) -> void:
	for slot: StringName in SLOTS:
		await _case(HEROES[2], slot)


@warning_ignore("unused_parameter")
func test_saimdang(timeout := 600000) -> void:
	for slot: StringName in SLOTS:
		await _case(HEROES[3], slot)
