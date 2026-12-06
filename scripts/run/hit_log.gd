class_name HitLog
extends RefCounted
## 한 판에서 영웅이 무엇에 몇 번 맞았는지 센다 (쓰러짐 화면 "가장 많이 맞은 것" 한 줄용, 순수 기록).
## 원인 이름: contact(적이 붙어서) · arrow(날아온 화살) · attack(예고된 공격) · mark(우두머리가 깐 예고) · lane(함포 띠) · fire(불길).

var counts: Dictionary = {}
var total := 0
var last: StringName = &""
## 시험 계측 (probe/blind-hits 전용, 동작 같음): 지금 피해를 주려는 쪽(적)과 마지막으로 친 쪽.
static var cur: Object
var src: Object


func note(cause: StringName) -> void:
	counts[cause] = int(counts.get(cause, 0)) + 1
	total += 1
	last = cause


## 가장 많이 맞은 원인 (같으면 마지막에 맞은 원인이 앞선다). 한 번도 안 맞았으면 빈 이름.
func top() -> StringName:
	var best: StringName = &""
	var best_n := 0
	for k: StringName in counts:
		var n: int = counts[k]
		if n > best_n or (n == best_n and k == last):
			best = k
			best_n = n
	return best
