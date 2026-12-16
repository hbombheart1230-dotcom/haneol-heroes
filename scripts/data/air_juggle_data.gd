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
## 공중에서 맞으면 이만큼(px) 더 오르게. 12-16 실제 장면: 2타→3타가 닿는 사이 0.61초 — 40이면 3타 전에 내려앉아 60.
@export var relift_px: float = 60.0
## 다시 띄우기 상한, 난이도 차례 (보통·어려움·지옥): 어려움부터 잡몹이 공중에서 몸을 튼다 (낙법).
@export var cap_by_mode: PackedInt32Array = PackedInt32Array([3, 2, 1])
## 마지막으로 띄운 뒤 이만큼(초) 안 맞으면 중력 drop_mult배로 떨어진다 (2타→3타 0.61초보다 조금 짧게, 0.35면 3타가 못 닿음).
@export var drop_after: float = 0.55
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
## 띄울 때 벌리기 (뇌진격, 12-16 main): 끌려 한 점에 모인 잡몹이 공중에서 겹쳐 하나로 보여서, 띄우는 순간 가운데에서
## 바깥으로 spread_px씩 — 모인 쪽 평균 각을 가운데로 spread_step_deg 간격 부채 (최대 ±90°: 영웅 쪽으로는 안 밂).
@export var spread_px: float = 50.0
@export var spread_step_deg: float = 45.0
@export_group("위로 읽기 (AirLook, 20.9 '위로 띄워야지')")
## 켜면: 그린 높이 = 물리 × up_mult (up_max_px 쪽으로 눌림), 그림자 작고 옅게, 몸 살짝 크게, 띄울 때 흙기둥. 체공 시간은 그대로.
@export var up_look: bool = true
@export var up_mult: float = 2.4
@export var up_max_px: float = 300.0
## 가장 높을 때 발밑 그림자 크기·진하기 배율.
@export var up_shadow_scale: float = 0.45
@export var up_shadow_alpha: float = 0.35
## 가장 높을 때 몸 크기 더하기 (0.12 = 12%).
@export var up_body_scale: float = 0.12
## 뇌진격으로 함께 뜬 무리: 가장 높을 때 양 끝 몸의 좌우 비킴 (px)·가운데 몸 높이 더하기 (0.15 = 15%) — 분수 모양.
@export var up_side_px: float = 80.0
@export var up_stagger: float = 0.15
## 띄울 때 발밑에서 솟는 흙기둥 (slam_streak_tex 붓 획, slam_dust_color) 너비·오르는 시간.
@export var up_column_width: float = 40.0
## 흙기둥 색: 먹 (밝은 흙빛은 누런 땅에 묻혔다, 12-16 캡처). 내리꽂기 먹 자취와 달리 아래→위로 자라고 옅다.
@export var up_column_color: Color = Color(0.1, 0.08, 0.07, 0.55)
@export var up_column_rise: float = 0.18
@export_group("내리꽂기 그림 (AirSlamFx)")
## 3타 내리꽂기: 맞은 높이 → 발 세로 먹 자취, 땅에 닿으면 발밑 먹 먼지 (영웅 날아감과 같은 붓 그림), 흔들림.
@export var slam_streak_tex: Texture2D
@export var slam_streak_width: float = 26.0
@export var slam_dust_tex: Texture2D
@export var slam_dust_size: float = 90.0
@export var slam_life: float = 0.35
@export var slam_ink: Color = Color(0.07, 0.06, 0.06, 0.75)
## 발밑 흙먼지 색 (밝은 흙빛 — 먹색이면 3타 부채·적 몸에 묻힘, 12-16 Codex).
@export var slam_dust_color: Color = Color(0.93, 0.86, 0.7, 0.9)
@export var slam_shake: float = 0.2
## 그림 칸 (z): 3타 부채·불꽃 위 — 땅 칸(-1)이면 3타 자기 그림에 묻힌다 (12-16 캡처).
@export var slam_z: int = 3
@export_group("")

static var _cached: AirJuggleData


static func get_default() -> AirJuggleData:
	if _cached == null:
		_cached = load(PATH) as AirJuggleData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = AirJuggleData.new()
		if OS.is_debug_build() and OS.get_environment("HH_AP_AIR_JUGGLE") == "0":
			_cached.enabled = false  # 짝 측정 '전' (시뮬만, 시험 스위치 '끔' 차례와 같음)
		if OS.is_debug_build() and OS.get_environment("HH_AP_AIR_UP") == "0":
			_cached.up_look = false  # 20.9 모습 (나란히 비교 GIF·짝 측정)
	return _cached


func gravity() -> float:
	return EnemyAir.gravity_for(ref_px, float_time)


func cap_for(mode: int) -> int:
	return cap_by_mode[clampi(mode, 0, cap_by_mode.size() - 1)] if not cap_by_mode.is_empty() else 3
