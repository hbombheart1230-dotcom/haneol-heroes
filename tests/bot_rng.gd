class_name BotRng
extends RefCounted
## 손 봇 전용 난수 (HH_BOT, 12-22 astra 검토 2.1): 봇의 주사위가 게임 난수(FightRng — 대장 기술 고르기 enemy_attack.gd pick_next)를
## 밀지 않게 따로 둔다. 줄(stream)이 아니라 열쇠로 뽑는다: (판 씨앗, 판단 종류, 일련번호…)의 해시 → 그 판단만의 값.
## 그래서 봇이 주사위를 몇 번 더 굴려도 다른 판단의 값도, 게임 난수도 바뀌지 않는다.
## 일련번호는 인스턴스 id가 아니라 적 등장 차례(ai_seed)와 그 적의 예고 차례 등 판 안에서 같은 값으로 (프로세스마다 같게).
## HH_BOT이 없으면 아무도 이것을 쓰지 않는다 (예전 봇은 FightRng 그대로).

static var game_seed := 0


## 0~1. kind = 판단 종류 (&"react" 등), serial = 정수 배열.
static func f(kind: StringName, serial: Array) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash([game_seed, String(kind)] + serial)
	return r.randf()


## 표준정규 (같은 열쇠 = 같은 값).
static func n(kind: StringName, serial: Array) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash([game_seed, String(kind)] + serial)
	return r.randfn(0.0, 1.0)


static func range_f(kind: StringName, serial: Array, from: float, to: float) -> float:
	return from + (to - from) * f(kind, serial)
