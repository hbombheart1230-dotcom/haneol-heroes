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


## delay초 기다렸다가 def를 한 번 더 내고, 그 진행을 끝까지 굴린다.
class EchoRun extends SkillRun:
	var _ctx: SkillContext
	var _def: SkillDef
	var _charge: float
	var _wait: float
	var _run: SkillRun

	func _init(p_ctx: SkillContext, p_def: SkillDef, p_charge: float, p_wait: float) -> void:
		_ctx = p_ctx
		_def = p_def
		_charge = p_charge
		_wait = p_wait

	const HOLD_MAX := 1.5

	## 불릴 기술이 칼바람인데 영웅의 칼바람이 아직 진행 중인가.
	func _storm_busy() -> bool:
		if not (_def is BladeStormSkill) or not _ctx.player.has_meta(&"yi_storm_run"):
			return false
		var r := _ctx.player.get_meta(&"yi_storm_run") as SkillRun
		return r != null and not r.finished

	func tick(delta: float) -> bool:
		if finished:
			return true
		if _ctx.player == null or not is_instance_valid(_ctx.player) or _ctx.player.is_dead():
			finished = true  # 기다리는 중이든 휘감는 중이든 영웅이 쓰러지면 멈춘다
			return true
		if _run == null:
			_wait -= delta
			if _wait > 0.0:
				return false
			if _storm_busy() and _wait > -HOLD_MAX:  # 칼바람은 새로 열면 진행 중인 칼바람을 끊는다 (짝패가 본 기술을 지우지 않게 끝나길 기다린다)
				return false
			var c := SkillContext.new()  # 새 판: 마무리 칼 박힘 등 원래 시전 상태를 나누지 않는다
			c.player = _ctx.player
			c.world = _ctx.world
			c.fx = _ctx.fx
			c.projectile_scene = _ctx.projectile_scene
			c.enemy_source = _ctx.enemy_source
			c.hit_stop_enabled = _ctx.hit_stop_enabled
			c.skill = _def
			_run = _def.cast(c, _charge)
		finished = _run.tick(delta)
		hits = _run.hits
		return finished
