class_name SynergyThunderRoad
extends SynergyCall
## 광개토 짝패 '벼락 길' (32): 벽력돌파(dash)를 쓰면 천둥이 지난 길을 따라 낙뢰(charge) 벼락이 차례로 떨어진다 (ThunderRoad).
## 때는 천둥이 정한다 (끌린 적이 내려앉은 뒤에 친다): 여기서는 부를 낙뢰를 이번 시전에 맡기고, 돌파의 진행(TrailRun)이 천둥이 칠 때 꺼내 쓴다.
## 낙뢰의 쉬는 시간과 따로, 한 번 부르면 lock초는 다시 안 부른다.
## 한 줄기의 피해 = 벽력돌파 피해 × call_mult (정예부터는 strong_mult). 낙뢰 패로는 안 는다: 낙뢰를 다 키우면 짝 하나가 1.33배까지 벌었다 (12-26).

const META := &"thunder_road"
const RUN := &"run"  ## 부른 낙뢰에 적어 두는 진행 (RoadRun)
const STRONG := &"strong_mult"  ## 부른 낙뢰에 적어 두는 값: 정예부터는 졸병의 몇 배

@export var strong_mult: float = 0.42


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var bolt := call_def(ctx) as LightningSkill
	if bolt == null or not ctx.skill is ThunderTrailSkill:
		return null
	var now := SynergyMark.now()
	if float(ctx.player.get_meta(_key(), -INF)) > now:
		return null
	ctx.player.set_meta(_key(), now + lock)
	var trail := ctx.skill as ThunderTrailSkill
	var mine := bolt.duplicate() as LightningSkill
	mine.damage = maxi(roundi(trail.damage * call_mult), 1)
	mine.set_meta(STRONG, strong_mult / maxf(call_mult, 0.01))
	ctx.set_meta(META, mine)
	if ctx.fx and label != "":
		ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), label, color)
	var run := RoadRun.new(ctx.player)
	mine.set_meta(RUN, run)
	return run  # 떨구는 것은 돌파의 진행, 이것은 그만둘 때만


## 이번 시전에 맡겨진 낙뢰를 꺼낸다 (한 번만, 없으면 null).
static func take(ctx: SkillContext) -> LightningSkill:
	if ctx == null or not ctx.has_meta(META):
		return null
	var l := ctx.get_meta(META) as LightningSkill
	ctx.remove_meta(META)
	return l


## 떨어지는 벼락을 쥐고 있다가 구역을 넘거나 영웅이 쓰러지면 남은 것을 버린다 (돌파의 진행은 천둥이 치면 끝나서 못 한다).
class RoadRun extends SkillRun:
	const MOST := 6.0  ## 돌파가 그만둬져 벼락이 안 불리면 이만큼 뒤 끝 (초)

	var player: Player
	var rake: WaveRake:
		set(v):
			rake = v
			_called = true
	var _called := false
	var _age := 0.0

	func _init(p: Player) -> void:
		player = p
		cancelled = true  # 돌파의 발동 알림을 또 내지 않는다

	func tick(delta: float) -> bool:
		_age += delta
		if finished:
			return true
		if not is_instance_valid(player) or player.is_dead():
			return cancel()
		finished = not is_instance_valid(rake) if _called else _age > MOST
		return finished

	func cancel() -> bool:
		if finished:
			return false
		if is_instance_valid(rake) and not rake.is_queued_for_deletion():
			rake.cancel()
		finished = true
		return true
