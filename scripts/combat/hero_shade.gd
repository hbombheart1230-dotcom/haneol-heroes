class_name HeroShade
extends ShadowMirror
## 순신의 분신 (32, 파도격 몰아치기 '되짚어 베기'): 영웅이 내닫기를 시작한 자리에 푸른 몸이 나타나 지나온 길을 달려 영웅을 앞질러 가고,
## 물길 앞쪽 가장 센 적 앞에서 한 숨 쉰 뒤 초승달 한 획으로 크게 한 번 벤다. 옅어져 사라진다.
## 명량 그림자 사본(ShadowMirror)의 몸 적기를 빌려 쓰되 (_snap) 영웅 뒤를 따르지 않는다: 영웅과 겹치지 않고, 적의 검은 먹 그림자와 갈리게 밝은 푸른 몸 + 물빛 붓 테.
## 박자: 나타남 → 달림 → 베기 앞 한 숨 → 크게 베기 → 마무리하며 바로 옅어짐 (0.75초).

const STRONG_K := 1.8
const APPEAR := 0.1
const RUN := 0.3
const BREATH := 0.1
const FADE := 0.1       ## 베는 동작의 끝 이만큼 동안 옅어진다 (다 벤 뒤 멀뚱히 서 있지 않는다, 37)
const CUT := 0.25       ## 베는 동작이 흐르는 시간
const GAP := 70.0       ## 벨 때 영웅과 최소 이만큼(px) 떨어진다
const APART := 100.0    ## 멈춰 벨 때 몸 그림은 영웅에게서 이만큼(px) 떨어져 보인다 (그림만: 벨 자리는 _pos 그대로, 37)
const SHIFT := 50.0     ## 그렇게 옮기는 가장 큰 몫 (px)
const SWING: SwingStripData = preload("res://data/heroes/look/yi_swing_shade.tres")  ## 베는 획의 박자 (맞기 0.12초 앞부터, 38)
const WAVE: Texture2D = preload("res://assets/vfx/wave_band.png")  ## 파도격의 잿빛 물결 띠 그대로 (쪽빛 띠는 옆의 물보라·분신과 따로 놀았다, 메인 12-30)
const STROKE_W := 96.0  ## 획 굵기 (px)
const NEAR_HERO := 160.0  ## 획 가운데에서 이 안(px)에 영웅이 있으면 그 몸을 획 위에 그린다
const STROKE_FROM := 0.42  ## 물결 띠에서 굵은 몸이 시작하는 몫
const STAND := 65.0     ## 적 앞에 서는 거리
const STRONG_SIDE := 260.0  ## 센 적은 길 옆으로 이만큼(px)까지도 고른다
const REACH := 150.0    ## 물길 끝 너머로 찾는 거리
const BODY := Color(0.17, 0.2, 0.34, 0.92)   ## 먹빛이 바탕인 몸 (곱해 그린다: 갑옷 무늬는 어렴풋, 명량 적 그림자처럼 어둡고 덜 선명하게)
const EDGE := Color(0.45, 0.78, 1.0, 0.7)  ## 남색·물빛은 가장자리 테에만

var ctx: SkillContext
var dmg := 10
var width := 90.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _dir := Vector2.UP
var _off := Vector2.ZERO  # 몸 그림만 더 떨어지는 몫
var _foe: Enemy
var _pos := Vector2.ZERO
var skill: PadoSkill
var _cut := false
var _drew := false
var _traced := false
var _cut_t := 0.0
var _tex: Texture2D
var _rect := Rect2()
var _xf := Transform2D.IDENTITY
var _alpha := 0.0


## a→dir 방향 물길(길이 length, 폭 width)에서 분신이 설 자리와 벨 적. 순수 (시험용): [서는 자리, 적 or null].
static func plan(a: Vector2, dir: Vector2, length: float, width: float, hero: Vector2, foes: Array) -> Array:
	var best: Enemy = null
	for e in foes:
		if e == null or not is_instance_valid(e):
			continue
		var rel: Vector2 = e.global_position - a
		var along := rel.dot(dir)
		var side := absf(rel.dot(dir.orthogonal()))
		var strong := StrongestFoe.rank(e) >= 1  # 대장·중장·정예는 길 옆에 있어도 먼저 벤다 (졸병 떼에 가려 약해지지 않게, 메인 12-27)
		if along < 0.0 or along > length + REACH or side > width * 0.5 + (STRONG_SIDE if strong else 40.0):
			continue
		if best == null or (strong and StrongestFoe.rank(best) < 1) or (strong == (StrongestFoe.rank(best) >= 1) and e.health.max > best.health.max):
			best = e
	var stand := a + dir * (length + 40.0)
	if best != null:
		stand = best.global_position - dir * STAND
	if stand.distance_to(hero) < GAP:  # 영웅과 몸 하나 이상 떨어지게 앞으로 민다
		stand = hero + dir * GAP
	return [stand, best]


## 점을 화면 안(가장자리 40px 안쪽)으로. 카메라가 없으면 그대로 (시험·시뮬).
static func clamp_view(p: Vector2, c: SkillContext) -> Vector2:
	var vp := c.player.get_viewport() if c != null and c.player != null and c.player.is_inside_tree() else null
	if vp == null or vp.get_camera_2d() == null:
		return p
	var r := CameraView.rect(vp).grow(-40.0)
	return Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))


## 영웅이 a에서 dir로 내달린 직후 부른다.
static func spawn(c: SkillContext, a: Vector2, dir: Vector2, length: float, w: float, damage: int, d: MirrorCopyData, sk: PadoSkill = null) -> HeroShade:
	if c == null or c.player == null or not c.player.is_inside_tree() or d == null:
		return null
	var s := HeroShade.new()
	s.data = d
	s.skill = sk
	s.ctx = c
	s.player = c.player
	s.dmg = damage
	s.width = w
	s._dir = dir
	s._from = a
	var p := plan(a, dir, length, w, c.player.global_position + dir * length, StrongestFoe.in_sight(c.enemies()))
	s._to = clamp_view(p[0], c)  # 서는 자리도 화면 안
	s._foe = p[1]
	s._pos = a
	s.z_index = 3
	TickDelay.hold(s, c.player.get_parent())
	c.player.get_parent().add_child(s)
	return s


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or ctx == null:
		queue_free()
		return
	_t += delta
	if _t < 0.12:
		_snap(delta)  # 몸 그림 한 장을 (달리는 자세) 적어 둔다
		if not _snaps.is_empty():
			var sn: Array = _snaps.back()
			_tex = sn[2]
			_rect = sn[3]
			_xf = sn[1]
	var run_t := _t - APPEAR
	var prev := _pos
	if run_t > 0.0:
		var k := clampf(run_t / RUN, 0.0, 1.0)
		_pos = _from.lerp(_to, 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k))  # 달려 나가 멈춘다
		if k < 1.0:  # 멈출 때까지만 영웅을 본다: 그 뒤 영웅이 움직여도 몸이 밀려 다니지 않는다
			_off = _off.lerp(apart(_to, player.global_position, _dir), minf(delta * 14.0, 1.0))
		if k >= 1.0 and not _traced:  # 달려온 길 한 줄: 파도격 물결 띠 (발 뒤 물길 자국)
			_traced = true
			if skill != null and skill.vfx_impact and skill.vfx_impact.strip:
				YiSwingStroke.strip(ctx, skill.vfx_impact.strip, _from, _to, 18.0, 0.4, 0.0, 0.5)
		if run_t >= RUN + BREATH - SWING.peak_t() and not _drew:
			_stroke()
		if run_t >= RUN + BREATH and not _cut:
			_slash()
	_alpha = clampf(_t / APPEAR, 0.0, 1.0) * clampf((APPEAR + RUN + BREATH + CUT - _t) / FADE, 0.0, 1.0)
	queue_redraw()
	if _t > APPEAR + RUN + BREATH + CUT:
		queue_free()


## 분신이 벨 수 있는가: 시전이 멈추지 않았고 영웅이 살아 있다 (BladeLineFly._pierce와 같은 규칙).
static func can_cut(c: SkillContext, p: Player) -> bool:
	return c != null and not c.stopped and p != null and is_instance_valid(p) and not p.is_dead()


## 순신의 붓 획 하나: 맞을 자리(_to 앞, 지름 180)를 가로질러 맞기 앞서 그어지기 시작해 맞는 순간 가장 진하다. 적 몸 위에.
## 획은 맞은 뒤에야 나타났고, 띠의 실 같은 앞 절반까지 늘여 써서 맞는 폭의 반도 안 보였다 (38).
func _stroke() -> void:
	_drew = true
	if skill == null or not skill.vfx_impact or not can_cut(ctx, player):
		return
	var c := _to + _dir * 55.0
	var side := _dir.orthogonal() * 90.0
	var arc := YiArcStroke.cut(ctx, WAVE, SWING, c - side, c + side, 90.0, _dir, STROKE_W)
	if arc != null:
		arc.tex_from = STROKE_FROM
		arc._ctx = ctx  # 맞기 전에 쓰러지거나 끊기면 획도 0.15초에 걷힌다 (안 맞는 획이 남지 않게)
		arc.z_index = z_index + 1
		if player.global_position.distance_to(c) < NEAR_HERO:  # 획이 영웅 몸 뒤로 지나간다 (몸을 덮었다, 38)
			player.art_over_left = SWING.life()


## 베는 순간: 앞쪽 적을 치고, 가장 센 적에게 STRONG_K배.
func _slash() -> void:
	_cut = true
	_cut_t = _t
	if not can_cut(ctx, player):
		return  # 영웅이 쓰러졌거나 시전이 끊겼다: 베지 않고 옅어진다
	var c := _pos + _dir * 55.0
	for en in ctx.enemies_in_radius(c, 90.0):
		if en.health.is_alive():
			var k := (skill.shade_strong_k if skill != null and skill.shade_strong_k > 0.0 else STRONG_K) if en == _foe and StrongestFoe.rank(en) >= 1 else (skill.shade_crowd_k if skill != null else 1.0)
			ctx.hit(en, maxi(roundi(dmg * k), 1))


## 지금 박자에 맞는 몸 그림: 달릴 때 내닫기 자세, 한 숨엔 평타 치켜든 칸, 벨 땐 내려침 → 마무리 칸 (구운 칸, ShadowMirror._baked와 같은 시트). 없으면 적어 둔 한 장.
func _pose() -> Texture2D:
	var sheet := player.hero.sprite_sheet if player.hero else null
	if sheet == null:
		return _tex
	var run_t := _t - APPEAR
	var anim := "dash"
	var p := clampf(run_t / RUN, 0.0, 1.0)
	if run_t >= RUN and not _cut:  # 한 숨: 치켜듦
		anim = "attack"
		p = clampf((run_t - RUN) / BREATH, 0.0, 1.0) * 0.35
	elif _cut:  # 내려침 → 마무리
		anim = "attack"
		p = 0.35 + 0.65 * clampf((_t - _cut_t) / CUT, 0.0, 1.0)
	var i := sheet.anim_names.find(anim)
	if i < 0:
		return _tex
	var n := maxi(sheet.frame_count(anim), 1)
	return sheet.frame_texture(anim, sheet.dir_index(_dir), mini(int(p * n), n - 1))


## 몸 그림을 영웅에게서 더 떼어 놓는 몫 (순수): 설 자리 at에서 APART만큼, 다만 벨 자리와 너무 멀지 않게 SHIFT까지만. 겹쳐 서면 달려온 쪽(dir 반대)으로.
static func apart(at: Vector2, hero: Vector2, dir: Vector2) -> Vector2:
	var off := at - hero
	var far := off.length()
	return (off / far if far > 1.0 else -dir) * clampf(APART - far, 0.0, SHIFT)


func _draw() -> void:
	var pose := _pose()
	if pose == null or _alpha <= 0.0:
		return
	var xf := _xf
	xf.origin = _pos + _off * pow(clampf((_t - APPEAR) / RUN, 0.0, 1.0), 2.0)  # 달리는 동안 서서히 벌어진다
	draw_set_transform_matrix(get_global_transform().affine_inverse() * xf)
	var lift := 0.0
	if not _cut and _t - APPEAR >= RUN:  # 베기 앞 한 숨: 몸을 살짝 치켜든다
		lift = 6.0
	var col := Color(BODY.r, BODY.g, BODY.b, BODY.a * _alpha)
	var r := Rect2(_rect.position - Vector2(0.0, lift), _rect.size)
	for o in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3)]:  # 가장자리 테: 비껴 세 겹 (몸은 위에 먹빛으로)
		draw_texture_rect(pose, Rect2(r.position + o, r.size), false, Color(EDGE.r, EDGE.g, EDGE.b, 0.4 * _alpha))
	draw_texture_rect(pose, r, false, col)
	draw_set_transform_matrix(Transform2D.IDENTITY)
