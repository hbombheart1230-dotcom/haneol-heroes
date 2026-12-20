class_name Live3DStateLookData
extends Resource
## 상태별 몸 재질 한 벌 (12-20 사용자: 붙인 그림 말고 몸의 색·질감으로). shaders/live3d_state.gdshader 값.
## 모용희 = 얼음 (변신 뒤에만, 발끝에서 머리로 번져 오름), 소다 = 불타는 배 (늘). 적 색을 바꾸는 건 이 상태일 때만 (사용자 예외).

## 켜지는 때: 거인 변신 뒤에만 (GiantForm.progress만큼 번져 오름). 끄면 늘 켜짐.
@export var on_giant: bool = false
## 원래 그림을 상태 색으로 기울이는 정도 (0 = 그대로, 1 = 다 덮음) — 원래 무늬가 비쳐 보이게 1 아래로.
@export var tint: Color = Color(1, 1, 1)
@export_range(0.0, 1.0) var tint_amount: float = 0.5
## 원래 명암을 살리는 정도 (1 = 원래 밝기 그대로 색만).
@export_range(0.0, 1.0) var keep_shade: float = 0.8

@export_group("결 (서리 결정 / 나무결)")
@export var grain_color: Color = Color(1, 1, 1)
@export var grain_amount: float = 0.2
@export var grain_scale: float = 20.0
## 축마다 결 늘임 (나무결 = 세로로 긴 결: y를 작게).
@export var grain_stretch: Vector3 = Vector3.ONE

@export_group("깨진 금")
@export var crack_color: Color = Color(1, 1, 1, 0.8)
@export var crack_scale: float = 5.0
@export var crack_width: float = 0.04
## 금이 덮는 몸 비율 (0 = 없음, 1 = 몸 전체 그물).
@export_range(0.0, 1.0) var crack_cover: float = 0.5
## 금 빛 세기와 숨 쉬는 밝기 (초당 바퀴, 가장 어두울 때 배율).
@export var crack_glow: float = 0.0
@export var pulse_hz: float = 0.0
@export_range(0.0, 1.0) var pulse_min: float = 1.0

@export_group("테·광")
## 가장자리 빛 (프레넬): 차가운 테 / 그을린 테.
@export var rim_color: Color = Color(1, 1, 1)
@export var rim_amount: float = 0.0
@export var rim_power: float = 3.0
## 반사 세기·거칠기 (얼음 광 = 반사 높고 매끈).
@export var spec: float = 0.5
@export var rough: float = 1.0

@export_group("번져 오름 (on_giant)")
## 경계 부드러움·붓결 들쭉날쭉 (몸 높이 비율), 경계 빛.
@export var reveal_soft: float = 0.06
@export var reveal_brush: float = 0.14
@export var front_color: Color = Color(1, 1, 1)
@export var front_glow: float = 0.0


## 셰이더 값으로.
func apply_to(m: ShaderMaterial) -> void:
	for k in ["tint_amount", "keep_shade", "grain_amount", "grain_scale", "grain_stretch", "crack_scale", "crack_width", "crack_cover",
			"crack_glow", "pulse_hz", "pulse_min", "rim_amount", "rim_power", "spec", "rough", "reveal_soft", "reveal_brush", "front_glow"]:
		m.set_shader_parameter(k, get(k))
	for k in ["tint", "grain_color", "crack_color", "rim_color", "front_color"]:
		m.set_shader_parameter(k, get(k))
