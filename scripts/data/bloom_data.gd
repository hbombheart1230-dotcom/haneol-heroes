class_name BloomData
extends Resource
## 빛 번짐(블룸) 시험 (연구 12-13 '효과 자연스러움'): 엔진 기본 WorldEnvironment glow를 2D 화면(배경 = 캔버스)에 건다.
## gl_compatibility에서도 glow가 된다 (Godot 4.3부터). 렌더러·엔진은 그대로, 판에 노드 하나 (Bloom.attach).
## 시험 스위치 '빛 번짐' 끔/켬 (test_toggles.tres → enabled, 기본 끔 — 폰 비용 재기 전).

@export var enabled: bool = false
## 켜면 화면을 HDR로 그린다 (Viewport.use_hdr_2d): 더하기 빛이 겹친 곳만 1을 넘어 번진다 (밝은 한지 바닥은 안 번짐).
## 끄면 문턱(glow_hdr_threshold) 아래 밝기도 번져 한지 바닥까지 뿌예진다.
@export var hdr_2d: bool = true
## 걸 환경 (glow_* 값은 이 자원에서 고친다).
@export var environment: Environment
