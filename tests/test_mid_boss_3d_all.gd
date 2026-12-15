extends GdUnitTestSuite
## 중장 전부 실시간 3D (사용자 12-13 "중간 = 3D", 12-15 메인: 한산 셋만 되어 있던 것을 나머지 전장까지).
## 정예와 같은 길: 굽기 작업 live3d_id + pack_model, 같은 모델이면 설정 사본. 공격(돌진 말고)은 3D 휘두름 l1_attack,
## 화면 늘림은 정예와 같은 1.15~1.25 (적 자료 hires_render_scale에 중장 몸 배율 1.3까지, 중장 조금 크게 1.08은 CommanderSize가 곱함).

const S20 := 1.09 * 2.0  # 세계 px → S20 화면 px (크기 기준표와 같은 셈)
## 12-15에 3D로 바꾼 중장 33 (1장 손님 포함).
const MIDS := ["cc_beetle_drummer", "cc_hopper_captain", "cc_mantis", "gu_painted_toad", "cc2_mantis", "cc2_toad",
	"gu_ink_rain_frog", "fg_archer", "fg_rider", "gu_yan_rider", "jurchen_bow_captain", "jurchen_elite", "jurchen_horn",
	"gu_jurchen_bow_chief", "elite_warrior", "gu_samurai_chief", "khitan_bow_captain", "khitan_shaman", "mk_beast", "mk_frog",
	"myeong_inferno", "myeong_shadow", "noryang_lantern", "noryang_ninja", "silla_archer", "silla_shaman", "silla_spear",
	"tsushima_crossbow", "tsushima_ronin", "tsushima_sand", "yodong_archer", "yodong_horn", "yodong_rider"]


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id)


func test_mids_are_live3d_at_hires() -> void:
	for id: String in MIDS:
		var e := _enemy(id)
		assert_bool(MidBossArt.is_mid(e)).override_failure_message(id).is_true()
		var d := EnemySprite3D.live_data(e)
		assert_object(d).override_failure_message(id).is_not_null()
		assert_bool(ResourceLoader.exists(d.model_path)).override_failure_message(id).is_true()
		# 중장 몸 배율(mid_boss_size_mult 1.3)도 그림을 키우니 늘림에 넣는다 (12-15 메인: 빠뜨려 1.56~1.61로 흐렸음).
		# 고해상 상한(hires_cap 3.5)에 닿은 큰 중장(다라치)은 상한 그대로.
		var stretch := e.sprite_scale * Enemy.ai_data().mid_boss_size_mult * CommanderSize.look(e) * S20 / d.render_scale
		if is_equal_approx(d.render_scale, CommanderSize._data.hires_cap):
			continue
		assert_float(stretch).override_failure_message("%s 늘림 %.2f" % [id, stretch]).is_between(1.15, 1.25)


## 모든 전장 명단(손님 포함)의 중장은 3D 설정이 있다 — 새 중장을 넣고 3D를 빠뜨리면 실패.
func test_every_stage_mid_is_live3d() -> void:
	var missing: Array = []
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres"):
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st == null:
			continue
		for d: EnemyData in StageApply._live_candidates(st):
			if MidBossArt.is_mid(d) and EnemySprite3D.live_data(d) == null and not missing.has(String(d.id)):
				missing.append(String(d.id))
	assert_array(missing).override_failure_message("3D 없는 중장: %s" % [missing]).is_empty()


## 공격 (돌진 말고, 뽑기 기술 포함) 모두 3D 휘두름 동작, 그 동작은 맞닿는 칸이 칸 시각표 안에 있다.
func test_attacks_use_live_swing() -> void:
	for id: String in MIDS:
		var e := _enemy(id)
		var c := EnemySprite3D.live_data(e).clip("l1_attack")
		assert_bool(c.is_empty()).override_failure_message(id).is_false()
		var si := int(c.get("strike_i", -1))
		assert_bool(si >= 0 and si < (c.get("times", []) as Array).size()).override_failure_message(id).is_true()
		var n := 0
		for a: EnemyAttackData in _attacks(e):
			if a.kind == EnemyAttackData.Kind.CHARGE:
				continue
			assert_str(String(a.live_anim)).override_failure_message("%s %s" % [id, a.resource_path]).is_equal("l1_attack")
			n += 1
		assert_int(n).override_failure_message(id).is_greater(0)


## 적에 달린 모든 공격 (패턴·단계·뽑기 기술 묶음까지, 다른 적은 따라가지 않음).
func _attacks(e: EnemyData) -> Array:
	var out: Array = []
	var seen := {}
	var stack: Array = [e]
	while not stack.is_empty():
		var o: Object = stack.pop_back()
		if o == null or seen.has(o.get_instance_id()):
			continue
		seen[o.get_instance_id()] = true
		if o is EnemyAttackData:
			out.append(o)
		for p in o.get_property_list():
			if not (p.usage & PROPERTY_USAGE_STORAGE):
				continue
			var v: Variant = o.get(p.name)
			if v is Resource and not (v is EnemyData and v != e) and not (v is Texture2D):
				stack.append(v)
			elif v is Array:
				for x: Variant in v:
					if x is Resource and not (x is EnemyData):
						stack.append(x)
	return out
