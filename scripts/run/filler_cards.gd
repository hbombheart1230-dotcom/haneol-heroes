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


## hand가 count장보다 적으면 기본 보상 패로 채운 새 배열 (이미 든 패는 다시 넣지 않음, 순서는 데이터 순).
static func top_up(hand: Array[UpgradeDef], count: int) -> Array[UpgradeDef]:
	var out: Array[UpgradeDef] = hand.duplicate()
	for c in get_default().cards:
		if out.size() >= count:
			break
		if c and not out.has(c):
			out.append(c)
	return out
