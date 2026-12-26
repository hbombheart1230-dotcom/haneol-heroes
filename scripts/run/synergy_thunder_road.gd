class_name SynergyThunderRoad
extends SynergyCall
## 광개토 짝패 '벼락 길' (32): 벽력돌파(dash)를 쓰면 천둥이 지난 길을 따라 낙뢰(charge) 벼락이 차례로 떨어진다 (ThunderRoad).
## 때는 천둥이 정한다 (끌린 적이 내려앉은 뒤에 친다): 여기서는 부를 낙뢰를 이번 시전에 맡기고, 돌파의 진행(TrailRun)이 천둥이 칠 때 꺼내 쓴다.
## 낙뢰의 쉬는 시간과 따로, 한 번 부르면 lock초는 다시 안 부른다.
## 한 줄기의 피해 = 벽력돌파 피해 × call_mult (정예부터는 × strong_mult). 낙뢰 패로는 안 는다: 낙뢰를 다 키우면 짝 하나가 1.33배까지 벌었다 (12-26).

const META := &"thunder_road"
const STRONG := &"strong_mult"  ## 부른 낙뢰에 적어 두는 정예부터의 몫 (졸병의 몇 배)

@export var strong_mult: float = 0.69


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
	return null  # 덧붙는 진행은 없다: 돌파의 진행이 떨군다


## 이번 시전에 맡겨진 낙뢰를 꺼낸다 (한 번만, 없으면 null).
static func take(ctx: SkillContext) -> LightningSkill:
	if ctx == null or not ctx.has_meta(META):
		return null
	var l := ctx.get_meta(META) as LightningSkill
	ctx.remove_meta(META)
	return l
