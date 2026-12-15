class_name BossFlash
extends RefCounted
## 대장급 맞음 번쩍을 실제 시간으로 짧게, 끝난 뒤 쉼 (BossFlashData, 사용자 12-15 A+B). 잡몹·정예는 예전대로 e._flash.
## 대장급만 적에 meta(END_MS·LOCK_MS)를 단다. 시각은 GameTime.now_ms (멈춤·시간 배율과 무관, 시뮬은 시뮬 시계).

const END_MS := &"boss_flash_end_ms"
const LOCK_MS := &"boss_flash_lock_ms"


## 이 적이 대장급 번쩍 규칙을 받는지.
static func applies(e: Node) -> bool:
	var d = e.get(&"data")
	return d != null and TierLookData.tier(d) >= BossFlashData.get_default().min_tier


## 맞았을 때: 잡몹·정예는 secs(게임 시간)만큼, 대장급은 쉼이 아니면 flash_time(실제 시간)만큼.
static func hit(e: Node, secs: float) -> void:
	if not applies(e):
		e.set(&"_flash", secs)
		return
	var bf := BossFlashData.get_default()
	var now := GameTime.now_ms()
	if now < int(e.get_meta(LOCK_MS, -1)):
		return  # 끝난 뒤 쉼 (또는 번쩍 중): 다시 걸지 않는다
	var end := now + int(bf.flash_time * 1000.0)
	e.set_meta(END_MS, end)
	e.set_meta(LOCK_MS, end + int(bf.relock_time * 1000.0))
	e.set(&"_flash", bf.flash_time)  # 다시 그리기 신호만 (남은 시간은 left가 실제 시각으로)


## 남은 번쩍 (초). 대장급은 실제 시각으로, 그 밖은 game_left (e._flash) 그대로.
## e._flash를 0으로 지우면 대장급도 바로 끝난다 (광폭 멈춤 FrenzyFreeze·칼바람 BladeStormFx가 번쩍을 지우는 길 그대로).
static func left(e: Node, game_left: float) -> float:
	if not e.has_meta(END_MS) or game_left <= 0.0:
		return game_left
	return maxf(float(int(e.get_meta(END_MS)) - GameTime.now_ms()) / 1000.0, 0.0)


## 번쩍 세기 계산의 전체 길이: 대장급은 BossFlashData.flash_time, 그 밖은 normal.
static func total(e: Node, normal: float) -> float:
	return BossFlashData.get_default().flash_time if e.has_meta(END_MS) else normal
