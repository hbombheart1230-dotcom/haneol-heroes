class_name WavePartner
extends RefCounted
## 물결의 둘째 적장 (WaveData.partner, 메인 12-25): 어려움·지옥에서 그 물결의 적장이 나온 뒤 partner_after초에 하나 더 걸어 들어온다.
## 적장이 하나뿐이던 물결에서도 협공 (FoePairs)이 서게. 그 전장에 이미 나오는 적장만 쓴다 (새 그림·새 이름 없음, 판 시작에 이미 읽혀 있다).
## 졸병은 그대로다. 기다리는 동안은 화면 최대에 세어, 앞의 적장이 먼저 쓰러져도 물결이 끝나지 않는다.


## 물결 적 d를 막 냈다 (SpawnWaves): 이 물결의 적장이면 둘째를 건다.
static func follow(sp: EnemySpawner, w: WaveData, d: EnemyData) -> void:
	if w.partner == null or sp.difficulty_mode < w.partner_from or not FoePairs.fits(d):
		return
	var who := kit(w)
	sp._warnings += 1
	var wait := SpawnEntry.RiseDelay.new()
	wait.time = w.partner_after
	wait.done = func() -> void:
		sp._warnings = maxi(sp._warnings - 1, 0)
		if sp.active and is_instance_valid(sp.target):
			SpawnWaves.walk_in(sp, w, who)
	sp.add_child(wait)


## 둘째로 나올 자료. partner_hp가 있으면 중장의 가벼운 사본: 우두머리 막대·소개·단계 없이 정예처럼, 이름표도 없다
## (3물결에서 쓰러뜨린 그 사람이 다시 온 것으로 읽히지 않게). 그림·공격·성질은 같은 자료를 함께 쓴다.
static func kit(w: WaveData) -> EnemyData:
	if w.partner == null or w.partner_hp <= 0:
		return w.partner
	var c := w.partner.duplicate() as EnemyData
	var none: Array[BossPhaseData] = []
	c.max_hp = w.partner_hp
	c.boss_feel = null
	c.intro = null
	c.phases = none
	c.boss_hp_by_hero = {}
	c.display_name = ""
	CommanderSize.as_light(c, w.partner)
	return c
