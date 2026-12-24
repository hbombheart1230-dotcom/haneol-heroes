class_name DeathBeatData
extends Resource
## 맞음·죽음 연결 (시험판 16.1 사용자 "맞은지도 모르겠는데 그냥 죽어, 죽는 게 너무 연결이 안 돼", 안 '다' 확정 2026-12-05).
## 가. 불길·독 늪 같은 바닥 지속 피해도 '가벼운 맞음' 알림 (PlayerHurt.light) — 무적·밀쳐내기는 여전히 없음.
## 나. 체력 낮을 때 심장 소리 (LowHpVignette, 가장자리 색은 HeroHpViewData·HitReactionData).
## 다. 쓰러지는 순간 느린 시간·살짝 확대·마지막 한 방 자리 번쩍 뒤 결과창 (DeathBeat), 결과창 '마지막 한 방' 줄 (DefeatHint).
## 붉은색은 적 예고 전용이라 쓰지 않는다 (한지빛·금빛). 모두 붓 그림.

const PATH := "res://data/feel/death_beat.tres"
static var _cached: DeathBeatData

@export_group("가벼운 맞음")
## 영웅 몸 번쩍(초)과 색, 화면 가장자리 진하기 배율 (보통 맞음 vignette_alpha × 이 값).
@export var light_flash_time: float = 0.08
@export var light_flash_color: Color = Color(1.35, 1.25, 1.1)
@export var light_vignette_mult: float = 0.45
## 소리 (SoundBank 종류)·최소 간격·높이, 진동(ms·세기).
@export var light_sfx: StringName = &"mat_fire"
@export var light_sfx_gap: float = 0.25
@export var light_sfx_pitch: float = 1.15
@export var light_haptic_ms: int = 12
@export var light_haptic_amp: float = 0.35

@export_group("심장 소리")
## 체력 비율이 이 값 아래면 숨쉬기 한 번(HeroHpViewData.breath_period)마다 한 번 울린다. 0이면 끔.
@export_range(0.0, 1.0, 0.01) var heartbeat_below: float = 0.3
@export var heartbeat_sfx: StringName = &"gugak_buk"
@export var heartbeat_pitch: float = 0.55
## 심장 소리에 더할 dB (소리 점검 12-24: 음악보다 작고, 낮은 북은 폰 스피커에서 14dB쯤 더 잃는다).
## 정예·대장 예고나 큰 순간의 소리와 겹치면 심장은 이만큼(초)까지 기다렸다 뛴다 (예고를 덮지 않게).
@export var heartbeat_yield: float = 0.35
@export var heartbeat_wait_max: float = 0.7
@export var heartbeat_db: float = 9.0

@export_group("가장자리 두 겹")
## 맞음·낮은 체력 가장자리를 두 겹으로: 바깥 먹빛 띠(밝은 바닥에서 보임) + 안쪽 금빛 띠(어두운 바닥에서 보임).
## 한 색만 쓰면 만주 모래땅(금빛)이나 밤 들판(먹빛) 한쪽에서 사라졌다 (16.1 촬영 확인).
@export var edge_dark: Color = Color(0.04, 0.035, 0.05)
## 먹빛 띠 진하기 배율 (금빛 띠 진하기 × 이 값).
@export var edge_dark_mult: float = 0.85
## 맞음 가장자리 깊이 (화면 짧은 쪽 비율): 먹빛·금빛.
@export var hurt_dark_depth: float = 0.28
@export var hurt_gold_depth: float = 0.16
## 낮은 체력 금빛 띠가 가장 짙은 깊이 (화면 짧은 쪽 비율, 가장자리 깊이 edge_depth 안). 곧은 경계 없이 양쪽으로 옅어진다.
@export var low_gold_inset: float = 0.1

@export_group("쓰러지는 순간")
## 느린 시간 길이(실제 초)와 배율. 0이면 예전처럼 바로 결과창.
@export var slow_time: float = 0.7
@export var slow_scale: float = 0.2
## 영웅 쓰러지는 동작 빠르기 (실제 시간 기준 배율 — 느린 시간이어도 이 빠르기로 쓰러져 한 박자 안에 다 보인다).
@export var fall_speed: float = 1.2
## 카메라 확대 배율과 들어가는 시간(실제 초).
@export var zoom: float = 1.12
@export var zoom_in: float = 0.18
## 마지막 한 방 자리 번쩍: 붓 고리 색·처음/끝 반지름(px)·짙기.
@export var mark_color: Color = Color(0.96, 0.84, 0.55)
@export var mark_radius: Vector2 = Vector2(40.0, 120.0)
@export var mark_alpha: float = 0.85
## 화면 한지빛 번짐 (ImpactFx.flash) 진하기·빠지는 시간. 0이면 없음.
@export var flash_alpha: float = 0.22
@export var flash_fade: float = 0.5
## 화면 가장자리 먹 번짐 진하기 (맞음 가장자리 × 이 값, 쓰러지는 동안 차올라 머묾). 0이면 없음.
@export var edge_ink: float = 1.2


static func get_default() -> DeathBeatData:
	if _cached == null:
		_cached = (load(PATH) as DeathBeatData) if ResourceLoader.exists(PATH) else DeathBeatData.new()
	return _cached
