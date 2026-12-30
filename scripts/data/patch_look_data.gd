class_name PatchLookData
extends Resource
## 바닥 장판의 재질 하나 (PatchFloor · ground_patch.gdshader, 27 사용자 "바닥에 녹색 디버프 그림 완전 별로"): 색과 결만 — 판정·시간은 GroundPatchData.
## 모두 한 셰이더의 값이라 재질이 늘어도 셰이더는 하나다.

## 색: 깊은 데 · 몸 · 밝은 데 · 빛 · 가장자리 먹.
@export var deep: Color = Color(0.12, 0.2, 0.08)
@export var body: Color = Color(0.3, 0.45, 0.18)
@export var light: Color = Color(0.6, 0.72, 0.35)
@export var shine: Color = Color(0.97, 1.0, 0.86)
@export var ink: Color = Color(0.07, 0.09, 0.05)
## 진하기 (1 = 바닥이 안 비침) · 가장자리 들쭉날쭉한 몫 (반지름의, 안쪽으로만, 0.1까지 = 그림 끝과 판정 끝의 차이) · 가장자리가 바닥에 스며 옅어지는 폭(px).
@export_range(0.0, 1.0) var cover: float = 0.85
@export_range(0.0, 0.1) var ragged: float = 0.08
@export var bleed: float = 34.0
## 붓으로 번진 끝 (39): 물감 몸이 반지름의 이 몫까지 털 결대로 물러나고 판정 끝까지는 옅은 번짐 (0 = 전과 같음).
@export_range(0.0, 0.4) var fray: float = 0.0
## 판정 끝의 가는 젖은 선 진하기.
@export_range(0.0, 1.0) var line: float = 0.75
## 결: 크기(px) · 흐르는 빠르기 · 세기.
@export var grain_px: float = 120.0
@export var flow: float = 0.12
@export var grain: float = 0.5
## 흐르는 빛 붓결 세기 · 밟은 발에 늘어붙는 실 (0 = 방울만 튐).
@export var gloss: float = 0.9
@export_range(0.0, 1.0) var sticky: float = 0.0
## 올라오는 방울 (칸마다 하나가 부풀다 터짐): 많음 0~1 · 가장 큰 반지름(px) · 거품처럼 뭉침 0~1.
@export_range(0.0, 1.0) var bubbles: float = 0.0
@export var bubble_px: float = 13.0
@export_range(0.0, 1.0) var foam: float = 0.0
## 물결 (둥근 파문이 여기저기) 세기 · 개구리밥 많음.
@export_range(0.0, 1.0) var ripples: float = 0.0
@export_range(0.0, 1.0) var weeds: float = 0.0
## 끝선 안쪽에 물감이 몰린 띠 · 결을 옆으로 늘이는 배(모래·연기) · 하늘빛 반사(맑은 물).
@export_range(0.0, 1.0) var tide: float = 0.35
@export var stretch: float = 1.0
@export_range(0.0, 1.0) var sky: float = 0.0
## 갈라진 금 세기 · 조각 크기(px) · 색 · 속이 달아오름(잉걸).
@export_range(0.0, 1.0) var cracks: float = 0.0
@export var crack_px: float = 60.0
@export var crack: Color = Color(1, 1, 1)
@export_range(0.0, 1.0) var glow: float = 0.0
## 깨진 얼음판 (33): 둘레가 모난 조각으로 끊기고 겹친 판이 한 장으로 이어짐 · 가운데가 비침 (갈라진 금이 있을 때만). 0 = 전과 같음.
@export_range(0.0, 1.0) var shatter: float = 0.0
@export_range(0.0, 1.0) var hollow: float = 0.0
## 알갱이(눈·모래) · 잎 사이로 든 볕(그늘).
@export_range(0.0, 1.0) var specks: float = 0.0
@export_range(0.0, 1.0) var dapple: float = 0.0


## 프로젝트 설정 hh/art/patch_lite = true면 가벼운 쪽: 바탕 결·스밈·끝선·갈라진 금만 남긴다 (폰에서 느리면. 색과 판정 끝은 그대로).
const LITE := "hh/art/patch_lite"
const LITE_OFF: PackedStringArray = ["gloss", "sky", "bubbles", "ripples", "weeds", "specks"]


static func lite() -> bool:
	return bool(ProjectSettings.get_setting(LITE, false))


func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PatchFloor.SHADER
	for k: String in ["deep", "body", "light", "shine", "ink", "crack"]:
		m.set_shader_parameter(k + "_col", get(k))
	for k: String in ["cover", "ragged", "bleed", "fray", "line", "grain_px", "flow", "grain", "gloss", "sticky", "bubbles", "bubble_px", "foam", "ripples", "weeds",
			"tide", "stretch", "sky", "cracks", "crack_px", "glow", "specks", "dapple", "shatter", "hollow"]:
		m.set_shader_parameter(k, get(k))
	if lite():
		for k in LITE_OFF:
			m.set_shader_parameter(k, 0.0)
	return m
