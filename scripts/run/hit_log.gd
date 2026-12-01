class_name HitLog
extends RefCounted
## 한 판에서 영웅이 무엇에 몇 번 맞았는지 센다 (쓰러짐 화면 "가장 많이 맞은 것" 한 줄용, 순수 기록).
## 원인 이름: contact(적이 붙어서) · arrow(날아온 화살) · attack(예고된 공격) · mark(우두머리가 깐 예고) · lane(함포 띠) · fire(불길).

var counts: Dictionary = {}
var total := 0
var last: StringName = &""


func note(cause: StringName) -> void:
	counts[cause] = int(counts.get(cause, 0)) + 1
	total += 1
	last = cause


## 가장 많이 맞은 원인 (같으면 나중에 맞은 쪽이 아니라 마지막 맞은 원인을 앞세운다). 한 번도 안 맞았으면 빈 이름.
func top() -> StringName:
	var best: StringName = &""
	var best_n := 0
	for k: StringName in counts:
		var n: int = counts[k]
		if n > best_n or (n == best_n and k == last):
			best = k
			best_n = n
	return best
