class_name WaveBlades
extends SynergyEffect
## 짝패 '물결 탄 칼바람' (32, 메인 12-26): 파도격이 밀려간 끝에서 큰 초승달 셋이 같은 길을 타고 차례로 쓸고 나간다.
## 칼바람 기술을 다시 부르지 않는다 (둘레를 도는 칼 없음). 그림과 맞음은 WaveBladeFx 하나가 같은 틀에 한다.

@export var trigger_slot: StringName = &"dash"
@export var look: WaveBladeData
## 한 번 나가면 이만큼은 다시 안 나간다 (초).
@export var lock: float = 2.4
@export var label: String = ""
@export var color: Color = Color(0.55, 0.85, 1.0)

const KEY := &"syn_wave_blades"


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var s := trigger(ctx)
	if s == null:
		return null
	var now := SynergyMark.now()
	if float(ctx.player.get_meta(KEY, -INF)) > now:
		return null
	ctx.player.set_meta(KEY, now + lock)
	ctx.set_meta(PadoSkill.SOFT, look.others)  # 이 파도격의 다른 띠가 비킨다 (cast보다 먼저 불린다)
	if ctx.fx and label != "":
		ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), label, color)
	return Run.new(ctx, s, look)


## 지금 나가는 기술이 파도격이면 그 기술 (아니면 null).
func trigger(ctx: SkillContext) -> PadoSkill:
	if ctx == null or ctx.skill == null or ctx.player == null or ctx.player.hero == null or ctx.player.hero.kit == null:
		return null
	var t := ctx.player.hero.kit.get(trigger_slot) as SkillDef
	return ctx.skill as PadoSkill if t and t.id == ctx.skill.id else null


## 초승달 하나의 피해 (순수).
static func damage_of(s: PadoSkill, d: WaveBladeData, i: int) -> int:
	return maxi(roundi(s.damage_per_hit * s.hit_count * d.ratio * d.share[i % d.share.size()]), 1)


## 셋을 차례로 띄우고 다 나가면 끝난다.
class Run extends SkillRun:
	var ctx := SkillContext.new()
	var skill: PadoSkill
	var d: WaveBladeData
	var from := Vector2.ZERO
	var dir := Vector2.RIGHT
	var sent := 0
	var wait := 0.0
	var blades: Array[WaveBladeFx] = []

	func _init(p: SkillContext, s: PadoSkill, look: WaveBladeData) -> void:
		ctx.player = p.player  # 새 판: 파도격의 맞음 기억·밀기 미룸을 나누지 않는다
		ctx.world = p.world
		ctx.fx = p.fx
		ctx.projectile_scene = p.projectile_scene
		ctx.enemy_source = p.enemy_source
		ctx.hit_stop_enabled = p.hit_stop_enabled
		ctx.skill = s
		skill = s
		d = look
		announce_hits = 0  # 파도격의 발동 알림이 두 번 나지 않게
		dir = p.player.get_dash_direction()
		if dir.length_squared() < 0.0001:
			dir = p.player.facing
		dir = dir.normalized()
		from = p.player.global_position
		ctx.blow_flight = dir
		ctx.set_meta(EnemyFling.META_CAST, true)  # 졸병을 날려 흩지 않는다: 다음 초승달과 칼바람이 헛친다 (12-26 잰 값: 떼 0.97배로 줄었다)
		wait = s.hit_at(s.hit_count - 1) + d.after

	## 구역 넘기·쓰러짐: 남은 것을 버리고 떠 있는 초승달도 거둔다.
	func cancel() -> bool:
		if finished:
			return false
		cancelled = true
		finished = true
		for b in blades:
			if is_instance_valid(b):
				b.queue_free()
		return true

	func tick(delta: float) -> bool:
		if finished:
			return true
		if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
			cancel()
			return true
		wait -= delta
		while wait <= 0.0 and sent < d.across.size():
			blades.append(WaveBladeFx.launch(ctx, d, from, dir, sent, WaveBlades.damage_of(skill, d, sent), sent == d.across.size() - 1))
			sent += 1
			wait += d.gap
		hits = 0
		finished = sent >= d.across.size()
		for b in blades:
			if is_instance_valid(b):
				hits += b.hits
				finished = finished and b.done
		return finished
