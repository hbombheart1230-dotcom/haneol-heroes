class_name FillerCards
extends Resource
## 기본 보상 패 모음 (사용자 12-15 '나', FillerCard): 강화 패가 count장보다 모자라면 (갈래 잠금으로 반대 갈래가 빠지고
## 잠긴 갈래·공용 패가 다 찼을 때) 남은 자리를 이 패로 채운다. 네 영웅 공통. 데이터: data/upgrades/filler_cards.tres.

const PATH := "res://data/upgrades/filler_cards.tres"

@export var cards: Array[FillerCard] = []

static var _cached: FillerCards


static func get_default() -> FillerCards:
	if _cached == null:
		_cached = load(PATH) as FillerCards if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = FillerCards.new()
	return _cached


## hand가 count장보다 적으면 기본 보상 패로 채운 새 배열 (이미 든 패는 다시 넣지 않음).
## rng를 주면 기본 보상 패 순서를 섞는다 (한 자리만 빌 때 늘 같은 패가 뜨지 않게). 없으면 데이터 순.
static func top_up(hand: Array[UpgradeDef], count: int, rng: RandomNumberGenerator = null) -> Array[UpgradeDef]:
	var out: Array[UpgradeDef] = hand.duplicate()
	var order: Array[FillerCard] = get_default().cards.duplicate()
	if rng:
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := order[i]
			order[i] = order[j]
			order[j] = tmp
	for c in order:
		if out.size() >= count:
			break
		if c and not out.has(c):
			out.append(c)
	return out
