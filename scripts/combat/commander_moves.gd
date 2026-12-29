class_name CommanderMoves
extends RefCounted
## 적장 행동 (메인 12-20 '적장이 봇처럼 싸우기', 12-22 새로로 굳힘): 정예·중장·대장이 잘하는 봇처럼 영웅을 읽는다.
##   D 기 모으기 끊기 · A 끝 무렵 피하기 · B 마지막 내닫기 칸 벌주기 · C 사거리 끝 지키기 (행동은 CommanderMovesActs).
## 행동마다: 계기를 본 시각 → 사람 반응(react) → 보이는 티(몸 낮춤, tell) → 행동. 놓침 몫(행 + 붐빔)은 처음 볼 때 정한다.
## 정해진 값만 (randf 없음): 적 씨앗 + 계기 시각 + 행동 소금. 시계는 FightSense.now (싸움 시계 하나).
## 묶어 두기 없음: 벌주기(B·D·큰 기술 뒤·내닫기 직후)는 적장 모두가 함께 쓰는 틈 punish_gap에 하나만. 졸개 수는 그대로.
## 대장은 회복·무력화·필살(체크·큰 박자) 중엔 새 행동을 하지 않는다.

const PATH := "res://data/combat/commander_moves.tres"
static var _data: CommanderMovesData = null
## 시험용 (null = PATH).
static var override: CommanderMovesData = null
## 적장 모두가 함께 쓰는 마지막 벌주기 시각.
static var _last_punish: float = -INF

enum Tier { NONE = -1, ELITE = 0, MID = 1, BOSS = 2 }
enum Stage { WAIT, TELL, GO, DONE, DROP }

## 티 끝 시각 (EnemySprite가 몸 낮춤을 그린다).
const TELL_UNTIL := &"moves_tell_until"
const TELL_FROM := &"moves_tell_from"


static func data() -> CommanderMovesData:
	if override:
		return override
	if _data == null:
		_data = load(PATH) as CommanderMovesData
		if OS.get_environment("HH_CMD_ENGAGE") == "0" and _data:
			_data.engage_on = false  # 시뮬 짝 '전' (12-21 붙기 차례 끔 = 20.18 새로 그대로)
	return _data


static func reset() -> void:
	_last_punish = -INF
	CommanderEngage.reset()
	TellTurn.reset()


static func tier_of(e: Enemy) -> Tier:
	if e == null or e.data == null:
		return Tier.NONE
	if e.data.is_boss:
		return Tier.BOSS
	match CommanderKit.tier_of(e):
		CommanderKit.Tier.MID:
			return Tier.MID
		CommanderKit.Tier.ELITE:
			return Tier.ELITE
	return Tier.NONE


## 이 적에게 적장 행동이 걸리나 (정예·중장·대장만, 졸병 아님).
static func handles(e: Enemy) -> bool:
	return tier_of(e) != Tier.NONE


static func row_of(e: Enemy) -> CommanderMovesRow:
	var t := tier_of(e)
	return data().row(int(t), e.difficulty_mode) if t != Tier.NONE else null


## 대장이 조용해야 하는 때: 무력화·필살 체크·큰 박자·물러섰다 뛰어듦. 공격 중(예고·회복)·기절은 Enemy가 adjust를 안 부른다.
static func quiet(e: Enemy) -> bool:
	if e.is_stunned():
		return true
	if not e.data.is_boss:
		return false
	return BossBreak.broken(e) or BossBreakCheck.checking(e) or BossBigBeat.active(e) or BossFallBack.active(e)


## EnemyTraits.adjust 맨 끝 (공격 중이 아닐 때, CommanderBrain.tick 뒤). chase를 바꿔 돌려준다.
static func tick(e: Enemy, chase: Vector2) -> Vector2:
	var r := row_of(e)
	if r == null or e.attack == null:
		return TellTurn.step(e, chase) if e.attack else chase  # 졸병·무사·중장: 차례를 기다리며 옆으로, 몸 간격 (12-28)
	CommanderFormation.tick(e)
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return chase
	if quiet(e):
		CommanderMovesActs.drop_all(e)
		return chase
	var v := CommanderMovesActs.tick(e, p, r, data(), chase)
	if e.data.is_boss:
		return BossRanks.skirt(e, v, CommanderMovesActs.own_speed(e))
	return RiderStance.walk(e, CommanderFormation.part(e, v, p, CommanderMovesActs.own_speed(e)), p)  # 기마는 그 걸음을 무겁게 (37). 간격은 맨 끝에 (12-25)


## --- 읽기 셈 (행동 넷이 같이 쓴다) ---

## 계기 key(시각 at)를 읽는 차례: WAIT 반응 중, TELL 티 보이는 중, GO 지금 (한 번), DONE 이미 함, DROP 놓침.
## 처음 볼 때 반응·티·놓침을 정한다 (씨앗 + 계기 시각 + salt). 놓침 = miss + 붐빔 몫 (CommanderBrain 수, 상한 그대로).
static func stage(e: Enemy, key: StringName, at: float, miss: float, salt: int) -> Stage:
	var d := data()
	var m: Array = e.get_meta(key, [])
	if m.is_empty() or float(m[0]) != at:
		var n := int(at * 100.0) * 8 + salt
		var s := e._seed_id()
		var bd := CommanderBrain.data()
		var share := minf(miss + FightSense.crowd_share(0.0, bd.load_miss, EnemyAttack.active_windups, bd.load_miss_cap), bd.load_miss_cap)
		m = [at, FightSense.react_time(s, n, d.react_min, d.react_max), FightSense.react_time(s, n + 1, d.tell_min, d.tell_max),
			FightSense.misses(s, n + 2, share), false]
		e.set_meta(key, m)
	return stage_of(m, FightSense.now(), e)


## 순수에 가까운 판정 (m = [at, react, tell, missed, done]). TELL이면 적에 티 시각을 적는다.
static func stage_of(m: Array, now: float, e: Object = null) -> Stage:
	if bool(m[3]):
		return Stage.DROP
	if bool(m[4]):
		return Stage.DONE
	var since := now - float(m[0])
	if since < float(m[1]):
		return Stage.WAIT
	if since < float(m[1]) + float(m[2]):
		if e:
			e.set_meta(TELL_FROM, float(m[0]) + float(m[1]))
			e.set_meta(TELL_UNTIL, float(m[0]) + float(m[1]) + float(m[2]))
		return Stage.TELL
	m[4] = true
	return Stage.GO


## 영웅 쪽 계기의 시작 시각: is_on이 켜진 동안 처음 본 시각 (꺼지면 -1). 여러 적장이 같이 보므로 영웅에 적는다.
## 보는 사이가 FightSense.SEEN_GAP보다 끊겼으면 (아무도 못 봄) 새 계기.
static func cue_at(p: Object, key: StringName, is_on: bool) -> float:
	var now := FightSense.now()
	if not is_on:
		if p.has_meta(key):
			p.remove_meta(key)
		return -1.0
	var m: Array = p.get_meta(key, [])
	if m.is_empty() or now - float(m[1]) > 0.25 or now < float(m[1]):
		m = [now, now]
		p.set_meta(key, m)
	m[1] = now
	return float(m[0])


## 벌주기 틈: 적장 모두가 함께 쓰는 틈이 지났으면 지금으로 적고 true.
static func take_punish() -> bool:
	var now := FightSense.now()
	if now >= _last_punish and now - _last_punish < data().punish_gap:
		return false
	_last_punish = now
	return true


## 몸 낮춤 배율 (EnemySprite.pose): 티 앞 tell_drop 몫에 낮추고 행동까지 버팀.
static func tell_squash(e: Enemy) -> Vector2:
	if not e.has_meta(TELL_UNTIL):
		return Vector2.ONE
	var from := float(e.get_meta(TELL_FROM, 0.0))
	var until := float(e.get_meta(TELL_UNTIL))
	var now := FightSense.now()
	if now >= until or now < from or until <= from:
		return Vector2.ONE
	var d := data()
	var k := clampf((now - from) / ((until - from) * d.tell_drop), 0.0, 1.0)  # 확 낮추고 끝까지 버팀
	return Vector2.ONE.lerp(d.tell_squash, k * (2.0 - k))
