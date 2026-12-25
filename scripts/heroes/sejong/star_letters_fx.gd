class_name StarLettersFx
extends Node2D
## 짝패 '별이 된 글자'의 그림과 한 방 (32): 큰 글자 셋이 한 박자에 하나씩 획이 모여 땅에 찍혀 '별' 한 글자가 되고, 잠깐 머문 뒤 차례로 오그라들며 떠올라 흰 별이 되고,
## 앞 별에서 뒤 별로 먹 선이 이어져 작은 별자리가 된다. 새 그림 없음: 글자 = SjBrushMesh (찍히는 글자의 붓 획), 별과 줄 = StarThread (성좌진 변형).
## 맞는 곳 = 찍힌 글자의 크기. 짜임은 첫 글자가 찍히기 lock_before초 전에, 센 적의 글자는 저마다 찍히기 lock_before초 전에 (slack 안에서만 따라가다) 못박는다 (비키면 빗나간다).
## 땅의 글자는 몸 아래 층, 찍히는 순간부터 몸 위 (떼 속에서도 '별'로 읽히게) (적 예고 테 아래). 그리기 = 글자마다 둘 (먹 테, 획) + 먹 선 + 빛.

const PRESS := 0.08  ## 찍히기 이만큼 전부터 몸 위 (초)

var ctx: SkillContext
var eff: SynergyStarLetters
var spots := PackedVector2Array()  # 글자 자리 (세계)
var unit := 1                      # 정음진 글자 한 타의 피해
var foe: Enemy
var main := 2                      # 센 적에게 찍히는 글자
var _seat := Vector2.ZERO          # 그 글자의 짜임 자리 (못박은 뒤)
var struck := 0                    # 찍힌 글자 수
var hits := 0
var _t := 0.0
var _home := Vector2.ZERO          # 고른 때의 센 적 자리 (여기서 PICK 안에서만 따라간다)
var _done := {}
var _pics: Array[MeshInstance2D] = []
var _over := PackedInt32Array()
var _light: Node2D


static func spawn(p_ctx: SkillContext, p_eff: SynergyStarLetters, p_foe: Enemy, p_unit: int) -> StarLettersFx:
	var fx := StarLettersFx.new()
	fx.ctx = p_ctx
	fx.eff = p_eff
	fx.foe = p_foe
	fx.unit = p_unit
	fx._home = p_foe.global_position
	fx.main = p_eff.main_letter(fx._home, CameraView.rect(p_foe.get_viewport()))
	fx.spots.resize(p_eff.word.length())
	fx._place(fx._home)
	p_ctx.add_to_world(fx, Vector2.ZERO)
	SjBrushMesh.under(fx)  # 땅의 글자가 몸 아래에 놓이는 자리
	fx.z_as_relative = false
	fx.z_index = 5  # 별과 줄은 몸 위
	fx._light = StarThread.light(fx, fx._draw_light)
	for i in fx.spots.size():
		fx._pics.append(fx._letter(i))
		fx._over.append(-1)
	return fx


## 글자 i가 찍히는 때, 별이 되는 때, 다 스러지는 때 (초).
func stamp_at(i: int) -> float:
	return eff.write + eff.beat * i


func star_at(i: int) -> float:
	return rise_at(i) + eff.rise


## 떠오르기 시작하는 때: 셋이 다 찍혀 글자로 읽힌 다음, 찍힌 차례대로.
func rise_at(i: int) -> float:
	return stamp_at(spots.size() - 1) + eff.stay + eff.rise_step * i

func over_at() -> float:
	return star_at(spots.size() - 1) + eff.link + eff.glow


## 글자 하나: 획마다 차례로 제자리에 눌러 찍힌다 (멀리서 날아오지 않는다).
func _letter(i: int) -> MeshInstance2D:
	var ch := eff.word[i]
	var n: int = JamoStrokes.STROKES[ch].size()
	var from := PackedVector4Array()
	for k in n:
		from.append(Vector4(0, -30, eff.write * 0.6 * k / n, 0.0))
	var mids := SjBrushMesh.mids(ch)
	from.resize(12)
	mids.resize(12)
	var pic := MeshInstance2D.new()
	pic.mesh = SjBrushMesh.letter(ch, 1)
	var look := {"kind": 0, "fly": eff.write * 0.4, "stamp_at": eff.write, "strokes": n, "from": from, "mids": mids,
		"size": eff.sizes[i], "thick": eff.sizes[i] * eff.thick, "age": -1.0}
	pic.material = SjBrushMesh.material(look)
	var under := MeshInstance2D.new()  # 같은 획을 더 굵은 먹으로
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
	if _t < stamp_at(main) - eff.lock_before:
		_track(_t < stamp_at(0) - eff.lock_before)
	while struck <= last and _t >= stamp_at(struck):
		_stamp(struck)
		struck += 1
	for i in _pics.size():
		_show(i)
	queue_redraw()
	_light.queue_redraw()
	if _t >= over_at() + eff.fade:
		queue_free()


## 센 적의 글자가 at에 놓이게 셋의 자리를 짠다.
func _place(at: Vector2) -> void:
	_seat = at
	for i in spots.size():
		spots[i] = at + eff.layout[i] - eff.layout[main]


## 센 적을 따라간다: 처음엔 짜임째, 첫 글자를 못박은 뒤에는 센 적의 글자만 slack 안에서. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track(whole: bool) -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		foe = StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(spots[main], eff.near if whole else eff.sizes[main] * 0.5), _home))
	if foe == null:
		return
	var to := _home + (foe.global_position - _home).limit_length(StrongestFoe.PICK)
	if whole:
		_place(to)
	else:
		spots[main] = _seat + (to - _seat).limit_length(eff.slack)


func _stamp(i: int) -> void:
	for en in ctx.enemies_in_radius(spots[i], eff.sizes[i] * 0.5):
		var id := en.get_instance_id()
		if _done.has(id) or not en.health.is_alive() or (en == foe and i != main):  # 센 적의 몫은 제 글자
			continue
		_done[id] = true
		if not JeongForms.strike(ctx, en, roundi(unit * (eff.hits[-1] if en == foe else eff.hits[i])), en == foe):
			continue
		hits += 1
		if en != foe and not CritterSwat.is_boss_tier(en) and en.health.is_alive() and en.launch and not en.launch.active():
			var out := en.global_position - spots[i]
			ComboSteps.launch(en, out.normalized() if out.length_squared() > 0.01 else Vector2.UP, eff.push_px)
	ctx.shake(eff.shakes[i])
	if Feedback.instance:
		Feedback.instance.play_db(eff.stamp_sfx[i], 0.0, eff.pitches[i])


## 떠오른 정도 0~1 (처음 느리고 끝에서 빨려 든다).
func risen(i: int) -> float:
	var k := clampf((_t - rise_at(i)) / eff.rise, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## 별 i가 앉는 자리: 글자 바로 위.
func star(i: int) -> Vector2:
	return spots[i] + Vector2(0, -eff.lift)


func _show(i: int) -> void:
	var pic := _pics[i]
	var age := _t - stamp_at(i) + eff.write
	var up := risen(i)
	pic.visible = age > 0.0 and up < 1.0
	if not pic.visible:
		return
	pic.position = spots[i].lerp(star(i), up)
	pic.scale = Vector2.ONE * lerpf(1.0, 0.16, up)
	((pic.get_child(0) as MeshInstance2D).material as ShaderMaterial).set_shader_parameter("age", age)
	var m := pic.material as ShaderMaterial
	m.set_shader_parameter("age", age)
	m.set_shader_parameter("heat", maxf(exp(-(age - eff.write) * 7.0) if age >= eff.write else 0.0, up))  # 별에 가까울수록 희게
	var over := 1 if age > eff.write - PRESS else 0
	if over != _over[i]:
		_over[i] = over
		pic.z_as_relative = false
		var f := Feedback.instance
		pic.z_index = 5 if over == 1 or f == null or f.feel == null else f.feel.skill_art_z


## 별자리 전체의 진하기 (끝에서 스러진다).
func shown() -> float:
	return 1.0 - clampf((_t - over_at()) / eff.fade, 0.0, 1.0)


## 앞 별에서 뒤 별로 이어진 줄들.
func _lines(px: float, c: Color, flash: bool) -> StarThread:
	var out := StarThread.new()
	for i in range(1, spots.size()):
		var k := clampf((_t - star_at(i)) / eff.link, 0.0, 1.0)
		if k > 0.0:
			var a := star(i - 1)
			var b := star(i)
			var side := (b - a).orthogonal() * eff.bow * (1.0 if i % 2 == 1 else -1.0)
			var way := PackedVector2Array()
			for q in 9:
				var h := k * q / 8.0
				way.append(a.lerp(b, h) + side * sin(PI * h))
			out.line(way, px, Color(c, c.a * shown() * (exp(-maxf(_t - star_at(i) - eff.link, 0.0) * 12.0) if flash else 1.0)))
	return out


func _draw() -> void:
	_lines(eff.ink_px, StarThread.INK, false).flush(self, StarThread.LINE)


func _draw_light(c: Node2D) -> void:
	_lines(eff.light_px, StarThread.WHITE, true).flush(c, StarThread.LINE)
	var out := StarThread.new()
	for i in spots.size():
		var since := _t - star_at(i)
		var born := clampf(since / 0.1 + 1.0, 0.0, 1.0)
		if born > 0.0:  # 글자가 다 오그라들기 직전에 맺혀 한 번 크게 반짝인다
			out.dot(star(i), eff.star_px * (1.0 + 1.5 * exp(-maxf(since, 0.0) * 10.0)), born * shown())
	out.flush(c, StarThread.glow())
