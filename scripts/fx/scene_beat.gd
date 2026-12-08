class_name SceneBeat
extends RefCounted
## 원인 장면이 끝날 때까지 패·안내를 미룬다 (사용자 12-08 "적이 죽자마자 갑자기 나오고… 그 효과를 안 봤는데 고르는 게 나와"):
## 물결 끝·중간 우두머리 처치 같은 장면이 hold(초)를 걸면, 강화 패(RunOffers.offer_after_beat)·처음 안내 띠(FirstTimeTip)는
## 그 시간이 지난 뒤에 뜬다. 판정·결과는 그대로이고 보이는 순서만 바뀐다.
## 시간은 판 시계로 잰다 (18.8 Codex high): FightClock.beat_now — 일시 정지·앱 내림(백그라운드) 동안은 박자가 흐르지 않고,
## 슬로모션에는 안 느려진다 (보이는 박자 길이 그대로). 결정적 시계(EnemyAttack.clock, 시뮬·시험)가 있으면 그것.
## 화면 없는 실행(시뮬·시험·봇, headless)은 박자를 건너뛴다 (enabled = false, 판정·결과 같음). 촬영(xvfb)·휴대폰은 켜짐.

static var enabled := DisplayServer.get_name() != "headless"
static var _until := 0.0


static func now() -> float:
	return EnemyAttack.now_sec() if EnemyAttack.clock.is_valid() else FightClock.beat_now()


static func hold(seconds: float) -> void:
	if not enabled or seconds <= 0.0:
		return
	_until = maxf(_until, now() + seconds)


## 남은 박자(판 시계 초). 없으면 0.
static func left() -> float:
	return maxf(_until - now(), 0.0) if enabled else 0.0


static func busy() -> bool:
	return left() > 0.0


static func reset() -> void:
	_until = 0.0
