class_name BarChips
extends RefCounted
## 정예·중장 머리 위 막대마다 '방금 깎인 자국' (위쪽 대장 띠 BossBarView와 같은 규칙·같은 값): 잠깐 남았다가 따라 내려간다.

## 적 번호 → [자국 비율, 남은 기다림].
var _at := {}


## list = EnemyBars.bars(). 목록에 없는 적은 잊는다.
func step(list: Array, delta: float) -> void:
	var next := {}
	for b: Array in list:
		if not (b[2] or b[3]):
			continue
		var id: int = (b[5] as Object).get_instance_id()
		next[id] = _next(_at.get(id, [1.0, BossBarView.CHIP_DELAY]), b[1], delta)
	_at = next


## 이 적의 자국 비율 (없으면 0).
func of(e: Object) -> float:
	var s: Array = _at.get(e.get_instance_id(), [])
	return 0.0 if s.is_empty() else s[0]


static func _next(s: Array, ratio: float, delta: float) -> Array:
	var chip: float = s[0]
	var wait: float = s[1]
	if chip <= ratio:
		return [ratio, BossBarView.CHIP_DELAY]
	if wait > 0.0:
		return [chip, wait - delta]
	return [move_toward(chip, ratio, BossBarView.CHIP_SPEED * delta), 0.0]
