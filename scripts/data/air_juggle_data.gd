class_name AirJuggleData
extends Resource
## 띄워서 패기 (사용자 12-16 광개토 안 B): 잡몹만 띄우고, 공중에서 맞으면 다시 띄우고, 강타가 내리꽂는다.
## 시험 스위치 '띄워서 패기' (data/feel/test_toggles.tres)가 enabled를 켜고 끈다. 끄면 띄우기·다시 띄우기·내리꽂기·살짝 뜸이 모두 없다.
## 어떤 기술이 띄우는지는 영웅 데이터 칸 (기술 air_launch_px·air_hold·air_pop_px, 평타 air_relift·air_slam).

const PATH := "res://data/combat/air_juggle.tres"

@export var enabled: bool = true
## 처음 띄우기: 높이 ref_px를 float_time초 동안 뜨게 하는 중력 (더 높이 띄우면 그만큼 오래).
@export var ref_px: float = 70.0
@export var float_time: float = 0.6
## 공중에서 맞으면 이만큼(px) 더 오르게.
@export var relift_px: float = 40.0
## 다시 띄우기 상한, 난이도 차례 (보통·어려움·지옥): 어려움부터 잡몹이 공중에서 몸을 튼다 (낙법).
@export var cap_by_mode: PackedInt32Array = PackedInt32Array([3, 2, 1])
## 마지막으로 띄운 뒤 이만큼(초) 안 맞으면 중력 drop_mult배로 떨어진다.
@export var drop_after: float = 0.35
@export var drop_mult: float = 3.0
## 강타 내리꽂기 속도 (px/s, 아래로).
@export var slam_speed: float = 900.0
## 바닥에 닿은 뒤 묶이는 시간 (초). tech_mode 난이도부터는 몸을 틀어 서서 내려온다 (0).
@export var land_stun: float = 0.25
@export var tech_mode: int = 1
## 무거운 잡몹 (넉백 배율 × 갑옷이 이보다 작으면) 높이 배율. 넉백 배율이 still_k 이하면 안 뜬다 (말뚝 같은 것).
@export var heavy_below: float = 0.5
@export var heavy_mult: float = 0.5
@export var still_k: float = 0.05

static var _cached: AirJuggleData


static func get_default() -> AirJuggleData:
	if _cached == null:
		_cached = load(PATH) as AirJuggleData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = AirJuggleData.new()
		if OS.is_debug_build() and OS.get_environment("HH_AP_AIR_JUGGLE") == "0":
			_cached.enabled = false  # 짝 측정 '전' (시뮬만, 시험 스위치 '끔' 차례와 같음)
	return _cached


func gravity() -> float:
	return EnemyAir.gravity_for(ref_px, float_time)


func cap_for(mode: int) -> int:
	return cap_by_mode[clampi(mode, 0, cap_by_mode.size() - 1)] if not cap_by_mode.is_empty() else 3
