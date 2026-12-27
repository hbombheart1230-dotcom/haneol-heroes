class_name FoeHuntSweep
extends RefCounted
## 적장 사냥: 앞 적장이 남긴 것을 치우는 한 곳 (12-27). 전에는 싸움마다 장면을 다시 열어 저절로 없어졌다.
## 영웅의 것 (패·짝·기술·소환·체력·경지)은 건드리지 않는다. 적이 하나도 살아 있지 않을 때만 부른다.
##  - danger: 쓰러진 바로 뒤. 아직 맞을 수 있는 것 (화살·바닥·늦게 터질 표시)과 영웅에게 걸린 것만 — 쓰러지는 몸과 연출은 둔다.
##  - all: 다음 적장 바로 앞. 생성기 밑에 남은 모두 + 싸움 정적 값 + 생성기의 셈 + 광폭이 바꾼 바닥 색.


static func danger(m: Node) -> void:
	for n in m.find_children("*", "Node2D", true, false):
		if n is EnemyArrow or n is GroundPatch or n is TideLinger or n is SpawnWarning:
			n.queue_free()
		elif n is BossMark:
			(n as BossMark).struck = true
			n.queue_free()
	if m.spawner:
		m.spawner._warnings = 0
		m.spawner.zone_gen += 1  # 기다리던 부르기는 버린다 (BossCalls)
	hero(m.player)


## 영웅에게 걸린 것: 묶임·느려짐·미끄러짐.
static func hero(p: Player) -> void:
	if p and p.hinder:
		p.hinder.reset()


static func all(m: Node) -> void:
	danger(m)
	var sp: EnemySpawner = m.spawner
	if sp == null:
		return
	for c in sp.get_children():
		if not keep(c):
			c.queue_free()
	sp.finale_until_ms = 0
	sp.split_wait = false
	sp.formations.clear()
	sp.boss_spawned_once = false
	sp.boss_point = Vector2.INF
	if sp.call_queue:
		sp.call_queue.clear()
	if m.has_meta(BossNoCards.SEEN):
		m.remove_meta(BossNoCards.SEEN)
	statics()
	PhaseLook.restore(sp)
	BossPilsalSky.clear_all(m.get_tree())


## 앞 적장의 효과 그림을 쥐고 있던 만들어 둔 사본들 (12-27, 싸움을 거듭하면 702 → 1330MB로 쌓였다). 떠 있는 효과는 제 것을 따로 쥐고 있어
## 사라질 때까지 그대로다. 다음 적장의 것은 처음 쓸 때 다시 만든다. 다음 싸움을 데우기 (FoeHuntLevel.warm) 바로 앞에 부른다.
static func art() -> void:
	for kept: Dictionary in [BossElementFx._marks, BossElementFx._no_echo, BossElementFx._donuts, BandMarkFx._made, BandMarkFx._strokes, BandMarkFx._tinted,
			BossCallFx._made, BossFanFill._light, EnemyAttackFx._tinted, EnemyAttackFx._boosted, BorrowedMoveLook._timed, BossFxFrame._made]:
		kept.clear()
	for f: BossFxFrame in [BossFxFrame.data()] + BossFxFrame._tiers.values():
		if f:
			f._marks.clear()
			f._links.clear()
	EnemyLook.drop_copies()


## 원본이 이미 놓인 것의 잘라 둔 장들과 칠함 번호. 앞 적장의 시트를 놓은 뒤 (SheetPreload.foes) 부른다.
static func cut_sheets() -> void:
	StrokeReveal.prune()
	for id: int in VfxSheets._cache.keys():
		if not is_instance_id_valid(id):
			VfxSheets._cache.erase(id)


## 생성기 밑에 남겨 둘 것: 영웅이 부른 풀벌레, 이미 지워지는 것.
static func keep(c: Node) -> bool:
	return c is SummonCritter or c.is_queued_for_deletion()


## 싸움 정적 값 (앞 적장의 차례·시각·셈). 영웅 기술·짝패의 정적 값은 넣지 않는다.
static func statics() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.volley_windups = 0
	WindupReserve.clear()
	AttackTokens.clear()  # GruntSquads도
	VolleyBeat.reset()
	TraitLink.reset()
	CommanderMoves.reset()  # CommanderEngage → CommanderFormation → CommanderTurn까지
	CommanderMovesActs.reset()
	CommanderBasic.reset()
	CritterSwat.reset()
	StopShake.reset()
	EnemyLeap.reset()
	BossShake.reset()
	HitBlow.clear()
	FriendlyFire.clear_cache()
