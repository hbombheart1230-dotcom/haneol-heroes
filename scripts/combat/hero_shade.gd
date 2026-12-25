class_name HeroShade
extends ShadowMirror
## 순신의 분신 (32, 파도격 몰아치기 '되짚어 베기'): 영웅이 내닫기를 시작한 자리에 푸른 몸이 나타나 지나온 길을 달려 영웅을 앞질러 가고,
## 물길 앞쪽 가장 센 적 앞에서 한 숨 쉰 뒤 초승달 한 획으로 크게 한 번 벤다. 옅어져 사라진다.
## 명량 그림자 사본(ShadowMirror)의 몸 적기를 빌려 쓰되 (_snap) 영웅 뒤를 따르지 않는다: 영웅과 겹치지 않고, 적의 검은 먹 그림자와 갈리게 밝은 푸른 몸 + 물빛 붓 테.
## 박자: 나타남 → 달림 → 베기 앞 한 숨 → 크게 베기 → 옅어짐 (약 0.8초).

const STRONG_K := 1.8
const APPEAR := 0.1
const RUN := 0.3
const BREATH := 0.1
const FADE := 0.1
const CUT := 0.25       ## 베는 동작이 흐르는 시간
const GAP := 70.0       ## 벨 때 영웅과 최소 이만큼(px) 떨어진다
const STAND := 65.0     ## 적 앞에 서는 거리
const REACH := 150.0    ## 물길 끝 너머로 찾는 거리
const BODY := Color(0.36, 0.46, 0.82, 0.92)   ## 깊은 먹남색 몸 (곱해 그린다: 갑옷 무늬가 산다, 순신 갑옷 남색보다 어둡게)
const EDGE := Color(0.5, 0.85, 1.0, 0.7)  ## 테만 물빛

var ctx: SkillContext
var dmg := 10
var width := 90.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _dir := Vector2.UP
var _foe: Enemy
var _pos := Vector2.ZERO
var skill: PadoSkill
var _cut := false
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
		if along < 0.0 or along > length + REACH or side > width * 0.5 + 40.0:
			continue
		if best == null or e.health.max > best.health.max:
			best = e
	var stand := a + dir * (length + 40.0)
	if best != null:
		stand = best.global_position - dir * STAND
	if stand.distance_to(hero) < GAP:  # 영웅과 몸 하나 이상 떨어지게 앞으로 민다
		stand = hero + dir * GAP
	return [stand, best]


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
	var p := plan(a, dir, length, w, c.player.global_position + dir * length, c.enemies())
	s._to = p[0]
	s._foe = p[1]
	s._pos = a
	s.z_index = 3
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
		if k < 1.0 and _pos.distance_to(prev) > 3.0:
			Feedback.vfx_stroke(prev, _pos - (_pos - prev).normalized() * 60.0, 10.0, 0.25, Color(EDGE, 0.5))  # 뒤로 끌리는 붓결
		if run_t >= RUN + BREATH and not _cut:
			_slash()
	_alpha = clampf(_t / APPEAR, 0.0, 1.0) * clampf((APPEAR + RUN + BREATH + CUT + FADE - _t) / FADE, 0.0, 1.0)
	queue_redraw()
	if _t > APPEAR + RUN + BREATH + CUT + FADE:
		queue_free()


## 순신의 붓 획 하나 (파도격과 같은 물결 띠 그림·SwingStrip) — 발 앞쪽을 가로질러 긋고, 가장 센 적에게 STRONG_K배.
func _slash() -> void:
	_cut = true
	_cut_t = _t
	var c := _pos + _dir * 55.0
	var side := _dir.orthogonal() * 85.0
	if skill != null and skill.brush_swing and skill.vfx_impact and skill.vfx_impact.strip:
		YiSwingStroke.paint(ctx, skill.brush_swing, skill.vfx_impact.strip, c - side, c + side, 46.0, 0.9)
	else:
		Feedback.vfx_stroke(c - side, c + side, 24.0, 0.3, Color(0.85, 0.96, 1.0, 0.9))
	for en in ctx.enemies_in_radius(c, 90.0):
		if en.health.is_alive():
			ctx.hit(en, roundi(dmg * (STRONG_K if en == _foe else 1.0)))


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


func _draw() -> void:
	var pose := _pose()
	if pose == null or _alpha <= 0.0:
		return
	var xf := _xf
	xf.origin = _pos
	draw_set_transform_matrix(get_global_transform().affine_inverse() * xf)
	var lift := 0.0
	if not _cut and _t - APPEAR >= RUN:  # 베기 앞 한 숨: 몸을 살짝 치켜든다
		lift = 6.0
	var col := Color(BODY.r, BODY.g, BODY.b, BODY.a * _alpha)
	var r := Rect2(_rect.position - Vector2(0.0, lift), _rect.size)
	draw_texture_rect(pose, Rect2(r.position + Vector2(0, 2), r.size), false, Color(EDGE.r, EDGE.g, EDGE.b, 0.3 * _alpha))  # 물빛 테 (살짝 비껴 한 겹)
	draw_texture_rect(pose, r, false, col)
	draw_set_transform_matrix(Transform2D.IDENTITY)
