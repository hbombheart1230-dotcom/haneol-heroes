class_name BossFlagData
extends Resource
## 깃발 A (메인 12-13, BossFrameData.flag — 와키자카 군기): 군기가 서면 '깃발을 꺾어라' 큰 붓글씨 + 소리 (판마다 앞 몇 번만 크게),
## 서 있는 동안 우두머리를 치면 회색·흰 먹 튐 '막힘', 군기를 꺾으면 우두머리 무력화 게이지를 크게 깎는다. 비면 끔.

@export_group("멀리 군기 안내 (BossFlagGuide, 12-17 '안 보임')")
## 군기 → 우두머리 끊긴 붓 줄 (한지빛 + 먹 그림자), 화면 밖 군기는 가장자리 붓 화살표. 빨강·금 아님.
@export var guide_color: Color = Color(0.95, 0.91, 0.82, 0.85)
@export var guide_shadow: Color = Color(0.04, 0.03, 0.05, 0.6)
@export var guide_thick: float = 12.0
@export var guide_dash: float = 46.0
@export var guide_gap: float = 24.0
## 가장자리 화살표 크기(px) · 화면 끝에서 안쪽(px) · 숨 빠르기(Hz).
@export var guide_arrow: float = 100.0
@export var guide_inset: float = 46.0
@export var guide_pulse: float = 1.6
## 겉 (12-17 사용자 "너무 뜬다 색이나 디자인이" → 고를 두 안): 0 지금 (한지빛 끊긴 줄·화살촉·고리) · 1 마른 붓 먹실 (가늘고 끊기며
## 군기에서 와키 쪽으로 옅어짐, 가장자리 붓 꺾쇠, 군기 밑 먹 번짐) · 2 바람 자국 (군기에서 와키 쪽으로 흐르는 먹 바람 획, 같은 꺾쇠에 바람 꼬리).
@export var guide_style: int = 2  # 12-17 사용자 고름: 2 바람 자국 (스위치 없음)
## 1·2의 먹빛 (빨강·금·보라 아님) · 군기 밑 번짐 반지름(px).
@export var guide_ink: Color = Color(0.11, 0.1, 0.12, 0.62)
@export var guide_wind: Color = Color(0.3, 0.33, 0.4, 0.55)
@export var guide_wash: float = 70.0
## 필살 답 창 동안만 (12-18 메인·Codex '군기가 싸움에 묻힘'): 군기마다 숨쉬는 한지빛 붓 고리 + 화면 밖이면 굵은 한지빛 붓 화살촉.
## 구루시마 '칠 곳' 고리와 같은 말 (빨강 = 예고, 금 = 기꺾이 아님). 0 = 안 그림.
@export var answer_ring: float = 58.0
@export var answer_color: Color = Color(0.96, 0.92, 0.82, 0.95)
@export var answer_arrow: float = 110.0
## 영웅에게 가장 가까운 군기 (12-18 Codex v6 '어느 것을 먼저 꺾을지 약함'): 고리 배, 위에서 가리키는 붓 화살촉 크기·높이(px).
@export var answer_near_mult: float = 1.35
@export var answer_near_arrow: float = 84.0
@export var answer_near_lift: float = 120.0
## 답 창 동안 안내 층 z (맞음 섬광 20 위, Codex v8 '고리·화살이 보스 효과에 덮임'). 0 = 평소 층 그대로.
@export var answer_z: int = 22
## 군기 둘레 숨쉬는 붓 고리 반지름(px) (Codex 12-17 '줄 끝이 약함'). 0이면 끔.
@export var guide_ring: float = 62.0

@export_group("알림 (BossFlagPrompt)")
## 군기를 세우면 알림 글·소리 (12-14 스위치 접음).
@export var prompt_text: String = "깃발을 꺾어라"
## 이 우두머리가 군기를 세운 앞 이 번까지는 크게, 그 뒤로는 작고 짧게.
@export var prompt_full_times: int = 2
@export var prompt_px: int = 78
@export var prompt_time: float = 1.6
@export var prompt_short_px: int = 46
@export var prompt_short_time: float = 0.8
## 화면 높이 비율 (글 가운데 자리).
@export var prompt_y: float = 0.36
@export var prompt_color: Color = Color(0.95, 0.91, 0.82)
@export var prompt_sound: StringName = &"gugak_buk"
## 나타남·사라짐 (수명 비율): 앞 fade_in 동안 짙어지고, 끝 fade_out 동안 옅어진다.
@export var prompt_fade_in: float = 0.12
@export var prompt_fade_out: float = 0.3
## 처음 크게 튀는 몫 (글 크기 × (1 + pop)), pop_speed배 빠르게 가라앉는다.
@export var prompt_pop: float = 0.2
@export var prompt_pop_speed: float = 6.0
## 튄 크기: 이만큼(px)보다 덜 커졌으면 바탕 크기, 아니면 바탕 + big_step (글자 그림 캐시 — 크기 두 개만).
@export var prompt_pop_min_px: int = 4
@export var prompt_pop_step_px: int = 16
## 글 테두리 굵기 (큰 알림·작은 알림).
@export var prompt_outline: int = 10
@export var prompt_outline_short: int = 6

@export_group("막힘 먹 튐 (BossArmorFx)")
## 막는 상태에서 맞으면 '막힘' 글 옆에 회색·흰 먹 획 몇 개 (0이면 없음). 빨강(적 예고)·금빛(무력화 성공) 안 씀.
@export var block_strokes: int = 4
@export var block_stroke_px: float = 46.0
@export var block_stroke_width: float = 14.0
@export var block_stroke_life: float = 0.35
@export var block_color: Color = Color(0.7, 0.69, 0.66, 0.85)

@export_group("꺾기 (BossFlag.on_broken)")
## 영웅이 군기를 꺾으면 우두머리 무력화 게이지를 이 몫(게이지 크기 비율)만큼 깎는다 (체크·영웅 배율 없이 그대로).
@export var break_cut: float = 0.35
