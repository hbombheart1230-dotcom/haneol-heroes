class_name ParryFeelData
extends Resource
## 회피 성공(튕김)과 반격(한칼) 순간의 연출 수치. 모두 0이면 지금과 같다 (연출만 더하고 피해·체력은 안 건드림).
## 기준 (Ronin: The Last Samurai): 막는 순간 흰 불꽃 약 0.45초 · 한칼은 화면 반을 덮는 칼자국 약 0.5초.

const PATH := "res://data/feel/parry_feel.tres"

@export_group("회피 성공 (튕김)")
## 몸에서 튀는 흰 불꽃 줄 수 (0이면 없음), 길이(px), 사라지는 시간(초), 색.
@export var spark_count: int = 0
@export var spark_len: float = 120.0
@export var spark_width: float = 5.0
@export var spark_time: float = 0.45
@export var spark_color: Color = Color(1.0, 1.0, 1.0, 0.95)
## 튕김 소리 (SfxBank 이름, 비면 없음: 기존 evade 소리는 그대로) 와 높이.
@export var clang_sfx: StringName = &""
@export var clang_pitch: float = 1.0
## 튕기는 순간 멈춤 (실제 시간 초, 느려지는 배율). 0이면 없음.
@export var evade_stop_time: float = 0.0
@export var evade_stop_scale: float = 0.15
## 자세 무너짐: 회피 성공 때 둘레 이 반경(px) 안 적이 이만큼(초) 비틀거린다 (기절). 0이면 없음.
@export var stagger_radius: float = 0.0
@export var stagger_time: float = 0.0
## 같은 적은 이 초 안에 다시 휘청하지 않는다 (빠른 연속 회피로 잡몹을 묶어 두지 않게, 메인 결정 1.5초).
@export var stagger_cooldown: float = 0.0
## 화면 번쩍 (Ronin 막는 순간 ≈ 한 프레임에 밝아져 0.15초 머물고 0.3초에 걷힘): 한지색 전체 화면 (ImpactFx.flash_rect, 붉은색 아님).
## 진하기 0이면 없음. 머묾·걷힘은 실제 시간 (멈춤 중에도 흐른다).
@export var screen_flash_alpha: float = 0.0
@export var screen_flash_hold: float = 0.15
@export var screen_flash_fade: float = 0.3

@export_group("반격 (한칼)")
## 영웅에게서 막아 낸 적까지 긋는 칼자국: 가장 긴 길이(px), 굵기, 사라지는 시간(초), 색. 길이 0이면 없음.
## 반격 칼끝 띠가 있는 영웅(BladeTrailData parry_share)은 이 획 대신 띠가 칼자국이다: 광개토(parry_gold)는 이 색, 사임당은 제 먹색 (12-26).
@export var slash_len: float = 0.0
@export var slash_width: float = 26.0
@export var slash_time: float = 0.5
@export var slash_color: Color = Color(1.0, 1.0, 1.0, 0.95)
## 반격 순간 멈춤 (실제 시간 초, 배율). 0이면 없음.
@export var counter_stop_time: float = 0.0
@export var counter_stop_scale: float = 0.1


static func get_default() -> ParryFeelData:
	var d := load(PATH) as ParryFeelData
	return d if d else ParryFeelData.new()
