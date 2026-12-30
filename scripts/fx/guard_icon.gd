class_name GuardIcon
extends Sprite2D
## 머리 위 막힘 방패 (GuardIconData, 12-17): 막는 동안 보이고 막힌 타에 뛴다. 판정은 건드리지 않는다 (그림만).
## 막는 동안 = 우두머리: 세운 것(군기)이 살아 막는 상태(BossFrame.guard) 또는 단계 무적(phase_invuln),
##             정예 이상: 정면 막기 행동(front_guard·세운 방패)이 지금 영웅 쪽을 막음 (받는 배율과 같은 판정).
## 시뮬(GameTime.clock)엔 붙이지 않는다.

const NAME := &"GuardIcon"

var _e: Enemy
var _a := 0.0
var _pulse := 0.0
var _ms := -1
var _off := Vector2.ZERO  # 적 기준 방패 자리 (화면 위 칸 피하기까지 적용한 것)


## 적이 생길 때 (EnemySprite.setup): 받을 수 있는 적에게만 하나 붙인다.
static func attach(e: Enemy) -> void:
	if not GuardIconData.enabled() or GameTime.clock.is_valid() or not eligible(e):
		return
	var g := GuardIcon.new()
	g.name = NAME
	g._e = e
	g.texture = GuardIconData.get_default().texture
	g.z_index = 6
	g.visible = false
	e.add_child(g)


static func eligible(e: Enemy) -> bool:
	if e == null or e.data == null:
		return false
	if e.data.is_boss:
		return true
	var d := GuardIconData.get_default()
	var rank := TierLookData.tier(e.data) >= d.min_tier or (d.heavies and e.data.super_armor)  # 정예 이상 · 중장(슈퍼아머)
	return rank and _front_guard(e)


static func _front_guard(e: Enemy) -> bool:
	var b := e.data.behaviour
	return b != null and (b.front_guard_deg > 0.0 or b.hold_facing)


## 지금 막는 중인가 (그림 판단만).
static func guarding(e: Enemy) -> bool:
	if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
		return false
	if e.data.is_boss:
		var f := BossFrame.of(e)
		if e.phase_invuln > 0.0 or (f and not BossBreak.broken(e) and BossFrame.guard(e, f) < 1.0):
			return true
	if not _front_guard(e) or e.brain == null:
		return false
	var to := EnemySteer.dir_to_target(e)  # 받는 배율(EnemyDamage.update_mult)과 같은 앞쪽
	return e.brain.guarded(e.attack, ShieldBlock.facing(e, e.attack.aim_dir if e.attack and e.attack.is_busy() else to), to)


static func of(e: Enemy) -> GuardIcon:
	return e.get_node_or_null(NodePath(NAME)) as GuardIcon if e and is_instance_valid(e) else null


## 이 적은 머리 위 방패로 막힘을 보이나 (몸 위 표시를 끌지).
static func shows(e: Enemy) -> bool:
	return of(e) != null


## 피해 글자에 띄울 깃발: 방패가 있는 적은 '막힘' 글자를 빼고 방패가 뛴다.
static func label_bonus(e: Enemy, bonus: int) -> int:
	return bonus & ~HitBonus.GUARD if shows(e) else bonus


## 막힌 타 한 번 (BossFrame.on_hit, EnemyDamage GUARD).
static func pulse(e: Enemy) -> void:
	var g := of(e)
	if g == null:
		return
	g._pulse = GuardIconData.get_default().pulse_time
	g._a = maxf(g._a, 0.6)  # 막 막기 시작한 타도 바로 보이게


## 방패 자리 (적 기준): 그림 머리 위. 그림 칸 위 끝(텍스처 높이 × 배율, 빈 둘레 몫 head_trim만큼 깎음) — 3D 대장 그림처럼
## 몸 반지름보다 훨씬 큰 그림도 머리 위로 (몸 반지름만 쓰면 큰 대장 어깨에 걸렸다, 12-17 낱장). 그림이 없으면 반지름으로.
static func head_y(e: Enemy, d: GuardIconData) -> float:
	return head_top(e, d) - d.gap_px - d.size_px * 0.5 - EnemyNameTag.stack(e)


## 그림 머리 위 끝 (적 기준 y).
static func head_top(e: Enemy, d: GuardIconData) -> float:
	var s := e.sprite
	if s and s.sprite_frames and s.sprite_frames.has_animation(s.animation):
		var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame) if FallPose.cells(e).is_empty() else FallPose.standing(e)
		var top := FallPose.squash(e).y  # 닿을 때 눌림은 키에 안 넣는다 (보통 1)
		if tex:
			return (s.position.y - tex.get_height() / float(e.get_meta(EnemySprite.ROOM, 1.0)) * 0.5 * absf(s.scale.y) * d.head_trim) / top
	return -e.body_radius * EnemySprite.look(e) * 3.0


## 몸 그림 반 너비 (머리 옆 자리, 크기 기준표 배율 포함).
static func half_width(e: Enemy, d: GuardIconData) -> float:
	return e.body_radius * EnemySprite.look(e) * d.hud_side_k


## 방패 자리 (화면 좌표) — 군기 줄 끝·막힌 숫자 자리.
static func global_at(e: Enemy) -> Vector2:
	var g := of(e)
	if g and g._off != Vector2.ZERO:
		return e.global_position + g._off
	return e.global_position + Vector2(0, head_y(e, GuardIconData.get_default()))


## 화면 위 칸(HUD) 피하기: 방패 위 끝이 화면 높이 × hud_frac보다 위면 머리 옆, 머리 높이로 옮긴다 (12-17 Codex '대장 방패가 HUD에 붙어
## 머리와 이어져 보이지 않음' → 메인 '머리 옆 머리 높이'). 그 자리도 위 칸에 걸리면 걸리지 않을 만큼만 내린다.
## off: 머리 위 자리, top: 머리 위 끝 y, half_w: 몸 그림 반 너비 (모두 적 기준), screen_top: off 자리 방패 위 끝의 화면 y.
static func hud_nudge(off: Vector2, top: float, half_w: float, screen_top: float, view_h: float, zoom: float, d: GuardIconData) -> Vector2:
	var limit := view_h * d.hud_frac
	if screen_top >= limit or zoom <= 0.0:
		return off
	var b := Vector2(half_w + d.size_px * 0.6, top + d.size_px * 0.5)
	var b_top := screen_top + (b.y - off.y) * zoom
	if b_top < limit:
		b.y += (limit - b_top) / zoom
	return b


const HEAD_BONES := &"head_mark_bones"


## 머리 위 표식이 설 자리 (적 기준, 방패·HeadMark 공용): 머리 위 → 화면 위로 나가면 (거인) 3D 머리뼈 바로 위 → 그래도 안 되면 머리 옆.
## 어디든 화면 옆으로는 안 나간다 (12-24: 거인은 그림 칸이 몸보다 훨씬 커서 방패가 폰 화면 오른쪽 밖에 떠 있었다).
static func spot(e: Enemy, d: GuardIconData) -> Vector2:
	var off := Vector2(0, head_y(e, d))
	var vp := e.get_viewport()
	if vp == null:
		return off
	var view := vp.get_visible_rect().size
	var ct := vp.get_canvas_transform()
	var zoom := ct.get_scale().y
	var half := d.size_px * 0.5
	var top_of := func(o: Vector2) -> float: return (ct * (e.global_position + o)).y - half * zoom
	if float(top_of.call(off)) < view.y * d.hud_frac:
		var bone := head_bone(e)
		if bone != Vector2.INF:
			bone += Vector2(0, -d.size_px * d.bone_lift)
		if bone != Vector2.INF and float(top_of.call(bone)) >= view.y * d.hud_frac:
			off = bone
		else:
			off = hud_nudge(off, head_top(e, d), half_width(e, d), top_of.call(off), view.y, zoom, d)
	var room := half * zoom + d.gap_px
	var x := (ct * (e.global_position + off)).x
	return off + Vector2((clampf(x, room, maxf(view.x - room, room)) - x) / maxf(zoom, 0.01), 0)


## 3D 몸의 머리 끝 (적 기준). 3D가 아니거나 머리뼈가 없으면 INF.
static func head_bone(e: Enemy) -> Vector2:
	var rig := EnemySprite3D.rig_of(e)
	if rig == null:
		return Vector2.INF
	var b: Live3DBonePoints = e.get_meta(HEAD_BONES) if e.has_meta(HEAD_BONES) else null
	if b == null or b.rig != rig:
		b = Live3DBonePoints.new(rig, PackedStringArray(["head_end", "Head"]))
		e.set_meta(HEAD_BONES, b)
	if not b.ready():
		return Vector2.INF
	var i := 0 if b.ids[0] >= 0 else 1
	return b.to_node(e, e, b.px(i)) * e.global_scale.abs() if b.ids[i] >= 0 else Vector2.INF


## 막힌 타 피해 숫자 (12-17 메인 '파란 숫자가 몸에 쌓임'): 막는 동안엔 몸 대신 방패 옆 한 숫자에 쌓는다 (FxLayer.stack_key).
## 숫자를 띄울 자리를 돌려주고, 쌓을 열쇠를 건다 — 띄운 뒤 number_end로 꼭 푼다.
static func number_begin(e: Enemy) -> Vector2:
	if not shows(e) or not guarding(e):
		return Vector2.INF  # 몸 자리 그대로
	FxLayer.stack_key = _key(e)
	var im := Feedback.feel_data().impact_data()
	return global_at(e) + Vector2(GuardIconData.get_default().size_px * 0.9, im.number_rise + 30.0)  # 숫자는 떠오르며 그려짐 → 다 떠오르면 방패 옆 높이 (HUD 밑으로 안 숨게)


static func number_end(e: Enemy, at: Vector2) -> void:
	if FxLayer.stack_key == 0 or at == Vector2.INF:
		FxLayer.stack_key = 0
		return
	FxLayer.tag_last_number(_key(e), at)  # 첫 숫자에 열쇠를 붙여 다음 막힌 타가 여기 쌓임
	FxLayer.stack_key = 0
	_grow_number(_key(e))


## 방패 옆 쌓인 숫자는 한 단계 큰 글씨 (보통 → 큰 타 크기, 색은 그대로 — 금빛은 큰 타·무력화 몫, 12-17 Codex '작고 흐림').
static func _grow_number(key: int) -> void:
	var fb := Feedback.instance
	var l: FxLayer = fb.fx if fb else null
	if l == null:
		return
	var im := Feedback.feel_data().impact_data()
	for f in l._fx:
		if f["kind"] == "number" and int(f.get("key", 0)) == key:
			f["size"] = maxi(int(f["size"]), im.number_size_big)


static func _key(e: Enemy) -> int:
	return e.get_instance_id() ^ 0x6A9D  # 물결 쌓기(WaveRake, 적 id)와 다른 열쇠


func _process(_delta: float) -> void:
	if _e == null or not is_instance_valid(_e):
		return
	var d := GuardIconData.get_default()
	var now := Time.get_ticks_msec()
	var dt := clampf((now - _ms) / 1000.0, 0.0, 0.1) if _ms >= 0 else 0.0  # 실제 시간 (멈춤·느려짐에 안 늘어남)
	_ms = now
	var want := 1.0 if guarding(_e) and not _e.has_meta(EnemyDeathPose.META) and not EnemyLeap.is_hidden(_e) else 0.0
	if want == 0.0 and _pulse > 0.0:
		want = 1.0  # 뛰는 동안은 남김 (막힌 그 타가 마지막이어도 보이게)
	if ShieldScreen.fronts(_e):
		want = 0.0  # 활 앞의 벽: 든 방패가 곧 표지다. 머리 위 방패는 뒤 활병의 가슴에 겹쳐 활병이 막는 것처럼 보였다 (12-30)
	_a = move_toward(_a, want, dt / maxf(d.fade_time, 0.01))
	_pulse = maxf(_pulse - dt, 0.0)
	visible = _a > 0.01
	if not visible:
		return
	var inv := Vector2.ONE / _e.global_scale.abs().max(Vector2(0.01, 0.01))
	_off = spot(_e, d)
	var k := sin(PI * (1.0 - _pulse / maxf(d.pulse_time, 0.01))) if _pulse > 0.0 else 0.0
	var s := d.size_px / maxf(float(texture.get_width()), 1.0) * (1.0 + (d.pulse_scale - 1.0) * k)
	scale = Vector2(s, s) * inv
	position = _off * inv
	var b := 1.0 + (d.pulse_bright - 1.0) * k
	modulate = Color(b, b, b, d.alpha * _a)
