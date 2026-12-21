class_name AllyBossSim
extends BossSim
## 주인 영웅 부르기(같이 싸우기)를 쓰는 우두머리 시뮬 (tests/test_ally_summon_sim.gd): 찰 때마다 부르고 (판 시작 때 차 있음),
## 불려 온 영웅(AllyHero)을 고른 영웅과 같은 틱으로 손으로 굴린다. 부르지 않으면 BossSim 그대로.

var rules: HomeSummonRules
var summons: int = 0
var ally: AllyHero
## 낮은 체력 신호 (Hud 없는 시뮬도 같은 규칙: LowHpRefill, 화면은 HeroBadge.low와 같은 LowHpCue). 끄려면 low_refill = false (짝 시뮬).
var low_refill := OS.get_environment("HH_NO_LOW_REFILL") != "1"
var low_cue := LowHpCue.new()
var low_refills := 0
var _low_wired := false


func _tick_extra(_res: Dictionary) -> void:
	if rules == null:
		return
	rules.tick(DT)
	if low_refill:
		if not _low_wired:
			_low_wired = true
			low_cue.low_hp_entered.connect(func() -> void:
				if LowHpRefill.apply(rules, null)["summon"]:
					low_refills += 1)
		if player and player.health and player.health.max > 0:
			low_cue.tick(DT, float(player.health.current) / float(player.health.max))
	if (ally == null or not is_instance_valid(ally) or not ally.active()) and rules.can_use():
		ally = AllyHero.spawn_into(suite, player, rules, true)
		if ally:
			rules.use()
			summons += 1
	if ally and is_instance_valid(ally) and ally.active():
		ally.step(DT, _t, enemies())


func free_all() -> void:
	if ally and is_instance_valid(ally):
		if is_instance_valid(ally.body):
			ally.body.free()
		ally.free()
	super.free_all()
