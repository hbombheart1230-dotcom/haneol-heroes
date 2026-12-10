class_name HeroLookGrowth
extends Resource
## 기술 모습 성장 (사용자 2026-12-06 '가'): 그 영웅이 (전장, 난이도)를 처음 깰 때마다 한 단계, 최대 4 (LookTier).
## 힘·크기·수·판정·박자는 그대로 — 결만 바뀐다. 판 안 단계(SkillGrowthData: 크기·고리·컷인·한 수)와 따로.
## 단계: 1 물듦 (색 띠가 짙은 줄로, VfxRamp.deep) · 2 먹 꼬리 · 3 붓 번짐 · 4 소리 겹 (+ 가장자리 금선).
## 먹 꼬리·번짐·금선은 그림 밑 같은 모양 먹 그림자(VfxInkShadow)를 다시 쓴다 (새 셰이더·노드 없음, LookDecor).

## 이 영웅 기술 그림의 색 띠 (줄 번호로 영웅을 안다).
@export var ramp: VfxRamp
## 먹 꼬리 (2단계부터): 그림을 나아가는 쪽(방향 없으면 그림 각도) 반대로 그림 지름 × offset만큼 민 같은 모양 먹. 진하기·크기 배율·색.
@export var tail_alpha: float = 0.7
@export var tail_offset: float = 0.4
@export var tail_size: float = 0.9
@export var tail_color: Color = Color(0.06, 0.05, 0.08)
## 붓 번짐 (3단계부터): 그림 밑에 조금 크게 깐 먹 (가장자리가 번져 보이게).
@export var bleed_alpha: float = 0.6
@export var bleed_size: float = 1.35
@export var bleed_color: Color = Color(0.06, 0.05, 0.08)
## 소리 겹 (4단계): 기술을 쓸 때 한 겹 더 (data/audio/sfx_bank.tres 이름, 비면 없음)와 가장자리 금선
## (그림 밑에 조금 크게 깐 금, 진하기 0이면 없음).
@export var sfx_layer: StringName = &""
@export var sfx_pitch: float = 1.0
@export var rim_alpha: float = 0.85
@export var rim_size: float = 1.12
@export var rim_color: Color = Color(1.0, 0.86, 0.5)
## 4단계 표지 (판 밖 결, 사용자 2026-12-06 '가' 시험): 기술 그림 둘레에 금빛 붓 점·별 몇 개 (VfxPieces.glint, 빛 층).
## 수(0이면 없음)·크기(그림 지름 배)·색·별 모양·둘레 반경(그림 지름 배)·머무는 초. 모양·크기·판정은 그대로.
@export var sig_count: int = 0
@export var sig_size: float = 0.09
@export var sig_color: Color = Color(1.0, 0.86, 0.45)
@export var sig_star: bool = false
@export var sig_spread: float = 0.55
@export var sig_life: float = 0.5
## true면 빛(더하기) 대신 먹 점 (보통 섞기 층, sig_color는 짙은 먹) — 밝은 종이 바탕 영웅 (사임당, 2026-12-06 사용자 '추천대로').
@export var sig_ink: bool = false
## 단계가 오른 다음 판 첫 기술: 가장자리 금빛 테가 이 초 동안 (0이면 없음).
@export var fresh_rim_time: float = 0.4
@export var fresh_rim_alpha: float = 0.9
