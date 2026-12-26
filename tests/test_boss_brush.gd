extends GdUnitTestSuite
## 대장 원소 붓 (12-20 사용자 '바꿔'): 와키 지금 그림이 한 장으로 뜨지 않고 결 따라 그어지며 나타나는가 (BossBrush). 그림만.

const WAKI := "res://data/vfx/enemy/waki_fx.tres"


func before_test() -> void:
	StrokeReveal.register(null)


func after_test() -> void:
	StrokeReveal.register(null)


func _waki() -> EnemyFxSet:
	return load(WAKI) as EnemyFxSet


## 스위치 지금이면 들이지 않는다 (예전 그대로 한 장), 새로면 들인다 — 겹(stack)까지.
func test_adopt_only_when_on() -> void:
	var fx := _waki()
	var v: SkillVfxData = fx.strike[3].duplicate()
	var plain: SkillVfxData = fx.strike[3].duplicate()
	BossBrush.adopt(plain, EnemyFxSet.new())  # 원소 없는 벌: 예전 그대로 (12-22 스위치 없앰)
	assert_bool(StrokeReveal.owns(plain)).is_false()
	BossBrush.adopt(v, fx)
	assert_bool(StrokeReveal.owns(v)).is_true()
	assert_bool(BossBrush.sweeps(v)).is_true()
	for l in v.stack.layers:
		assert_bool(StrokeReveal.owns(l)).is_true()
	assert_float(StrokeReveal.draw_on_of(v)).is_equal_approx(0.24, 0.001)


## 판이 바뀌면 (register) 들인 그림을 내보낸다 — 스위치를 끈 다음 판에 남지 않게.
func test_register_releases() -> void:
	var v: SkillVfxData = _waki().strike[0].duplicate()
	BossBrush.adopt(v, _waki())
	StrokeReveal.register(null)
	assert_bool(StrokeReveal.owns(v)).is_false()


## 원소 없는 벌은 들이지 않는다.
func test_no_element_no_brush() -> void:
	var fx := EnemyFxSet.new()
	var v := SkillVfxData.new()
	BossBrush.adopt(v, fx)
	assert_bool(StrokeReveal.owns(v)).is_false()


## 와키 지금 그림 셋(덩어리·깃발·갈고리 물림)과 그 잔향은 모두 결이 있다.
func test_waki_art_has_grain() -> void:
	var fx := _waki()
	assert_object(fx.impact[5]).is_null()
	for v in [fx.strike[0], fx.strike[3], fx.impact[4]]:  # 갈고리 당기기(5) 끝 소용돌이는 12-20 뺌 (판정 폭 안만) — 같은 그림 impact[4]로
		var d := v as SkillVfxData
		assert_float(d.paint_sweep).is_greater(0.0)
		for l in d.stack.layers:
			if l.has_decal():
				assert_float(l.paint_sweep).is_greater(0.0)


## 둘레 결 (초승달 덩어리): 앞끝 너머는 그리지 않고, 앞끝은 먹만(알파 낮음), 지난 자리는 다 칠함.
func test_fan_front_runs_around() -> void:
	var v: SkillVfxData = _waki().strike[3].duplicate()
	BossBrush.adopt(v, _waki())
	var ci := RenderingServer.canvas_item_create()
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 0.3, Color.WHITE)
	var part := BossBrush._idx.size()
	assert_int(part).is_greater(0)
	assert_int(part).is_less(BossBrush.SEGS * 6)
	assert_float(BossBrush._cols[BossBrush._idx[1]].a).is_equal(0.0)  # 시작 끝: 곧은 변이 아니라 붓결 (12-26)
	assert_float(BossBrush._cols[BossBrush._idx[1] + 5].a).is_equal_approx(1.0, 0.001)  # 그 안쪽은 다 칠함
	assert_float(BossBrush._cols[BossBrush._idx[part - 2]].a).is_less(0.5)  # 앞끝 = 먹만
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 1.0, Color.WHITE)
	assert_int(BossBrush._idx.size()).is_equal(BossBrush.SEGS * 6)
	assert_float(BossBrush._cols[BossBrush._idx[1]].a).is_equal_approx(1.0, 0.001)  # 다 그으면 시작 끝까지 이어짐
	RenderingServer.free_rid(ci)


## 둘레 결은 그림이 빈 각도에서 시작해 빈 각도에서 끝난다 (12-26: 신라 대장 쇠 터짐은 그림 한가운데서 시작해 0.24초 동안 290px 곧게 잘려 보였다).
## 한 바퀴 다 도는 것은 시작 끝을 붓결로 푼다 (StrokeReveal의 start).
func test_partial_sweeps_start_and_end_where_the_picture_is_empty() -> void:
	var seen := 0
	for f in DirAccess.get_files_at("res://data/vfx/element"):
		var el := load("res://data/vfx/element/" + f.trim_suffix(".remap")) as BossElementSet
		if el == null:
			continue
		for v in el.art_swap.values():
			var d := v as SkillVfxData
			if d == null or d.decal == null or d.paint_out or d.paint_spiral > 0.0 or d.paint_sweep <= 0.0 or d.paint_sweep >= 1.0:
				continue
			seen += 1
			var img := d.decal.get_image()
			if img.is_compressed():
				img.decompress()
			for turn: float in [d.paint_from, d.paint_from + d.paint_sweep]:
				assert_float(_ink_along(img, deg_to_rad(d.decal_angle_deg) + turn * TAU)).override_failure_message("%s %s %.3f" % [f, d.decal.resource_path, turn]).is_less(0.04)
	assert_int(seen).is_greater(5)


## 가운데에서 이 각도로 나가는 줄 위에 먹이 있는 길이 (그림 몫).
func _ink_along(img: Image, a: float) -> float:
	var n := 0
	for i in range(8, 140):
		var p := Vector2(0.5, 0.5) + Vector2.from_angle(a) * i / 200.0
		if p.x >= 0.0 and p.y >= 0.0 and p.x < 1.0 and p.y < 1.0:
			n += int(img.get_pixelv(Vector2i(p * Vector2(img.get_size()))).a > 0.3)
	return n / 200.0


## 바깥 결 (깃발 터짐 고리): 붓 튐 끝이 가운데에서 밖으로 달려간다 — 덜 그었을 땐 바깥 고리가 아직 없다.
func test_fan_runs_outward() -> void:
	var v: SkillVfxData = _waki().strike[0].duplicate()
	BossBrush.adopt(v, _waki())
	assert_bool(v.paint_out).is_true()
	var ci := RenderingServer.canvas_item_create()
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 0.3, Color.WHITE)
	var far := 0.0
	for i in BossBrush._idx:
		far = maxf(far, BossBrush._pts[i].length())
	assert_float(far).is_less(400.0 * BossBrush.REACH * 0.99)
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 1.0, Color.WHITE)
	far = 0.0
	for i in BossBrush._idx:
		far = maxf(far, BossBrush._pts[i].length())
	assert_float(far).is_equal_approx(400.0 * BossBrush.REACH, 1.0)
	RenderingServer.free_rid(ci)


## 띠: 들인 갈고리 줄은 사임당 칼질 띠로 (붓끝 머리), 안 들인 띠는 예전 길.
func test_strip_swings_only_adopted() -> void:
	var dec := VfxDecals.new()
	add_child(dec)
	var hook: SkillVfxData = _waki().strike[5].duplicate()
	assert_bool(BossBrush.swing(dec, hook, Vector2.ZERO, Vector2(500, 0), 80.0)).is_false()
	BossBrush.adopt(hook, _waki())
	assert_bool(BossBrush.swing(dec, hook, Vector2.ZERO, Vector2(500, 0), 80.0)).is_true()
	assert_int(dec.strip_count()).is_equal(1)
	dec.free()


## 붓이면 1.0 → 1.35로 커지고, 아니면 그림 값 그대로.
func test_grow() -> void:
	var v := SkillVfxData.new()
	assert_float(BossBrush.grow_of(v, 1.1)).is_equal_approx(1.1, 0.001)
	StrokeReveal.adopt(v, BossBrush.KEY)
	assert_float(BossBrush.grow_of(v, 1.1)).is_equal_approx(1.35, 0.001)


## 나선 결 (12-20 구루시마 화포·회오리): 같은 각이면 안쪽이 먼저, 같은 반지름이면 시작 각이 먼저. 둘레·바깥은 예전 그대로.
func test_spiral_grain() -> void:
	assert_float(BossBrush._u(0.0, 0.3, 0.4, 0.2)).is_equal(0.3)  # 둘레
	assert_float(BossBrush._u(1.0, 0.3, 0.35, 0.2)).is_equal_approx(0.5, 0.001)  # 바깥 (from 0.2 → 끝 0.5)
	var inner := BossBrush._u(0.5, 0.5, 0.1, 0.0)
	var outer := BossBrush._u(0.5, 0.5, 0.45, 0.0)
	assert_float(inner).is_less(outer)
	assert_float(BossBrush._u(0.5, 0.1, 0.3, 0.0)).is_less(BossBrush._u(0.5, 0.8, 0.3, 0.0))


## 틀이 만든 심·잔향 겹도 본 그림의 결을 받는다 (통째 모양이 먼저 뜨지 않게).
func test_frame_layers_keep_grain() -> void:
	var v := SkillVfxData.new()
	v.decal = load("res://assets/vfx/scorch.png") as Texture2D
	v.paint_sweep = 1.0
	v.paint_spiral = 0.45
	v.paint_from = 0.1
	var to := SkillVfxData.new()
	BossFxFrame._grain(to, v)
	assert_float(to.paint_sweep).is_equal(1.0)
	assert_float(to.paint_spiral).is_equal(0.45)
	assert_float(to.paint_from).is_equal(0.1)
	assert_bool(to.has_meta(BossElementSet.KEEP_SIZE)).is_false()
	v.set_meta(BossElementSet.KEEP_SIZE, true)  # 그림 그대로 둔 것은 겹도 원래 크기
	BossFxFrame._grain(to, v)
	assert_bool(to.has_meta(BossElementSet.KEEP_SIZE)).is_true()


## 부채를 한 번만 만들어 두어도 (12-23 세종 유성 끊김) 틀마다 다 셈하던 때와 세모·색이 같다: 바깥·둘레·나선·겨눈 결.
func test_cached_fan_matches_direct_math() -> void:
	var ci := RenderingServer.canvas_item_create()
	for c: Array in [[true, 0.0, 0.12, INF], [false, 0.0, 0.1, INF], [false, 0.4, 0.0, INF], [false, 1.0, 0.1, INF], [false, 0.0, 0.0, 1.1]]:
		var v: SkillVfxData = load("res://data/vfx/skill/sejong_meteor.tres").duplicate()
		v.paint_out = c[0]
		v.paint_spiral = c[1]
		v.paint_from = c[2]
		v.decal_angle_deg = 35.0
		for k: float in [0.0, 0.2, 0.55, 1.0]:
			BossBrush.fan(ci, v.decal, v, Vector2(30, -20), 420.0, 0.7, k, Color(0.5, 0.6, 0.1), c[3])
			var want := _direct(v, Vector2(30, -20), 420.0, 0.7, k, c[3])
			assert_int(BossBrush._idx.size()).is_equal(want.size())
			for i in BossBrush._idx:  # 그림 좌표: 그림 돌림을 되돌린 자리
				var uv := (BossBrush._pts[i] - Vector2(30, -20)).rotated(-0.7) / 420.0 + Vector2(0.5, 0.5)
				if not BossBrush._uvs[i].is_equal_approx(uv) and BossBrush._uvs[i].distance_to(uv) > 0.001:
					fail("그림 좌표 %s k=%s" % [c, k])
			var got := {}
			for i in BossBrush._idx:
				got[_key(BossBrush._pts[i], BossBrush._cols[i].a)] = true
			var miss := want.filter(func(w: Array) -> bool: return not _has_near(got, w[0], w[1]))
			assert_int(miss.size()).override_failure_message("%s k=%s: %d" % [c, k, miss.size()]).is_equal(0)
	RenderingServer.free_rid(ci)


## 예전 길 (12-20): 네모마다 꼭짓점 여섯을 바로 셈. 반환: [[자리, 알파], ...].
func _direct(d: SkillVfxData, pos: Vector2, size: float, rot: float, k: float, aim: float) -> Array:
	var band := float(StrokeReveal.paint_of(d).get("band", 0.15))
	var front := k * (1.0 + band)
	var out := d.paint_out
	var from := rot + deg_to_rad(d.decal_angle_deg) if out or aim == INF else aim
	if not out:
		from += d.paint_from * TAU
	var span := TAU if out else d.paint_sweep * TAU
	var mix := 1.0 if out else clampf(d.paint_spiral, 0.0, 1.0)
	var segs := 32 if out else BossBrush.SEGS
	var rings := BossBrush.OUT_RINGS if mix > 0.0 else 1
	var list: Array = []
	for j in segs:
		for q in rings:
			var f0 := float(j) / segs
			var f1 := float(j + 1) / segs
			var r0 := size * BossBrush.REACH * q / rings
			var r1 := size * BossBrush.REACH * (q + 1) / rings
			if BossBrush._u(mix, f0, r0 / size, d.paint_from) >= front:
				continue
			for p: Array in [[f0, r0], [f0, r1], [f1, r1], [f0, r0], [f1, r1], [f1, r0]]:
				var u := BossBrush._u(mix, p[0], float(p[1]) / size, d.paint_from)
				list.append([pos + Vector2.from_angle(from + span * float(p[0])) * float(p[1]), clampf((front - u) / band, 0.0, 1.0)])
	return list


func _key(p: Vector2, a: float) -> Vector3i:
	return Vector3i(roundi(p.x), roundi(p.y), roundi(a * 50.0))


## 반올림 경계는 옆 칸까지 본다.
func _has_near(got: Dictionary, p: Vector2, a: float) -> bool:
	var k := _key(p, a)
	for x in [0, -1, 1]:
		for y in [0, -1, 1]:
			for z in [0, -1, 1]:
				if got.has(k + Vector3i(x, y, z)):
					return true
	return false
