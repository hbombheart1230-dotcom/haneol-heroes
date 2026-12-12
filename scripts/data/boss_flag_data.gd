class_name BossFlagData
extends Resource
## 깃발 A (메인 12-13, BossFrameData.flag — 와키자카 군기): 군기가 서면 '깃발을 꺾어라' 큰 붓글씨 + 소리 (판마다 앞 몇 번만 크게),
## 서 있는 동안 우두머리를 치면 회색·흰 먹 튐 '막힘', 군기를 꺾으면 우두머리 무력화 게이지를 크게 깎는다. 비면 끔.

@export_group("알림 (BossFlagPrompt)")
## 끄면 알림 글·소리 없음 (시험 스위치 '깃발 알림', 디버그 빌드만). 막힘·꺾기 몫은 그대로.
@export var prompt: bool = true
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
