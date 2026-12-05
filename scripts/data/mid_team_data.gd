class_name MidTeamData
extends Resource
## 지옥 '함께 싸우기' — 정예·중간 우두머리 합 (MidTeam, 메인 12-05 '가'): 무리 하나가 예고를 걸면 다른 하나가 반 박자 늦게
## 영웅이 피할 쪽에 예고를 건다. 숫자(체력·피해·예고 길이)는 그대로, 언제·어디를 치는지만. 데이터: data/combat/mid_team.tres.

## 둘째가 예고를 시작하기까지 (첫 예고 뒤, 초). 둘째의 쉬는 시간을 이만큼으로 당긴다 (예고 자체 길이는 그대로).
@export var delay: float = 0.4
## 둘째 예고 자리: 영웅에서 첫 놈→영웅 줄의 옆으로 이만큼(px).
@export var side_px: float = 140.0
## 짝이 될 수 있는 거리 (첫 놈에서, px).
@export var partner_range: float = 600.0
## 같은 놈이 다시 둘째가 되기까지 (초).
@export var pair_gap: float = 4.0
## 둘째 예고가 이 초 안에 시작돼야 옆 자리로 옮긴다 (늦으면 원래대로 영웅을 겨눔).
@export var cue_window: float = 1.2
## 빠질 길 확인: 영웅에서 escape_reach px 둘레 escape_dirs 방향 (+ 제자리) 가운데 하나는 두 예고 밖이어야 한다.
@export var escape_reach: float = 180.0
@export var escape_dirs: int = 8
## 영웅 몸 반지름 (예고 안인지 볼 때 더함).
@export var hero_radius: float = 22.0

static var _cached: MidTeamData


static func get_default() -> MidTeamData:
	if _cached == null:
		_cached = load("res://data/combat/mid_team.tres") as MidTeamData
		if _cached == null:
			_cached = MidTeamData.new()
	return _cached
