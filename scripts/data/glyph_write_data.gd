class_name GlyphWriteData
extends Resource
## 붓으로 써지는 글자 수치 (세종 정음진 12-16, GlyphWriter·JamoStrokes): 글자가 바른 획순으로 먹 방울을 이어 써지고 →
## 옅게 빛난 뒤 → 날아간다. 그림은 먹 방울(brush_dot) 한 장을 겹쳐 찍어 글자 모두가 한 묶음으로 그려진다 (돌림·변환 없음).
## 색은 영웅 글자 색(청록·흰빛)과 먹 — 금빛·보라·빨강 없음.

@export var dot_tex: Texture2D
@export_group("붓 획")
## 점 사이 (글자 칸 몫), 획 굵기 (칸 몫), 획 첫머리 눌림·획 끝 굵기 배율.
@export var spacing: float = 0.05
@export var thick: float = 0.12
@export var press: float = 1.3
@export var taper: float = 0.6
## 먹 밑칠: 점마다 이 배율로 크게, under_step개마다 하나 (글자 둘레 먹 테두리, 밝은 바닥에서 읽히게).
@export var under_k: float = 1.45
@export var under_step: int = 2
@export var ink: Color = Color(0.05, 0.06, 0.08, 0.65)
## 한지 물칠: 먹 밑칠보다 먼저, 획을 따라 크고 옅은 한지빛 방울 (wash_k 배율, wash_step개마다 하나) — 갈색·어두운 바닥에서도
## 먹 테두리와 금빛 글자가 떠 보이게 (사용자 20.10 "세종 정음진 좀 안보여", Codex: 가는 먹 획·금 글자가 갈색 바닥에 묻힘). a 0 = 없음.
@export var wash: Color = Color(0.96, 0.92, 0.8, 0.0)
@export var wash_k: float = 2.3
@export var wash_step: int = 3
@export_group("써지기 · 빛남 (스물여덟 자)")
## 글자 하나가 써지는 시간(초), 글자 사이 시작 간격(초), 다 써진 뒤 빛나는 시간(초) — 그 뒤 날아간다.
@export var write_time: float = 0.14
@export var stagger: float = 0.008
@export var glow_time: float = 0.1
## 빛남: 글자 색 번짐 점 크기 배율·불투명도.
@export var glow_k: float = 2.4
@export var glow_alpha: float = 0.22
## 써지는 자리: 고리 가운데에서 두 겹 반지름(px) — 짝수 글자 안쪽, 홀수 바깥쪽. 겨눈 적 무리를 둘러싸고 (덮지 않게) 겹치지 않게.
@export var radii: Vector2 = Vector2(150, 196)
## 써지는 글자 크기 = 글자 탄 크기(burst_px) × 이 값.
@export var size_k: float = 0.9
## 날아가는 끝 이 초 동안 옅어진다.
@export var fade_out: float = 0.15


## 다 써지고 빛나 날아가는 때 (글자 n개).
func launch_at(n: int) -> float:
	return stagger * maxi(n - 1, 0) + write_time + glow_time
