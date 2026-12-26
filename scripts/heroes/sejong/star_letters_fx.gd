class_name StarLettersFx
extends Node2D
## 짝패 '별이 된 글자'의 그림과 한 방 (32): 자모 셋이 한 박자에 하나씩 획이 모여 적을 찍고, 바로 떠올라 센 적의 머리 위 하늘에서 '별' 한 글자로 모인다.
## 잠깐 머문 뒤 획이 풀리며 흰 별 셋이 되어 떼 사이로 내려앉고, 그 셋을 이은 먹 줄이 닿은 적을 한 번 더 친다 (완성의 거듭 긋기를 대신한다).
## 새 그림 없음: 글자 = SjBrushMesh (찍히는 글자의 붓 획), 별과 줄 = StarThread (성좌진 변형).
## 몸을 덮지 않는다: 자모는 찍히는 순간 앞뒤 0.1초만 몸 위, 써질 때와 떠오르는 동안은 몸 아래 층, 하늘에 다 와서 다시 위 (적 예고 테 아래).
## ㄹ은 센 적을 따라가다 찍히기 lock_before초 전에 못박는다 (비키면 빗나간다). 그리기 = 글자마다 둘 (먹 테, 획) + 먹 줄 + 빛.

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
var linked := 0                    # 이어진 줄 수
var hits := 0
var _t := 0.0
var _home := Vector2.ZERO          # 고른 때의 센 적 자리 (여기서 PICK 안에서만 따라간다)
var _done := {}
var _lined := {}
var _pics: Array[MeshInstance2D] = []
var _over := PackedInt32Array()
var _light: Node2D


static func spawn(p_ctx: SkillContext, p_eff: SynergyStarLetters, p_foe: Enemy, foes: Array[Enemy], p_unit: int) -> StarLettersFx:
	var fx := StarLettersFx.new()
	fx.ctx = p_ctx
	fx.eff = p_eff
	fx.foe = p_foe
	fx.unit = p_unit
	fx._home = p_foe.global_position
	fx.spots = p_eff.seats(foes, fx._home)
	p_ctx.add_to_world(fx, Vector2.ZERO)
	SjBrushMesh.under(fx)  # 땅의 글자가 몸 아래에 놓이는 자리
	fx.z_as_relative = false
	fx.z_index = 5  # 별과 줄은 몸 위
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


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	var last := spots.size() - 1
	if _t < stamp_at(last) - eff.lock_before:
		_track(last)
	if struck == 0 and _t >= stamp_at(0):
		_seat_sky()
	while struck <= last and _t >= stamp_at(struck):
		_stamp(struck)
		struck += 1
	if stars.is_empty() and _t >= part_at():
		_seat_stars()
	while linked < last and _t >= line_at(linked):
		_line(linked)
		linked += 1
	for i in _pics.size():
		_show(i)
	queue_redraw()
	_light.queue_redraw()
	if _t >= over_at() + eff.fade:
		queue_free()


## 센 적을 따라간다. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track(i: int) -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		foe = StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(spots[i], eff.near), _home))
	if foe:
		spots[i] = _home + (foe.global_position - _home).limit_length(StrongestFoe.PICK)


## 글자가 모일 하늘을 정한다 (한 번): 센 적의 머리 위.
func _seat_sky() -> void:
	var tall := 90.0
	var wide := 40.0
	if is_instance_valid(foe):
		tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 200.0)
		wide = foe.body_radius * EnemySprite.look(foe)
	sky = eff.sky(spots[-1] + Vector2(0, -tall), wide, CameraView.rect(get_viewport()) if is_inside_tree() else Rect2())


## 별이 앉을 자리를 정한다 (획이 풀릴 때, 닿기 part초 전): 서로 떨어진 적들의 발밑, 모자라면 자모가 찍힌 자리. 왼쪽부터 가까운 차례로 잇는다.
func _seat_stars() -> void:
	var feet := PackedVector2Array()
	for en in StrongestFoe.fair(ctx.enemies_in_radius(spots[-1], StrongestFoe.PICK), spots[-1]):
		if en.health.is_alive() and en.global_position.distance_to(ctx.player.global_position) >= eff.star_clear:
			feet.append(en.global_position)
	var out := StarPopFx.spread(feet, eff.apart, spots.size())
	for p in spots:
		if out.size() < spots.size():
			out.append(p)
	stars = StarPopFx.chain(out)


func _stamp(i: int) -> void:
	for en in ctx.enemies_in_radius(spots[i], eff.sizes[i] * 0.5):
		var id := en.get_instance_id()
		if _done.has(id) or not en.health.is_alive() or (en == foe and i != spots.size() - 1):  # 센 적의 몫은 ㄹ
			continue
		_done[id] = true
		_hit(en, eff.hits[i], en == foe, en.global_position - spots[i])
	ctx.shake(eff.shakes[i])
	_sound(eff.stamp_sfx[i], eff.pitches[i])


## 줄 i가 다 이어진 순간: 그 줄에 닿은 적을 한 번 (세 별의 줄 전체에서 한 적은 한 번만).
func _line(i: int) -> void:
	for en in ctx.enemies_near_segment(stars[i], stars[i + 1], eff.line_reach):
		var id := en.get_instance_id()
		if _lined.has(id) or not en.health.is_alive():
			continue
		_lined[id] = true
		_hit(en, eff.line_hit * (eff.line_boss if CritterSwat.is_boss_tier(en) else 1.0), false,
			en.global_position - Geometry2D.get_closest_point_to_segment(en.global_position, stars[i], stars[i + 1]))
	_sound(eff.line_sfx, eff.line_pitch + 0.12 * i)


func _hit(en: Enemy, k: float, last: bool, out: Vector2) -> void:
	if not JeongForms.strike(ctx, en, maxi(roundi(unit * k), 1), last):
		return
	hits += 1
	if not CritterSwat.is_boss_tier(en) and en != foe and en.health.is_alive() and en.launch and not en.launch.active():
		ComboSteps.launch(en, out.normalized() if out.length_squared() > 0.01 else Vector2.UP, eff.push_px)


static func _sound(kind: StringName, pitch: float) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play_db(kind, 0.0, pitch)


## 하늘로 오른 정도 0~1 (처음에 빠르게 몸을 벗어난다).
func risen(i: int) -> float:
	var k := clampf((_t - stamp_at(i) - eff.press) / eff.rise, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


## 획이 풀려 별이 되어 가는 정도 0~1.
func parted() -> float:
	var k := clampf((_t - part_at()) / eff.part, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func seat(i: int) -> Vector2:
	return sky + eff.layout[i] * eff.sky_scale


## 지금 자모(또는 그것이 풀린 별) i의 자리.
func place(i: int) -> Vector2:
	var at := spots[i].lerp(seat(i), risen(i))
	return at.lerp(stars[i] - Vector2(0, eff.star_lift), parted()) if not stars.is_empty() else at


## 지금 몸 위에 그리나.
func over(i: int) -> bool:
	var since := _t - stamp_at(i)
	return since > -PRESS and since < eff.press or risen(i) >= CLEAR


func _show(i: int) -> void:
	var pic := _pics[i]
	var age := _t - stamp_at(i) + eff.write
	var gone := clampf(parted() * 1.6, 0.0, 1.0)
	pic.visible = age > 0.0 and gone < 1.0
	if not pic.visible:
		return
	pic.position = place(i)
	pic.scale = Vector2.ONE * lerpf(1.0, eff.sky_scale, risen(i)) * lerpf(1.0, 0.3, gone)
	var heat := maxf(exp(-(age - eff.write) * 7.0) if age >= eff.write else 0.0, maxf(gone, risen(i) * eff.sky_heat))  # 별에 가까울수록 희게
	for m: ShaderMaterial in [pic.material, (pic.get_child(0) as MeshInstance2D).material]:
		m.set_shader_parameter("age", age)
		m.set_shader_parameter("heat", heat)
		m.set_shader_parameter("gone", gone * 0.8)  # 획이 결을 따라 풀린다
	var up := 1 if over(i) else 0
	if up != _over[i]:
		_over[i] = up
		pic.z_as_relative = false
		var f := Feedback.instance
		pic.z_index = 5 if up == 1 or f == null or f.feel == null else f.feel.skill_art_z


## 별자리 전체의 진하기 (끝에서 스러진다).
func shown() -> float:
	return 1.0 - clampf((_t - over_at()) / eff.fade, 0.0, 1.0)


## 앞 별에서 뒤 별로 이어진 줄들.
func _lines(px: float, c: Color) -> StarThread:
	var out := StarThread.new()
	for i in stars.size() - 1:
		var k := clampf((_t - line_at(i)) / eff.link + 1.0, 0.0, 1.0)
		if k <= 0.0:
			break
		var a := place(i)
		var b := place(i + 1)
		var side := (b - a).orthogonal() * eff.bow * (1.0 if i % 2 == 0 else -1.0)
		var way := PackedVector2Array()
		for q in 9:
			var h := k * q / 8.0
			way.append(a.lerp(b, h) + side * sin(PI * h))
		out.line(way, px, Color(c, c.a * shown()))
	return out


func _draw() -> void:
	_lines(eff.ink_px, StarThread.INK).flush(self, StarThread.LINE)


func _draw_light(c: Node2D) -> void:
	_lines(eff.core_px, Color(StarThread.WHITE, eff.core_alpha)).flush(c, StarThread.LINE)
	var out := StarThread.new()
	var born := clampf(parted() * 2.0, 0.0, 1.0)
	for i in stars.size():
		var pop := exp(-maxf(_t - star_at(), 0.0) * 10.0) if _t >= star_at() else 0.0
		out.dot(place(i), eff.star_px * (1.0 + pop), born * shown())
	out.flush(c, StarThread.glow())
