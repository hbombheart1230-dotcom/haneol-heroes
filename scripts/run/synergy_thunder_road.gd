class_name SynergyThunderRoad
extends SynergyCall
## 광개토 짝패 '벼락 길' (32): 벽력돌파(dash)를 쓰면 천둥이 지난 길을 따라 낙뢰(charge) 벼락이 차례로 떨어진다 (ThunderRoad).
## 때는 천둥이 정한다 (끌린 적이 내려앉은 뒤에 친다): 여기서는 부를 낙뢰를 이번 시전에 맡기고, 돌파의 진행(TrailRun)이 천둥이 칠 때 꺼내 쓴다.
## 낙뢰의 쉬는 시간과 따로, 한 번 부르면 lock초는 다시 안 부른다.

const META := &"thunder_road"


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var bolt := call_def(ctx) as LightningSkill
	if bolt == null or not ctx.skill is ThunderTrailSkill:
		return null
	var now := SynergyMark.now()
	if float(ctx.player.get_meta(_key(), -INF)) > now:
		return null
	ctx.player.set_meta(_key(), now + lock)
	ctx.set_meta(META, TapCombo.scaled_def(bolt, call_mult))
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
