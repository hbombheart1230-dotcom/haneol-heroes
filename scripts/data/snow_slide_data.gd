class_name SnowSlideData
extends Resource
## 위에서 무너져 내리는 눈 한 벌 (30 갈다합 필살): 매달린 처마눈(PilsalSnowView)과 영웅 쪽 눈사태(SnowSlide)가 같은 눈을 쓴다. 그림만 — 판정·때는 필살이 정한다.

@export var palette: FlowPaletteData
@export_group("눈사태")
## 앞 끝이 떠나는 자리 (영웅에서 뒤로 px)와 살 곳 줄 앞에 남기는 틈 px. 칠 때 앞 끝이 줄에 닿는다.
@export var start_px: float = 720.0
@export var lip_px: float = 22.0
## 밀려오는 빠르기: 1 = 고르게, 클수록 처음엔 천천히 갈수록 빠르게.
@export var ease_in: float = 1.9
## 몸이 앞 끝에서 꼬리까지 긴 px, 친 뒤 꼬리가 앞 끝까지 쓸려 오는 초.
@export var depth_px: float = 430.0
@export var tail_sec: float = 0.5
## 앞에서 구르는 큰 눈덩이 수와 반지름 px, 사이의 작은 덩이 수와 반지름.
@export var boulders: int = 4
@export var boulder_px: Vector2 = Vector2(98, 140)
## 눈의 몸은 앞 끝에서 이만큼 뒤처진다: 큰 눈덩이가 몸에 묻히지 않고 앞에서 구르게.
@export var body_lag_px: float = 125.0
@export var clods: int = 14
@export var clod_px: Vector2 = Vector2(16, 38)
## 피어오르는 가루: 초당 수, 반지름 px, 칠 때 한꺼번에.
@export var puffs: float = 34.0
@export var puff_px: Vector2 = Vector2(38, 78)
@export var burst: int = 22
@export_group("처마눈")
## 밑단이 내려온 높이 (화면 높이의 몫): 처음 → 다 쌓임. 대장 머리는 가리지 않는다.
@export var hang: Vector2 = Vector2(0.2, 0.27)
## 고함마다 금이 가는 자리 (화면 폭의 몫, 가운데 = 0)와 그 오른쪽이 내려앉는 px.
@export var crack_at: Vector3 = Vector3(-0.24, 0.2, -0.03)
@export var crack_drop: Vector3 = Vector3(16, -20, 26)
## 풀렸을 때 갈다합에게 떨어지는 덩이 수와 반지름 px, 쌓여 있는 초.
@export var chunks: int = 20
@export var chunk_px: Vector2 = Vector2(24, 54)
@export var pile_sec: float = 1.5


## 셰이더 재질 (색·잡음·씨).
func material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("seed", VfxRng.f())
	for k: String in ["hot", "core", "body", "deep", "ink"]:
		m.set_shader_parameter(k, palette.get(k))
	return m
