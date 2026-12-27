class_name BossEscortHeir
extends RefCounted
## 호위 이어받기 (33, 지옥만): 호위가 쓰러지면 이미 나와 있는 다른 정예·중장 하나가 호위 노릇을 잇는다. 새로 부르지 않는다 (적 수 그대로).
## 쓰러진 뒤 heir_after초는 비워 두고 (쓰러뜨린 보람), 그로기·필살·디버프 동안은 고르지 않는다. 이어받은 순간 둘의 머리 위에
## 호위가 끼어들 때와 같은 표식이 뜨고 대장 곁으로 걸어온다 (BossEscortWalk). 끼어드는 때·예고·피하는 쪽 셈은 BossEscort 그대로.
## 진짜 호위가 다시 오면 (광폭) 자리를 돌려준다.

const HEIR := &"boss_escort_heir"
const SHOW := "shout"
## 한 줄로 치는 공격만 (피하는 쪽이 하나): 호위의 종류가 먼저, 없으면 이 차례로.
const LINES: Array[EnemyAttackData.Kind] = [EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.SHOOT]


## 지금 호위 노릇을 하는 적: 진짜 호위, 없으면 이어받은 적, 없으면 null.
static func holder(sp: EnemySpawner, d: BossEscortData) -> Enemy:
	var e := BossEscort.find(sp, d)
	return e if e else heir(sp)


static func heir(sp: EnemySpawner) -> Enemy:
	for c in sp.get_children():
		var e := c as Enemy
		if e and e.has_meta(HEIR) and e.health and not e.health.is_dead() and not e.is_queued_for_deletion():
			return e
	return null


## 이어받은 적이 무기를 치켜들고 서 있는 동안 (BossEscortWalk.velocity_of).
static func showing(e: Enemy) -> bool:
	return e.has_meta(HEIR) and EnemySprite.pose_anim(e) == SHOW


## 매 틱 (BossEscort.tick). still = 그로기·필살·디버프 동안. s = 대장의 호위 상태 (had 호위가 온 적 있음 · lost 빈 때부터).
static func tick(boss: Enemy, sp: EnemySpawner, d: BossEscortData, s: Dictionary, now: float, still: bool) -> void:
	if d.heir_after < 0.0 or not DifficultyGate.hell(boss.difficulty_mode):
		return
	var now_heir := heir(sp)
	if BossEscort.find(sp, d):
		s["had"] = true
		s.erase("lost")
		if now_heir:
			now_heir.remove_meta(HEIR)
			now_heir.remove_meta(BossEscortWalk.BESIDE)
		return
	if now_heir:
		s.erase("lost")
		return
	if not bool(s.get("had", false)):
		return
	if not s.has("lost"):
		s["lost"] = now
	if still or now - float(s["lost"]) < d.heir_after:
		return
	var e := pick(boss, sp, d)
	if e == null:
		return
	e.set_meta(HEIR, true)
	s.erase("lost")
	s.erase("held")
	for k: String in ["cover_at", "over_at"]:  # 누가 이어받았는지 본 다음에 친다
		s[k] = maxf(float(s[k]), now + d.heir_rest)
	BossEscortWalk.call_over(e, boss, now + d.heir_rest)  # 끼어들 수 있을 때까지 줄곧 곁으로
	e.attack.hold_left = maxf(e.attack.hold_left, d.heir_rest)  # 표식이 뜨자마자 제 공격을 하지 않는다
	BossEscortWalk.mark(boss, e, d)
	if d.heir_show > 0.0 and e.data.sprite_sheet and e.data.sprite_sheet.has_anim(SHOW):  # 내가 잇는다: 서서 무기를 치켜든다 (있던 외침 동작)
		EnemySprite.show_pose(e, SHOW, d.heir_show)
	BossEscort._count("heir")


## 이어받을 적: 화면 안에서 공격하는 중이 아닌 정예·중장 가운데 한 줄 공격이 있고 대장에게 가장 가까운 하나.
static func pick(boss: Enemy, sp: EnemySpawner, d: BossEscortData) -> Enemy:
	var best: Enemy = null
	for c in sp.get_children():
		var e := c as Enemy
		if e == null or not CommanderSpacing.yields(e) or EnemyClones.is_decoy(e) or e.is_queued_for_deletion() \
				or e.health == null or e.health.is_dead() or e.attack == null or e.attack.state != EnemyAttack.State.READY \
				or e.attack.is_chaining() or SpawnEntry.rising(e) or e.is_stunned() or e.is_frozen() \
				or line_of(e, d) == null or FightSense.on_screen(sp, e.global_position, d.edge) == 0:
			continue
		if best == null or e.global_position.distance_squared_to(boss.global_position) < best.global_position.distance_squared_to(boss.global_position):
			best = e
	return best


## 이어받은 적이 끼어들 때 쓸 제 공격 (원본). 없으면 null.
static func line_of(e: Enemy, d: BossEscortData) -> EnemyAttackData:
	var kinds: Array[EnemyAttackData.Kind] = [d.kind]
	kinds.append_array(LINES)
	for k in kinds:
		for src: EnemyAttackData in e.attack.patterns:
			if src and src.kind == k and src.damage > 0 and not BossEscort.controls(src) and src.debuff == null and src.lob == null and src.shot_count <= 1 \
					and src.path_walls == null and src.spawn_on_strike == null:
				return src
	return null
