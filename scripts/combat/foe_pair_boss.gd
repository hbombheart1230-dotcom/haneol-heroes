class_name FoePairBoss
extends RefCounted
## 본편 대장전의 협공 (사용자 12-29 "적전술로 해결하란거였자나", 어려움부터): 옆 적장 하나가 몰고, 그것이 떨어진 순간 대장이 뒤이어 찌른다.
## 차례·예고·깨짐은 FoePairs 그대로이고 여기는 누가 짝인가와 언제 여나만 정한다. 대장이 늘 뒤에 친다 — 예고는 하나씩, 둘째 예고는 첫째가 떨어진 뒤에 뜬다.
## 대장이 쉬는 때에만 시작한다. 필살·큰 예고·광폭 시작·무력화·물러남 중에는 안 열고, 끼어들면 조용히 거둔다. 적 수·체력은 그대로.


const LOOK_EVERY := 0.25


static func on(p: FoePairs) -> bool:
	return not FoeHunt.on() and p.open() and p.sp.difficulty_mode >= p.data.boss_from


## 틱마다, 협공이 도는 중이 아닐 때 짝을 다시 본다 (옆 적장이 자주 바뀐다). 바뀌어도 쉼은 이어서 센다.
static func arrange(p: FoePairs, delta: float) -> void:
	if p.with_boss and boss_of(p.sp) == null:  # 대장이 쓰러졌다: 글 없이 푼다
		p._drop()
		_clear(p)
	if p.step != FoePairs.Step.REST or not on(p):
		return
	if p.with_boss and p.left > 0.0 and p._both():
		return  # 쉬는 동안은 볼 것이 없다
	p.look -= delta
	if p.look > 0.0 and not p._both():  # 짝이 될 옆 적장이 없다: 가끔만 훑는다 (쉼은 흐른다)
		p.left -= delta
		return
	var boss := boss_of(p.sp)
	if boss == null:
		return
	var mate := mate_of(p, boss)
	if mate == null:
		p.look = LOOK_EVERY
		p.herder = null  # 옆 적장이 없는 동안도 쉼은 흐른다
		p.waiter = null
		p.left -= delta
		return
	if not p.with_boss:
		p._rest(p.data.boss_first_wait)
		p.with_boss = true
	if p.herder != mate:  # 앞 적장의 공격을 새 짝에게 되돌리지 않는다
		p._was_herd = null
		p._was_wait = null
	p.herder = mate
	p.waiter = boss


static func _clear(p: FoePairs) -> void:
	p.herder = null
	p.waiter = null
	p.with_boss = false
	p.step = FoePairs.Step.REST


static func boss_of(sp: EnemySpawner) -> Enemy:
	for n in sp.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var e := n as Enemy
		if e and e.get_parent() == sp and e.data and e.data.is_boss and FoePairs._alive(e) and not SpawnEntry.rising(e):
			return e
	return null


## 몰이가 될 옆 적장: 영웅에게 가장 가까운, 지금 시작할 수 있는 적장 (block과 같은 잣대: 화면 끝에 걸친 가까운 적장이 할 수 있는 다른 적장을 가로막지 않게). 아무도 못 치면 그냥 가장 가까운 적장.
static func mate_of(p: FoePairs, boss: Enemy) -> Enemy:
	var hero := MetaRef.valid(p.sp.target) as Node2D
	var best: Enemy = null
	var score := INF
	for c in p.sp.get_children():
		var e := c as Enemy
		if e == null or e == boss or not FoePairs._alive(e) or not FoePairs.fits(e.data) or e.has_meta(EnemyDeathPose.META) or SpawnEntry.rising(e) or e.formation != null:
			continue
		var far := e.global_position.distance_to(hero.global_position) if hero else 0.0
		var s := far + (0.0 if hero and FoePairs._ready_for(e) and mate_block(p, e, hero) == "" else 10000.0)
		if s < score:
			score = s
			best = e
	return best


static func reach_of(p: FoePairs, e: Enemy) -> float:
	var shot := FoePairs.shot_of(e)
	return shot.trigger_range if shot else p.data.herd.length


## 이 적장이 지금 몰이를 못 하는 까닭 (없으면 "").
static func mate_block(p: FoePairs, e: Enemy, hero: Node2D) -> String:
	if e.attack.is_chaining():  # 제 이어치기 사이
		return "mate_busy"
	if e.global_position.distance_to(hero.global_position) > minf(reach_of(p, e), p.data.start_range):
		return "mate_far"
	if FightSense.on_screen(p.sp, e.global_position, p.data.boss_edge) == 0:  # 화면 끝에 걸친 몰이가 안 보이는 데서 쏘지 않게
		return "edge"
	return ""


## 지금 시작해도 되나: 대장이 쉬고, 둘 다 닿고, 다른 적장의 예고가 떠 있지 않다.
static func may_start(p: FoePairs) -> bool:
	return block(p) == ""


## 지금 못 시작하는 까닭 (없으면 ""). 묻기만 한다 (재는 도구도 쓴다).
static func block(p: FoePairs) -> String:
	var boss := p.waiter
	var hero := MetaRef.valid(p.sp.target) as Node2D
	if hero == null or shut(boss):
		return "shut"
	if BossHush.big_tell(boss) or not BossEscort.resting(boss.attack):
		return "busy"
	if boss.global_position.distance_to(hero.global_position) > p.data.ambush.length * 0.85:
		return "boss_far"
	var why := mate_block(p, p.herder, hero)
	if why != "":
		return why
	if PilsalQuiet.place_danger(p.sp.get_tree()):  # 함포 같은 전장 장치의 예고 위에 얹지 않는다
		return "place"
	if BossFarWind.blowing(boss) or BossChaseDash.velocity_of(boss) != Vector2.INF:  # 끄는 바람·쫓아 내닫는 중
		return "wind"
	for o in CommanderSpacing.commanders(p.sp.get_tree()):
		if o != p.herder and o != boss and o.attack and (o.attack.state == EnemyAttack.State.WINDUP or o.attack.is_chaining()):
			return "other"
	return ""


## 대장이 협공을 할 수 없는 때: 무력화·필살·광폭 시작과 외침·디버프 뒤 쉼·물러남·뛰어듦.
static func shut(boss: Enemy) -> bool:
	return BossBreak.broken(boss) or BossBreakCheck.checking(boss) or BossEscort.quiet(boss) or BossFallBack.active(boss) or BossReentry.active(boss) \
		or boss.attack.has_meta(BossBigBeat.LOCK)


## 몰이의 공격: 칼 든 적장은 협공의 넓은 쓸기, 쏘는 적장은 제 쏘기 한 발 (호위의 한 타와 같은 사본: 이어치기·바닥 표시 없음).
static func herd_for(p: FoePairs) -> EnemyAttackData:
	var shot := FoePairs.shot_of(p.herder) if p.with_boss else null
	var d := BossEscort.data_of(p.waiter) if shot else null
	if d == null:
		return p.moves.sized(p.data.herd, p.herder)
	var c := BossEscort.cut(shot, d)
	c.remove_meta(BossEscort.MINE)
	c.set_meta(FoePairs.MINE, true)
	return c


## 대장의 찌르기: 협공의 찌르기 띠 하나뿐 (대장 줄 공격에 붙는 양옆 띠 없음 — 앞의 쓸기를 내닫기로 피한 뒤 걸어서도 비킬 수 있게).
static func thrust_for(p: FoePairs) -> EnemyAttackData:
	var c := p.moves.sized(p.data.ambush, p.waiter).duplicate() as EnemyAttackData
	c.no_lane_flanks = true
	c.floor_shown = TellShowData.get_default().no_floor(p.waiter.attack.tell_level)  # 지옥: 열두 대장의 이 동작은 내려치기·돌기라 곧은 찌르기로 안 읽힌다 → 이 띠만 바닥에 보인다
	c.set_meta(FoePairs.MINE, true)
	return c


## 몰이가 친 뒤 대장이 예고를 그리기까지 (초): 화살이 닿고 boss_gap 뒤에 대장의 공격이 떨어지게 (화살을 등지고 걸어 달아나는 영웅까지). 칼이면 0 (예고가 그보다 길다).
static func flight(p: FoePairs) -> float:
	var a := p.herder.attack.data
	var hero := MetaRef.valid(p.sp.target) as Node2D
	if not p.with_boss or hero == null or a.kind != EnemyAttackData.Kind.SHOOT:
		return 0.0
	return maxf(p.herder.global_position.distance_to(hero.global_position) / maxf(a.projectile_speed - ((hero as Player).move_speed if hero is Player else 0.0), 200.0) + p.data.boss_gap - p.data.ambush.windup, 0.0)
