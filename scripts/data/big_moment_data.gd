class_name BigMomentData
extends Resource
## 큰 순간 소리·진동 (12-16 '썰렁' 점검 → 메인 승인 시험판): 평소 칼 소리(−8 dB) 위로 북·징을 올리고,
## 큰 순간에만 음악을 잠깐 낮추고, 진동이 없던 큰 순간에 한 번짜리 진동을 준다 (진동 무늬 HapticBook은 쓰지 않음 —
## 12-09 사용자가 가·나를 고르지 않아 뺀 것 그대로). 있는 소리만 (새 소리 없음). 시험 스위치 '큰 순간 소리' 켬/지금.
## moments: 상황 id → {"snd": [[소리, 더할 dB, 음높이], …], "hap": [ms, 세기], "duck": [음악 dB, 유지 초], "replace": 참이면 그 자리 예전 소리 대신}
## id: pilsal_arm 필살 예고 · pilsal_last 마지막 칼 · pilsal_fail 못 깸 · phase 국면 · frenzy 광폭 · groggy 그로기(휘청) ·
##     groggy_end 일어섬 · call 부르기 외침 · big_beat 큰 박자 외침 · elite 정예 등장 · dash 내닫기 · counter 반격 · kill 잡몹 처치
const PATH := "res://data/audio/big_moments.tres"

@export var on: bool = true
@export var moments: Dictionary = {}
## 큰 순간 멈춤을 묶임(stop_merge)에서 빼기 (important).
@export var keep_stops: bool = true
## 큰 순간 뒤 평타 진동 쉼 (초, 연구 12-17 4번: 큰 진동이 평타 진동에 묻히지 않게). 0이면 안 쉼.
@export var quiet_after: float = 0.25
## 평타 진동 A/B (연구 12-17 8번): 0 가 지금 그대로 · 1 나 3타(기술 명중)만 · 2 다 1·2타는 6ms·0.2로 약하게.
@export_enum("가 지금", "나 3타만", "다 1·2타 약하게") var basic_hit_mode: int = 0

static var _cached: BigMomentData


static func get_default() -> BigMomentData:
	if _cached == null:
		_cached = load(PATH) as BigMomentData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BigMomentData.new()
			_cached.on = false
	return _cached


## 켜져 있고 이 id가 있으면 그 칸 (없으면 빈 사전).
func entry(id: StringName) -> Dictionary:
	if not on or not moments.has(id):
		return {}
	return moments[id]
