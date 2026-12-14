class_name DashAfterInvulnData
extends Resource
## 내닫기 끝 무적 (사용자 12-13 'A'): 내닫기가 끝난 뒤 HeroData.dash_after_invuln초 더 무적. 네 영웅 공통 켬/끔과 테두리 색.
## 스쳐 피하기 무적(evade 1.0초)과 겹치면 긴 쪽 (Player.is_invulnerable가 둘 다 본다). 테두리는 먹빛 (금색·빨강 아님).

const PATH := "res://data/feel/dash_after_invuln.tres"

## 끄면 내닫기 끝 무적 없음 (시험 스위치).
@export var enabled: bool = true
## 내닫기 끝 무적 동안 몸 테두리 색 (EvadeRim, 먹빛).
@export var rim_color: Color = Color(0.1, 0.08, 0.07, 0.75)

static var _cached: DashAfterInvulnData


static func get_default() -> DashAfterInvulnData:
	if _cached == null:
		_cached = load(PATH) as DashAfterInvulnData
		if _cached == null:
			_cached = DashAfterInvulnData.new()
	return _cached


## 이 영웅의 내닫기 끝 무적 초 (꺼져 있으면 0).
static func seconds(h: HeroData) -> float:
	return h.dash_after_invuln if h != null and get_default().enabled else 0.0
