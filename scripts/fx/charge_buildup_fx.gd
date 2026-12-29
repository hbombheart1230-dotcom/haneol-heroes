class_name ChargeBuildupFx
extends Node2D
## 모으기 '기 모았다 쾅' 그림·소리 (ChargeBuildupData, 사용자 2026-12-08). 영웅마다 하나 (player 메타).
## 이 노드(더하기 빛, z 6 = 영웅 위): 쾅 번쩍임. 몸으로 튀는 번개는 GwStorm. 하늘(SkyDim, 섞기): 바닥 바로 위(Arena, LowHpVignette 옆)라
## 적·영웅·적 예고는 그 위에 그대로 보인다. 시간은 실제 초 (멈춤·느린 시간 중에도 차오름·번쩍임이 멈추지 않게).
## 모으는 동안 ChargeView.tick이 drive, 놓을 때 LightningSkill이 release, 끝 큰 벼락에서 boom.

const META := &"charge_buildup_fx"
enum State { CHARGE, HOLD, FADE }

var data: ChargeBuildupData
var player: Player
var state: State = State.CHARGE
var k: float = 0.0
var stage: int = 0  ## 지금 몇 칸
var _far := 1.0  ## 지금 칸에 머무는 번개 거리 배율
var sky_a: float = 0.0
var _flash_left: float = 0.0
var _hold_left: float = 0.0
var _fade_from: float = 0.0
var _fade_t: float = 0.0
var _flicker_left: float = 0.0
var _sound_left: float = 0.0
var _sky: SkyDim


## 매 물리 프레임 (ChargeView.tick): 모으는 중이면 차오르고, 모으다 그만두면(놓지 않고 끊김) 옅어진다.
static func drive(c: SkillCaster, charging: bool, ratio: float) -> void:
	var def := c.def_of(SkillCaster.Slot.CHARGE) if c else null
	var d: ChargeBuildupData = def.get("buildup") if def and "buildup" in def else null
	var fx := of(c.player) if c else null
	if charging and d and c.player.is_inside_tree() and not c.player.is_dead() 			and c.cooldown_left(SkillCaster.Slot.CHARGE) <= 0.0:  # 쿨타임이면 떼도 안 나가니 차오르지 않는다
		if fx == null:
			fx = _make(c.player, d)
		fx.charge(ratio, def.charge_scaling.stage_of(ratio) if def.charge_scaling else 0)
	elif fx and fx.state == State.CHARGE:
		fx.fade()


static func of(p: Player) -> ChargeBuildupFx:
	if p == null or not p.has_meta(META):
		return null
	var fx: Variant = p.get_meta(META)
	return fx as ChargeBuildupFx if is_instance_valid(fx) else null


## 놓은 순간 (LightningSkill.cast): 큰 벼락이 오면(boom_in > 0) 쾅(boom)까지 하늘을 붙잡고 (안전판 hold_max 실제 초),
## 아니면 바로 밝아진다. 이미 밝아지는 중이면(이어 치기 다시 시전) 건드리지 않는다.
static func release(p: Player, boom_in: float) -> void:
	var fx := of(p)
	if fx == null or fx.state == State.FADE:
		return
	if boom_in > 0.0:
		fx.state = State.HOLD
		fx._hold_left = fx.data.hold_max
	else:
		fx.fade()


## 끝 큰 벼락이 떨어진 순간: 번쩍 + 밝아지기 시작.
static func boom(p: Player) -> void:
	var fx := of(p)
	if fx:
		fx._flash_left = fx.data.flash_time
		fx.fade()


static func _make(p: Player, d: ChargeBuildupData) -> ChargeBuildupFx:
	var fx := ChargeBuildupFx.new()
	fx.process_mode = Node.PROCESS_MODE_ALWAYS  # 판이 멈추면(이김·결과) 스스로 밝아져 사라진다
	fx.data = d
	fx.player = p
	fx.z_index = 6
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = mat
	p.get_parent().add_child(fx)
	p.set_meta(META, fx)
	if d.sky_art:
		fx._sky = SkyDim.new()
		fx._sky.owner_fx = fx
		fx._sky.process_mode = Node.PROCESS_MODE_ALWAYS
		var arena := p.get_parent().get_node_or_null("Arena")
		(arena if arena else p.get_parent()).add_child(fx._sky)
		var low := arena.get_node_or_null("LowHpVignette") if arena else null
		if low:  # 낮은 체력 먹빛 바로 뒤 = 무대 위험 예고(포 줄 등)보다 아래
			arena.move_child(fx._sky, low.get_index() + 1)
	return fx


func charge(ratio: float, p_stage: int = 0) -> void:
	stage = p_stage
	state = State.CHARGE
	k = clampf(ratio, 0.0, 1.0)


func fade() -> void:
	if state != State.FADE:
		state = State.FADE
		_fade_from = sky_a
		_fade_t = 0.0


func _exit_tree() -> void:
	if is_instance_valid(_sky):
		_sky.queue_free()
	if is_instance_valid(player) and player.has_meta(META) and player.get_meta(META) == self:
		player.remove_meta(META)


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.001)
	if not is_instance_valid(player):
		queue_free()
		return
	global_position = player.global_position
	if get_tree().paused and state != State.FADE:
		fade()
	_flash_left = maxf(_flash_left - dt, 0.0)
	match state:
		State.CHARGE:
			sky_a = data.sky_max * pow(k, data.sky_curve)
			_sound(dt)
		State.HOLD:
			_hold_left -= dt
			if _hold_left <= 0.0:
				fade()
		State.FADE:
			_fade_t += dt
			sky_a = _fade_from * (1.0 - pow(clampf(_fade_t / maxf(data.fade_time, 0.001), 0.0, 1.0), 2.0))  # 쾅의 빛이 다 보이고 나서 밝아진다
			if sky_a <= 0.0 and _flash_left <= 0.0:
				queue_free()
				return
	_flicker_left -= dt
	if _flicker_left <= 0.0:
		_flicker_left = data.spark_flicker
		_scatter()
	queue_redraw()
	if is_instance_valid(_sky):
		_sky.queue_redraw()


## 차오르는 소리: 모일수록 잦고 높게.
func _sound(dt: float) -> void:
	_sound_left -= dt
	if _sound_left > 0.0 or data.rise_sfx == &"" or Feedback.instance == null:
		return
	_sound_left = lerpf(data.rise_every.x, data.rise_every.y, k)
	Feedback.instance.play(data.rise_sfx, 0.02, lerpf(data.rise_pitch.x, data.rise_pitch.y, k))


## 모으는 동안 땅에서 몸으로 튀어 오르는 번개 (GwStorm 사슬): 모일수록 많고 멀리서.
func _scatter() -> void:
	var f := Feedback.instance
	var storm := GwStorm.of(f.fx) if f and state == State.CHARGE else null
	if storm == null:
		return
	var far := data.stage_reach[mini(stage, data.stage_reach.size() - 1)] if not data.stage_reach.is_empty() else 1.0
	_far = move_toward(_far, far, data.spark_flicker * ChargeMarker.GROW) if stage > 0 else far
	for i in strands(k):
		var way := Vector2.from_angle(VfxRng.f() * TAU)
		var r := lerpf(data.spark_radius.x, data.spark_radius.y, k) * VfxRng.range_f(0.7, 1.1) * _far
		storm.arc(player.global_position + way * r * Vector2(1.0, GwStorm.SQUASH),
			player.global_position + way * 14.0 + Vector2(0, VfxRng.range_f(-70.0, -20.0)))


## 순수: 한 번에 튀는 줄기 수.
func strands(ratio: float) -> int:
	return roundi(lerpf(data.spark_count.x, data.spark_count.y, ratio))


func _draw() -> void:
	if _flash_left > 0.0 and data.sky_art:  # 화면 전체 번쩍 (화면 좌표 → 이 노드 좌표)
		draw_set_transform_matrix(global_transform.affine_inverse() * get_viewport().get_canvas_transform().affine_inverse())
		var vp := get_viewport_rect().size
		var c := Color(data.flash_color, data.flash_color.a * _flash_left / maxf(data.flash_time, 0.001))
		draw_texture_rect(data.sky_art, Rect2(-vp * 0.1, vp * 1.2), false, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 어두워지는 하늘: 바닥 바로 위에 화면만 한 먹 씻김 (화면 좌표로 그림).
class SkyDim extends Node2D:
	var owner_fx: ChargeBuildupFx

	func _draw() -> void:
		if not is_instance_valid(owner_fx) or owner_fx.sky_a <= 0.0:
			return
		var d := owner_fx.data
		draw_set_transform_matrix(global_transform.affine_inverse() * get_viewport().get_canvas_transform().affine_inverse())
		var vp := get_viewport_rect().size
		draw_texture_rect(d.sky_art, Rect2(-vp * 0.15, vp * 1.3), false, Color(d.sky_color, owner_fx.sky_a))
