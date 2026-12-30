class_name StarLettersFx
extends Node2D
## 짝패 '별이 된 글자'의 그림과 한 방 (32): 자모 셋이 한 박자에 하나씩 획이 모여 적을 찍고, 바로 떠올라 센 적의 머리 위 하늘에서 '별' 한 글자로 모인다.
## 잠깐 머문 뒤 획이 한 점으로 모여 큰 별 하나가 되고, 거기서 흰 별 셋이 떼 사이로 퍼져 내려앉고, 그 셋을 이은 갈라진 땅의 먹선(ConstellationSeam, 땅 위)이 닿은 적을 한 번 더 친다 (완성의 거듭 긋기를 대신한다).
## 새 그림 없음: 글자 = SjBrushMesh (찍히는 글자의 붓 획), 별 = StarThread (성좌진 변형), 줄 = 성좌진의 남는 별자리 그대로.
## 몸을 덮지 않는다: 자모는 찍히는 순간 앞뒤 0.1초만 몸 위, 써질 때와 떠오르는 동안은 몸 아래 층, 하늘에 다 와서 다시 위 (적 예고 테 아래).
## ㄹ은 센 적을 따라가다 찍히기 lock_before초 전에 못박는다 (비키면 빗나간다). 그리기 = 글자마다 둘 (먹 테, 획) + 별빛.

const PRESS := 0.04    ## 찍히기 이만큼 전부터 몸 위 (초)
const CLEAR := 0.85    ## 떠오른 정도가 이만큼이면 하늘이다 (몸을 벗어났다)

var ctx: SkillContext
var eff: SynergyStarLetters
var spots := PackedVector2Array()  # 자모가 찍히는 자리 (세계)
var stars := PackedVector2Array()  # 풀린 별이 앉는 자리 (세계, 발밑), 줄이 이어지는 차례
var sky := Vector2.ZERO            # 하늘에 모인 글자의 ㄹ 자리
var unit := 1                      # 정음진 글자 한 타의 피해
var foe: Enemy
var struck := 0                    # 찍힌 자모 수
var worded := false                # '별'이 다 모였나
var inked := 0                     # 갈라지기 시작한 줄 수
var linked := 0                    # 이어진 줄 수
var hits := 0
var _t := 0.0
var _home := Vector2.ZERO          # 별자리의 마지막 별 (고르기·따라가기·타격 모두 여기서 PICK 안에서만)
var _done := {}
var _lined := {}
var _pics: Array[MeshInstance2D] = []
var _over := PackedInt32Array()
var _light: Node2D
var _brush: MeshInstance2D  # 내려앉은 별 셋의 붓 빛살 (그물 하나, 그때는 글자가 이미 걷혔다)
var _seams: Array[ConstellationSeam] = []


static func spawn(p_ctx: SkillContext, p_eff: SynergyStarLetters, p_foe: Enemy, foes: Array[Enemy], p_unit: int, home: Vector2) -> StarLettersFx:
	var fx := StarLettersFx.new()
	fx.ctx = p_ctx
	fx.eff = p_eff
	fx.foe = p_foe
	fx.unit = p_unit
	fx._home = home
	p_ctx.add_to_world(fx, Vector2.ZERO)
	fx.spots = p_eff.seats(foes, p_foe.global_position, fx._view(), home)
	SjBrushMesh.under(fx)  # 땅의 글자가 몸 아래에 놓이는 자리
	fx.z_as_relative = false
	fx.z_index = 5  # 별은 몸 위
	fx._light = StarThread.light(fx, fx._draw_light)
	for i in fx.spots.size():
		fx._pics.append(fx._letter(i))
		fx._over.append(-1)
	return fx


## 자모 i가 찍히는 때, 하늘에 닿는 때 (초).
func stamp_at(i: int) -> float:
	return eff.write + eff.beat * i


func sky_at(i: int) -> float:
	return stamp_at(i) + eff.press + eff.rise


## 획이 풀리기 시작하는 때, 별이 제자리에 앉는 때, 줄 i가 이어지는 때, 다 스러지기 시작하는 때.
func part_at() -> float:
	return sky_at(spots.size() - 1) + eff.stay


func star_at() -> float:
	return part_at() + eff.part


func line_at(i: int) -> float:
	return star_at() + eff.link * (i + 1)


func over_at() -> float:
	return line_at(spots.size() - 2) + eff.glow


## 글자 하나: 획마다 차례로 제자리에 눌러 찍힌다 (멀리서 날아오지 않는다). 밑에 같은 획을 더 굵은 먹으로.
func _letter(i: int) -> MeshInstance2D:
	var ch := eff.word[i]
	var n: int = JamoStrokes.STROKES[ch].size()
	var from := PackedVector4Array()
	for k in n:
		from.append(Vector4(0, -30, eff.write * 0.6 * k / n, 0.0))
	var mids := SjBrushMesh.mids(ch)
	from.resize(12)
	mids.resize(12)
	var look := {"kind": 0, "fly": eff.write * 0.4, "stamp_at": eff.write, "strokes": n, "from": from, "mids": mids,
		"size": eff.sizes[i], "thick": eff.sizes[i] * eff.thick, "age": -1.0}
	var pic := MeshInstance2D.new()
	pic.mesh = SjBrushMesh.letter(ch, 1)
	pic.material = SjBrushMesh.material(look)
	var under := MeshInstance2D.new()
	under.mesh = pic.mesh
	under.show_behind_parent = true
	for c: String in ["hot", "gold", "deep", "ink"]:
		look[c] = Color(StarThread.INK, 1.0)
	look["thick"] *= eff.rim
	under.material = SjBrushMesh.material(look)
	pic.add_child(under)
	pic.visible = false
	add_child(pic)
	return pic


## 구역을 넘기거나 쓰러져 끊기면 갈라진 틈도 남지 않는다.
func _exit_tree() -> void:
	for s in _seams:
		if is_instance_valid(s) and not s.shutting:
			s.queue_free()


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	var last := spots.size() - 1
	if _t < stamp_at(last) - eff.lock_before:
		_track(last)
	if struck == 0 and _t >= stamp_at(0):
		sky = _over_foe()
	elif struck > 0 and _t < stamp_at(last) - eff.lock_before:  # 센 적이 걸으면 하늘의 글자도 부드럽게 따라간다
		sky = sky.lerp(_over_foe(), 1.0 - exp(-10.0 * delta))
	while struck <= last and _t >= stamp_at(struck):
		_stamp(struck)
		struck += 1
	if not worded and _t >= sky_at(last):
		worded = true
		_sound(eff.word_sfx, eff.word_pitch, eff.word_db)
	if stars.is_empty() and _t >= part_at():
		_seat_stars()
	while inked < last and _t >= line_at(inked) - eff.link:
		var way := PackedVector2Array([stars[inked], stars[inked + 1]])
		var seam := ConstellationSeam.open(ctx.fx, way, eff.line_reach * 2.0, eff.link * (last - inked) + eff.glow)
		if seam:
			seam.position = way[0]
		_seams.append(seam)
		inked += 1
	while linked < last and _t >= line_at(linked):
		_line(linked)
		linked += 1
	for i in _pics.size():
		_show(i)
	_light.queue_redraw()
	_land_stars()
	if _t >= over_at() + eff.fade:
		queue_free()


## 센 적을 따라간다. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track(i: int) -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next := StrongestFoe.fair(ctx.enemies_in_radius(spots[i], eff.near), _home)
		foe = StrongestFoe.of(next.filter(func(en: Enemy) -> bool: return not _done.has(en.get_instance_id())))  # 아직 안 맞은 적부터
		if foe == null:
			foe = StrongestFoe.of(next)
	if foe:
		spots[i] = _home + (foe.global_position - _home).limit_length(StrongestFoe.PICK)


## 글자가 모일 하늘: 센 적의 머리 위.
func _over_foe() -> Vector2:
	var tall := 90.0
	var wide := 40.0
	if is_instance_valid(foe):
		tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 200.0)
		wide = foe.body_radius * EnemySprite.look(foe)
	return eff.sky(spots[-1] + Vector2(0, -tall), wide, _view())


func _view() -> Rect2:
	return CameraView.rect(get_viewport()) if is_inside_tree() and get_viewport().get_camera_2d() else Rect2()


## 별을 앉힐 적 (고르기): 별자리의 마지막 별에서 PICK 안, 화면 안. 맞는 순간은 거리만.
func _fair(foes: Array[Enemy]) -> Array[Enemy]:
	return StrongestFoe.fair(foes, _home)


## 별이 앉을 자리를 정한다 (획이 풀릴 때, 닿기 part초 전): 서로 떨어진 적들의 발밑, 모자라면 자모가 찍힌 자리나 둘레 (늘 셋, 서로 떨어져). 왼쪽부터 가까운 차례로 잇는다.
func _seat_stars() -> void:
	var view := _view()
	var hero := ctx.player.global_position
	var ok := func(p: Vector2) -> bool:
		return p.distance_to(hero) >= eff.star_clear and p.distance_to(_home) <= StrongestFoe.PICK - eff.line_reach and (not view.has_area() or view.has_point(p))
	var feet := PackedVector2Array()
	for en in _fair(ctx.enemies_in_radius(_home, StrongestFoe.PICK)):
		if en.health.is_alive() and ok.call(en.global_position):
			feet.append(en.global_position)
	var more := spots.duplicate()
	more.append_array(eff.ring(spots[-1]))
	more.append_array(eff.ring(_home))
	stars = StarPopFx.chain(eff.fill(StarPopFx.spread(feet, eff.apart, spots.size()), more, ok))


func _stamp(i: int) -> void:
	for en in StrongestFoe.within(ctx.enemies_in_radius(spots[i], eff.sizes[i] * 0.5), _home):
		var id := en.get_instance_id()
		if _done.has(id) or not en.health.is_alive() or (en == foe and i != spots.size() - 1):  # 센 적의 몫은 ㄹ
			continue
		_done[id] = true
		_hit(en, eff.hits[i], en == foe, en.global_position - spots[i])
	ctx.shake(eff.shakes[i])
	_sound(eff.stamp_sfx[i], eff.pitches[i], eff.stamp_db[i])


## 줄 i가 다 이어진 순간: 틈에서 빛이 맞는 폭까지 번지며 그 줄에 닿은 적을 한 번 (세 별의 줄 전체에서 한 적은 한 번만).
func _line(i: int) -> void:
	if is_instance_valid(_seams[i]):
		_seams[i].pulse(1.0)
	for en in StrongestFoe.within(ctx.enemies_near_segment(stars[i], stars[i + 1], eff.line_reach), _home):
		var id := en.get_instance_id()
		if _lined.has(id) or not en.health.is_alive():
			continue
		_lined[id] = true
		_hit(en, eff.line_hit * (eff.line_boss if CritterSwat.is_boss_tier(en) else 1.0), false,
			en.global_position - Geometry2D.get_closest_point_to_segment(en.global_position, stars[i], stars[i + 1]))
	_sound(eff.line_sfx, eff.line_pitch - 0.05 * i)


func _hit(en: Enemy, k: float, last: bool, out: Vector2) -> void:
	if not JeongForms.strike(ctx, en, maxi(roundi(unit * k), 1), last):
		return
	hits += 1
	if not CritterSwat.is_boss_tier(en) and en != foe and en.health.is_alive() and en.launch and not en.launch.active():
		ComboSteps.launch(en, out.normalized() if out.length_squared() > 0.01 else Vector2.UP, eff.push_px)


static func _sound(kind: StringName, pitch: float, db := 0.0) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play_db(kind, db, pitch)


## 하늘로 오른 정도 0~1 (처음에 빠르게 몸을 벗어난다).
func risen(i: int) -> float:
	var k := clampf((_t - stamp_at(i) - eff.press) / eff.rise, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


## 획이 큰 별 하나로 모이는 정도 0~1 (머무는 끝 merge초).
func merged() -> float:
	var k := clampf((_t - part_at() + eff.merge) / eff.merge, 0.0, 1.0)
	return k * k


## 큰 별의 자리: 모인 글자의 한가운데.
func core() -> Vector2:
	return sky + eff.sky_box().get_center()


## 큰 별에서 세 별로 퍼지는 정도 0~1.
func parted() -> float:
	var k := clampf((_t - part_at()) / eff.part, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func seat(i: int) -> Vector2:
	return sky + eff.layout[i] * eff.sky_scale


## 지금 자모(또는 큰 별에서 나온 별) i의 자리.
func place(i: int) -> Vector2:
	var at := spots[i].lerp(seat(i), risen(i)).lerp(core(), merged())
	return at.lerp(stars[i] - Vector2(0, eff.star_lift), parted()) if not stars.is_empty() else at


## 지금 몸 위에 그리나.
func over(i: int) -> bool:
	var since := _t - stamp_at(i)
	return since > -PRESS and since < eff.press or risen(i) >= CLEAR


func _show(i: int) -> void:
	var pic := _pics[i]
	var age := _t - stamp_at(i) + eff.write
	var gone := merged()
	pic.visible = age > 0.0 and gone < 1.0
	if not pic.visible:
		return
	pic.position = place(i)
	pic.scale = Vector2.ONE * lerpf(1.0, eff.sky_scale, risen(i)) * lerpf(1.0, 0.12, gone)
	var heat := maxf(exp(-(age - eff.write) * 7.0) if age >= eff.write else 0.0, maxf(gone, risen(i) * eff.sky_heat))  # 별에 가까울수록 희게
	for m: ShaderMaterial in [pic.material, (pic.get_child(0) as MeshInstance2D).material]:
		m.set_shader_parameter("age", age)
		m.set_shader_parameter("heat", heat)
		m.set_shader_parameter("gone", gone * 0.45)  # 획이 결을 따라 풀린다
	var up := 1 if over(i) else 0
	if up != _over[i]:
		_over[i] = up
		pic.z_as_relative = false
		var f := Feedback.instance
		pic.z_index = 5 if up == 1 or f == null or f.feel == null else f.feel.skill_art_z


## 세 별이 내려앉는 순간 흰 점이 금빛 붓 별로 터지고 (터지는 별과 같은 붓, 38: 작은 흰 점 셋으로 끝나 약했다), 줄이 이어진 뒤 결을 따라 마른다.
func _land_stars() -> void:
	if _t < star_at() or stars.is_empty():
		return
	if _brush == null:
		_brush = MeshInstance2D.new()
		_brush.mesh = rays()
		_brush.material = SjBrushMesh.material({"kind": 1, "fly": 1.0, "age": 1.0, "tail": 1.0, "hot": StarThread.WHITE, "ink": Color(StarThread.INK, 1.0)})
		add_child(_brush)
	var age := _t - star_at()
	var m := _brush.material as ShaderMaterial
	m.set_shader_parameter("thick", eff.ray_px * (1.0 + 0.5 * exp(-age * 28.0)))
	m.set_shader_parameter("heat", 0.9 * maxf(1.0 - age * 10.0, 0.0))
	m.set_shader_parameter("gone", clampf((_t - line_at(spots.size() - 2)) / (eff.glow + eff.fade), 0.0, 1.0))


## 별마다 빛살 넷 (끝 → 가운데: 가운데가 굵다), 위아래가 길고 조금씩 기운다.
func rays() -> ArrayMesh:
	var ways: Array[PackedVector2Array] = []
	for i in stars.size():
		var tilt := VfxRng.range_f(-0.25, 0.25)
		for r in 4:
			var out := (Vector2.from_angle(PI * 0.5 * r) * eff.ray).rotated(tilt)
			var way := PackedVector2Array()
			for q in 5:
				way.append(place(i) + out * (1.0 - q / 4.0))
			ways.append(way)
	return SjBrushMesh.ribbons(ways)


## 별자리 전체의 진하기 (끝에서 스러진다).
func shown() -> float:
	return 1.0 - clampf((_t - over_at()) / eff.fade, 0.0, 1.0)


func _draw_light(c: Node2D) -> void:
	var out := StarThread.new()
	var born := clampf(parted() * 5.0, 0.0, 1.0)
	var big := merged() * clampf(1.0 - parted() * 2.5, 0.0, 1.0)  # 큰 별: 획이 모이며 부풀고, 세 별을 내보내며 꺼진다
	if big > 0.0:
		out.dot(core(), eff.core_px * lerpf(0.4, 1.0, big), big)
	for i in stars.size():
		var pop := exp(-maxf(_t - star_at(), 0.0) * 10.0) if _t >= star_at() else 0.0
		out.dot(place(i), eff.star_px * (1.0 + pop), born * shown())
	out.flush(c, StarThread.glow())
