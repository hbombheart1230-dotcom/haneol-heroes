extends GdUnitTestSuite
## 대장 원소 붓 (12-20 사용자 '바꿔'): 와키 지금 그림이 한 장으로 뜨지 않고 결 따라 그어지며 나타나는가 (BossBrush). 그림만.

const WAKI := "res://data/vfx/enemy/waki_fx.tres"
var _was: bool


func before_test() -> void:
	_was = BossElementSwitch.is_on()
	StrokeReveal.register(null)


func after_test() -> void:
	BossElementSwitch.set_on(_was)
	StrokeReveal.register(null)


func _waki() -> EnemyFxSet:
	return load(WAKI) as EnemyFxSet


## 스위치 지금이면 들이지 않는다 (예전 그대로 한 장), 새로면 들인다 — 겹(stack)까지.
func test_adopt_only_when_on() -> void:
	var fx := _waki()
	var v: SkillVfxData = fx.strike[3].duplicate()
	BossElementSwitch.set_on(false)
	BossBrush.adopt(v, fx)
	assert_bool(StrokeReveal.owns(v)).is_false()
	BossElementSwitch.set_on(true)
	BossBrush.adopt(v, fx)
	assert_bool(StrokeReveal.owns(v)).is_true()
	assert_bool(BossBrush.sweeps(v)).is_true()
	for l in v.stack.layers:
		assert_bool(StrokeReveal.owns(l)).is_true()
	assert_float(StrokeReveal.draw_on_of(v)).is_equal_approx(0.24, 0.001)


## 판이 바뀌면 (register) 들인 그림을 내보낸다 — 스위치를 끈 다음 판에 남지 않게.
func test_register_releases() -> void:
	BossElementSwitch.set_on(true)
	var v: SkillVfxData = _waki().strike[0].duplicate()
	BossBrush.adopt(v, _waki())
	StrokeReveal.register(null)
	assert_bool(StrokeReveal.owns(v)).is_false()


## 원소 없는 벌은 들이지 않는다.
func test_no_element_no_brush() -> void:
	BossElementSwitch.set_on(true)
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
	BossElementSwitch.set_on(true)
	var v: SkillVfxData = _waki().strike[3].duplicate()
	BossBrush.adopt(v, _waki())
	var ci := RenderingServer.canvas_item_create()
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 0.3, Color.WHITE)
	var part := BossBrush._pts.size()
	assert_int(part).is_greater(0)
	assert_int(part).is_less(BossBrush.SEGS * 6)
	assert_float(BossBrush._cols[1].a).is_equal_approx(1.0, 0.001)  # 꼬리 (처음 칠한 자리)
	assert_float(BossBrush._cols[part - 2].a).is_less(0.5)  # 앞끝 = 먹만
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 1.0, Color.WHITE)
	assert_int(BossBrush._pts.size()).is_equal(BossBrush.SEGS * 6)
	RenderingServer.free_rid(ci)


## 바깥 결 (깃발 터짐 고리): 붓 튐 끝이 가운데에서 밖으로 달려간다 — 덜 그었을 땐 바깥 고리가 아직 없다.
func test_fan_runs_outward() -> void:
	BossElementSwitch.set_on(true)
	var v: SkillVfxData = _waki().strike[0].duplicate()
	BossBrush.adopt(v, _waki())
	assert_bool(v.paint_out).is_true()
	var ci := RenderingServer.canvas_item_create()
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 0.3, Color.WHITE)
	var far := 0.0
	for p in BossBrush._pts:
		far = maxf(far, p.length())
	assert_float(far).is_less(400.0 * BossBrush.REACH * 0.99)
	BossBrush.fan(ci, v.decal, v, Vector2.ZERO, 400.0, 0.0, 1.0, Color.WHITE)
	far = 0.0
	for p in BossBrush._pts:
		far = maxf(far, p.length())
	assert_float(far).is_equal_approx(400.0 * BossBrush.REACH, 1.0)
	RenderingServer.free_rid(ci)


## 띠: 들인 갈고리 줄은 사임당 칼질 띠로 (붓끝 머리), 안 들인 띠는 예전 길.
func test_strip_swings_only_adopted() -> void:
	var dec := VfxDecals.new()
	add_child(dec)
	var hook: SkillVfxData = _waki().strike[5].duplicate()
	assert_bool(BossBrush.swing(dec, hook, Vector2.ZERO, Vector2(500, 0), 80.0)).is_false()
	BossElementSwitch.set_on(true)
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
