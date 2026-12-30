extends StormShadowWorld
## 칼바람 도중 떠나도 (걷기·내닫기) 시전 자리의 물결이 서 있을 때와 같은 수·같은 때·같은 자리에 그어지고, 피해도 틱마다 같다
## (37, 사용자 36 "이동하면 칼바람이 제대로 동작 안 해, 막타만 보임").

const LANCE := 2  ## _rig의 셋째 판: 긴 칼바람
const SPREAD := 3  ## 번지는 바람
const FULL := 4  ## 넓게·많이 모두 가득 (막타의 흰 줄이 화면 밖까지)

var root := -1.0  ## 0 이상이면 붓끝으로 모이는 몫을 이 값으로


func before_test() -> void:
	super()
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	caster.fx = fb.fx


func after_test() -> void:
	super()
	Feedback.instance = null


## 0 = 패 없음, 1 = 넓게 넷째 장까지, 2 = 긴 칼바람 (좁고 길게 한 줄).
func _rig(kind: int) -> void:
	var s := _storm()
	if kind == 1:
		s.vfx_level = SkillRows.pack(0, 4, 0)
		s.radius = 800.0
		s.cone_deg = 78.0
	elif kind == LANCE:
		s.line_k = 1
		s.cone_deg = 29.6
		s.radius = 940.0
	elif kind == SPREAD:
		s.radius = 800.0
		s.cone_deg = 179.0
		s.side_cuts += 8
		s.side_deg += 30.0
		s.side_at -= 18.0
		s.extra_cuts += 8
	elif kind == FULL:
		s.vfx_level = SkillRows.pack(0, 4, 4)
		s.radius = 800.0
		s.cone_deg = 78.0
		player.global_position = Vector2(600, 1100)  # 화면 안에 서서 위로: 흰 줄이 화면 밖까지 나간다
	if root >= 0.0:
		s.look = s.look.duplicate() as BladeStormLook
		s.look.crescent = s.look.crescent.duplicate() as YiCrescentData
		s.look.crescent.brush_root = root


## 한 번 쓰며 [틱, 자리] 물결 목록과 틱마다의 피해. at틱에 how("" = 서 있음, "walk", "dash")로 떠난다.
func _play(kind: int, how: String, at: int) -> Array:
	before_test()
	_rig(kind)
	var foes := [_enemy_at(Vector2(0, -150)), _enemy_at(Vector2(40, -340))]
	var seen := {}
	var rows: Array = []
	var hurt: Array = []
	_cast()
	for i in ceili((_storm().cut_total(1.0) + 0.3) / DT):
		if how == "dash" and i == at:
			assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
		_tick(Vector2.RIGHT if how == "walk" and i >= at else Vector2.ZERO)
		for n in caster.fx.get_children():
			if n is YiBowStroke and not seen.has(n.get_instance_id()):
				seen[n.get_instance_id()] = true
				rows.append([i, (n as Node2D).global_position.round(), roundi((n as YiBowStroke).cres_chord)])
		hurt.append([_taken(foes[0]), _taken(foes[1])])
	return [rows, hurt]


func test_rows_and_damage_are_the_same_after_leaving() -> void:
	for kind in 3:
		var still := _play(kind, "", 0)
		assert_int((still[0] as Array).size()).override_failure_message("판 %d 물결" % kind).is_greater_equal(4)
		assert_int(int((still[1] as Array).back()[0])).is_greater(0)
		for how: String in ["walk", "dash"]:
			for at: int in [6, 18, 36]:
				var gone := _play(kind, how, at)
				assert_float(player.global_position.x).is_greater(100.0)
				assert_array(gone[0]).override_failure_message("판 %d %s %d틱 물결 %s ≠ %s" % [kind, how, at, gone[0], still[0]]).is_equal(still[0])
				assert_array(gone[1]).override_failure_message("판 %d %s %d틱 피해" % [kind, how, at]).is_equal(still[1])


## 붓끝처럼 모이는 것 (39)은 그어지는 동안의 그림만: 끄고 켠 두 판에서 다섯 판 모두 획의 때·자리·크기와 피해가 같고, 다 그어진 뒤(머묾·마름·날아감) 굵기는 어디서나 끈 것과 같다.
func test_the_brush_tip_changes_nothing_but_the_drawing() -> void:
	for kind in 5:
		var got: Array = []
		for on: float in [0.0, 0.55]:
			root = on
			got.append(_shapes(kind, on))
		root = -1.0
		assert_int((got[0][0] as Array).size()).override_failure_message("판 %d 물결" % kind).is_greater_equal(5)
		assert_array(got[1][0]).override_failure_message("판 %d 획" % kind).is_equal(got[0][0])
		assert_array(got[1][1]).override_failure_message("판 %d 피해" % kind).is_equal(got[0][1])


## 한 번 쓰며 [난 획마다의 틱·자리·크기·모양·시각, 틱마다의 피해].
func _shapes(kind: int, on: float) -> Array:
	before_test()
	_rig(kind)
	var foes := [_enemy_at(player.global_position + Vector2(0, -150)), _enemy_at(player.global_position + Vector2(40, -340))]
	var seen := {}
	var rows: Array = []
	var hurt: Array = []
	var out := 0.0
	_cast()
	for i in ceili((_storm().cut_total(1.0) + 0.5) / DT):
		_tick(Vector2.ZERO)
		for c in caster.fx.get_children():
			var n := c as YiBowStroke
			if n == null or seen.has(n.get_instance_id()) or n.cres_th <= 0.0:
				continue
			seen[n.get_instance_id()] = true
			assert_float(n.cres_root).is_equal(on)  # 모든 물결 획에
			_same_when_drawn(n, on)
			out = maxf(out, n.exit_px)
			rows.append([i, n.global_position, n.dir, n.side, n.cres_th, n.cres_chord, n.cres_ratio, n.cres_sin, n.cres_tip, n.arc_r, n.fly_r0, n.fly_t, n.exit_px, n.sw.draw, n.sw.hold, n.sw.dry])
		hurt.append([_taken(foes[0]), _taken(foes[1])])
	if kind == FULL:
		assert_float(out).is_greater(0.0)
	return [rows, hurt]


## 이 획의 굵기를 붓끝 없는 것(38)과 견준다: 그어지는 절반에는 떠난 쪽만 가늘고, 다 그어진 때부터 끝까지는 똑같다.
func _same_when_drawn(n: YiBowStroke, on: float) -> void:
	var plain := YiBowStroke.new()
	plain.cres_tip = n.cres_tip
	if on > 0.0:
		assert_float(n.taper(0.0, 0.5)).is_less(plain.taper(0.0, 0.5) * 0.2)
	for t: float in [n.sw.draw, n.sw.draw + n.sw.hold * 0.5, n.sw.draw + n.sw.hold, n.sw.life(), n.sw.life() + 1.0]:
		var k := n.sw.shown(t)
		assert_float(k).is_equal(1.0)
		for i in 11:
			assert_float(n.taper(i / 10.0, k)).is_equal(plain.taper(i / 10.0, k))
	plain.free()
