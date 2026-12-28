class_name SynergyEcho
extends SynergyEffect
## 이어 치기 짝: trigger_skill(예: 반격)이 나간 뒤 window초 안에 echo_skill(예: 해룡참 4타 마무리)을 내면,
## echo_delay초 뒤 같은 기술이 그 자리(영웅 둘레)에서 한 번 더 휘감는다 (피해 × echo_mult). 창 하나에 한 번.
## 예: 순신 노도 마무리 (반격 · 노도 + 해룡참 · 마무리 베기). 새 공격을 만들지 않고 그 기술의 cast를 다시 쓴다.

@export var trigger_skill: StringName = &""
@export var echo_skill: StringName = &""
@export var window: float = 3.0
@export var echo_delay: float = 0.3
@export var echo_mult: float = 0.6
## 이어 칠 때 영웅 위에 띄울 글 (비면 없음).
@export var echo_label: String = ""
@export var color: Color = Color(0.55, 0.85, 1.0)


func _key() -> StringName:
	return StringName("syn_echo_" + String(trigger_skill) + "_" + String(echo_skill))


func on_cast(ctx: SkillContext, charge: float) -> SkillRun:
	if ctx.skill == null or ctx.player == null:
		return null
	var now := SynergyMark.now()
	if ctx.skill.id == trigger_skill:
		ctx.player.set_meta(_key(), now + window)
		return null
	if ctx.skill.id != echo_skill or float(ctx.player.get_meta(_key(), -1.0)) < now:
		return null
	ctx.player.set_meta(_key(), -1.0)  # 창 하나에 한 번
	if ctx.fx and echo_label != "":
		ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), echo_label, color)
	return EchoRun.new(ctx, TapCombo.scaled_def(ctx.skill, echo_mult), charge, echo_delay)


## 이어 친 기술임을 알리는 이름표 (영웅 자신의 진행을 끊지 않게 하는 기술이 본다, 예: 순신 칼바람).
const META_ECHO := &"echo_call"


## def를 낼 새 판: 마무리 칼 박힘 등 원래 시전 상태를 나누지 않는다.
static func fresh(from: SkillContext, def: SkillDef) -> SkillContext:
	var c := SkillContext.new()
	c.player = from.player
	c.world = from.world
	c.fx = from.fx
	c.projectile_scene = from.projectile_scene
	c.enemy_source = from.enemy_source
	c.hit_stop_enabled = from.hit_stop_enabled
	c.skill = def
	c.set_meta(META_ECHO, true)
	return c


## delay초 기다렸다가 def를 한 번 더 내고, 그 진행을 끝까지 굴린다.
class EchoRun extends SkillRun:
	var _ctx: SkillContext
	var _def: SkillDef
	var _charge: float
	var _wait: float
	var _run: SkillRun
	var _gen := 0  ## 부른 때의 구역

	func _init(p_ctx: SkillContext, p_def: SkillDef, p_charge: float, p_wait: float) -> void:
		_ctx = p_ctx
		_def = p_def
		_charge = p_charge
		_wait = p_wait
		_gen = CastLife.zone_of(p_ctx)
		announce_hits = 0  # 불린 기술의 끝은 따로 알리지 않는다 (불러 준 기술의 발동 알림이 한 번 더 나가던 것)

	## 구역을 넘길 때: 기다리는 중이든 나가는 중이든 그만둔다 (새 구역에서 다시 나오지 않게). 쿨타임은 돌려주지 않는다 (unfired 거짓).
	func cancel() -> bool:
		if _run != null:
			_run.cancel()
		finished = true
		cancelled = true
		return true

	func tick(delta: float) -> bool:
		if finished:
			return true
		if _ctx.player == null or not is_instance_valid(_ctx.player) or _ctx.player.is_dead():
			cancel()  # 기다리는 중이든 휘감는 중이든 영웅이 쓰러지면 멈춘다 (진행도 같이, 끝 알림 없이)
			return true
		if CastLife.over(_ctx, _gen):  # 구역을 넘기면 옛 자리에서 다시 나오지 않는다
			cancel()
			return true
		if _run == null:
			_wait -= delta
			if _wait > 0.0:
				return false
			_run = _def.cast(SynergyEcho.fresh(_ctx, _def), _charge)
		finished = _run.tick(delta)
		hits = _run.hits
		return finished
