class_name BotGuess
extends RefCounted
## 봇 25 (12-26 아스트라 2차 1번, player_panel.md 35절, HH_BOT_GUESS=1, v25면 켜짐): 화면에 안 적힌 판정값 대신 그려진 크기와 보인 움직임으로 어림한다.
##  화살의 방향·빠르기 = 이어서 본 두 자리. 한 번만 본 화살은 아직 모른다.
##  화살의 폭 = 그려진 그림 두께의 절반 (탄 그림 ShotLookData·화살 그림, 쏜 적의 그림 배율) + 내 몸.
##  적 몸 = 발밑에 그려진 그림자의 크기 (body_radius × EnemySprite.look: EnemyArt가 그리는 값).
##  닿으면 아픈 적인지 = 이 판에서 닿아 다쳐 본 종류만 (HitLog의 '몸통'). 판이 바뀌면 잊는다.
## 배운 규칙 (화면에서 못 재는 것): 내 몸의 크기 (Player.body_radius) 하나.
## 끄면 앞 봇처럼 게임 값 그대로다 (23·24의 옛 기록이 그대로 되풀이되게). 새 수치도 난수도 없다.

const ARROW_HALF := 15.0  ## 화살 그림의 두께 절반 (EnemyArrow._draw의 그림 칸 높이 30)

static var ON: bool = BotVersion.ask("HH_BOT_GUESS") == "1"
static var _seen := {}  # 화살 id → [자리, 때, 빠르기 벡터 (아직 모르면 null)]
static var _sore := {}  # 닿아 다쳐 본 적 종류


static func reset() -> void:
	_seen = {}
	_sore = {}


## 화면에 보이는 화살을 본 틱마다.
static func note(a: EnemyArrow, now: float) -> void:
	if not ON:
		return
	var id := a.get_instance_id()
	var at := BotSight.at(a)
	var was: Array = _seen.get(id, [])
	_seen[id] = [at, now, was[2] if not was.is_empty() else null]
	if not was.is_empty() and now > float(was[1]):
		_seen[id][2] = (at - (was[0] as Vector2)) / (now - float(was[1]))


## 움직임을 보았나.
static func known(a: EnemyArrow) -> bool:
	return not ON or (_seen.has(a.get_instance_id()) and _seen[a.get_instance_id()][2] != null)


static func motion(a: EnemyArrow) -> Vector2:
	if not ON:
		return a.direction * a.speed  # 참값: 꺼짐 (앞 봇)
	return _seen[a.get_instance_id()][2] if known(a) else Vector2.ZERO


static func dir(a: EnemyArrow) -> Vector2:
	return motion(a).normalized() if ON else a.direction  # 참값: 꺼짐 (앞 봇)


static func speed(a: EnemyArrow) -> float:
	return motion(a).length() if ON else a.speed  # 참값: 꺼짐 (앞 봇)


## 닿는다고 보는 폭 (화살 가운데에서 내 몸 가운데까지).
static func wide(a: EnemyArrow, me: Player) -> float:
	return drawn_half(a) + me.body_radius if ON else a.radius + a.player_radius  # 참값: 꺼짐 (앞 봇)


## 그려진 두께의 절반.
static func drawn_half(a: EnemyArrow) -> float:
	return (a.look.texture_rect().size.y * 0.5 if a.look else ARROW_HALF) * a.visual_scale


## 이 적의 몸이 닿는다고 보는 거리.
static func reach(e: Enemy, me: Player) -> float:
	return e.body_radius * EnemySprite.look(e) + me.body_radius if ON else BossSim.SENSOR + SimWorld.body_r(e)  # 참값: 꺼짐 (앞 봇)


## 닿으면 아픈 적이라고 여기나.
static func sore(e: Enemy) -> bool:
	if ON:
		return e.data != null and _sore.has(e.data.id)
	return e.contact_damage > 0 and not (e.data and e.data.contact_only_attacking)  # 참값: 꺼짐 (앞 봇)


## 몸에 닿아 다쳤다 (BotMetrics).
static func felt(src: Object) -> void:
	var e := src as Enemy if is_instance_valid(src) else null
	if e != null and e.data != null:
		_sore[e.data.id] = true
