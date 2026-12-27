class_name FoeHuntCarry
extends RefCounted
## 적장 사냥에서 전장을 넘어갈 때 영웅이 들고 가는 것: 경지·적립 패, 입은 패(입은 차례 그대로), 체력 몫, 시간, 처치 수.
## 패는 RunBuild.order를 새 사본에 차례로 다시 입힌다 — 판 밖 성장(GrowthApply)은 새 판이 스스로 입히므로 base부터 뒤만.


static func take(m: Node, base: int) -> Dictionary:
	var pr: RunProgress = m.progress
	var h: Health = m.player.health
	return {"level": pr.level, "xp": pr.xp, "pending": pr.pending, "total": pr.total, "stacks": pr.stacks.duplicate(),
		"order": m.build.order.slice(base), "forms": m.build.form_shown.duplicate(), "hp": float(h.current) / maxf(h.max, 1.0), "elapsed": m.state.elapsed, "kills": m.state.kills}


static func give(m: Node, c: Dictionary) -> void:
	if c.is_empty():
		return
	var pr: RunProgress = m.progress
	var b: RunBuild = m.build
	for id: StringName in c["order"]:
		var u := find(b.hero, id)
		if u:
			b.apply(u)
	b.form_shown = (c.get("forms", {}) as Dictionary).duplicate()  # 이미 뜬 변형 손이 다음 전장에서 몫 없이 또 열리지 않게
	pr.level = int(c["level"])  # 신호 없이: 오를 때의 능력치는 위에서 다시 입혔다
	pr.xp = int(c["xp"])
	pr.pending = int(c["pending"])
	pr.total = int(c["total"])
	pr.stacks = (c["stacks"] as Dictionary).duplicate()
	var r := pr.rules()
	if r:
		b.set_level_vfx(r.vfx_bonus(pr.level))
		if r.top_stage_level > 0 and pr.level >= r.top_stage_level:
			SkillGrowthData.top_open = true
	var h: Health = m.player.health
	h.current = clampi(roundi(h.max * float(c["hp"])), 1, h.max)
	m.state.elapsed = float(c["elapsed"])
	m.state.kills = int(c["kills"])


## 판에서 입는 것: 경지 오름 능력치 또는 영웅의 패 더미. 기본 보상 패(바로 쓰고 끝)는 null.
static func find(hero: HeroData, id: StringName) -> UpgradeDef:
	if hero == null:
		return null
	if hero.level_up and hero.level_up.id == id:
		return hero.level_up
	return BossRush.find(hero, id)
