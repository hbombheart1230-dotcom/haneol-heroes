class_name EvadeInvulnData
extends Resource
## 회피 무적 바꾸기 (시험 화면 '회피 무적: 1.0 / 0.4 / 0', 12-10): 예고를 내닫기로 빠져나갔을 때 주는 무적 (Player.register_evade)만.
## 내닫기 무적(dash_duration)·evaded 신호(반격 시간)·last_evade_big은 그대로. 모든 영웅·모든 적.
## 시험판(TestToggles.enabled)에서만 override를 쓴다 (시험판 기본 0 — 사용자 19.2b 12-11, 파일 data/feel/evade_invuln.tres), 릴리스는 늘 영웅 값 (HeroData.evade_invuln_time).
## 시뮬은 HH_EVADE_INVULN=0.4 처럼 (먼저 본다).

const PATH := "res://data/feel/evade_invuln.tres"

@export var override: float = 1.0

static var _data: EvadeInvulnData


## 지금 쓸 회피 무적 (초).
static func time(hero_value: float, env: String = OS.get_environment("HH_EVADE_INVULN")) -> float:
	if env != "" and env.is_valid_float() and (OS.is_debug_build() or TestToggles.enabled()):  # 출시 빌드는 환경 변수 무시 (Codex 192b2)
		return maxf(env.to_float(), 0.0)
	if _data == null:
		_data = load(PATH) as EvadeInvulnData  # 한 번만 읽는다 (같은 자원이라 시험 단추 값도 그대로 보인다)
	var d := _data
	return maxf(d.override, 0.0) if d and TestToggles.enabled() else hero_value
