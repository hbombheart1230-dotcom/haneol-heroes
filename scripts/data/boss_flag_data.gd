class_name BossFlagData
extends Resource
## 깃발 A (메인 12-13, BossFrameData.flag — 와키자카 군기): 군기가 서면 '깃발을 꺾어라' 큰 붓글씨 + 소리 (판마다 앞 몇 번만 크게),
## 서 있는 동안 우두머리를 치면 회색·흰 먹 튐 '막힘', 군기를 꺾으면 우두머리 무력화 게이지를 크게 깎는다. 비면 끔.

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

@export_group("막힘 읽기 (12-16 '회색 X', 시험 스위치 '막힘 표시')")
## 켜면: 몸 위 불똥·회색 획 대신 — 몸 옆에 '막힘' 붓 글자, 우두머리 가슴에서 살아 있는 깃발까지 한지빛 먹 줄,
## 깃발이 한 번 번쩍 (깃발이 서 있어서 막힌다). 몸은 덮지 않는다. 끄면 예전 (불똥 + 회색 획).
@export var block_read: bool = false
## '막힘' 글자를 몸 가장자리에서 옆으로 더 띄우는 거리 (px).
@export var block_side_px: float = 26.0
## 글자 옆 거리: 몸 반지름 × 이 배수 (그림이 반지름보다 넓어 1.0이면 몸에 걸림, 12-17 Codex)
@export var block_side_k: float = 1.7
@export var tether_width: float = 16.0
@export var tether_life: float = 0.6
@export var tether_color: Color = Color(1.0, 0.96, 0.86, 1.0)
## 막힐 때 깃발 번쩍 (초, 0이면 없음).
@export var flag_pulse: float = 0.08

@export_group("꺾기 (BossFlag.on_broken)")
## 영웅이 군기를 꺾으면 우두머리 무력화 게이지를 이 몫(게이지 크기 비율)만큼 깎는다 (체크·영웅 배율 없이 그대로).
@export var break_cut: float = 0.35
