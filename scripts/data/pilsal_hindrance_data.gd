class_name PilsalHindranceData
extends Resource
## 대장 필살 원소 길막기 (docs/design/boss_pilsal_hindrance.md, 12-22 사용자 승인): 큰 필살 답 창 동안만 대장 원소가 답 가는 길을 늦춘다.
## PilsalAnswerData.hindrance에 건다 (비우면 지금 그대로). 시각은 모두 답 창 열림 기준(초). 첫 사용 = 구루시마 태풍.
## 늘 거는 영웅 제한이 아니다: 공격·기술·공격력은 그대로, 내닫기는 짧게만 (없애지 않음), 맥 사이 틈이 있고 마지막 칼 예고 전에 걷힌다.

## 예고 시작 (원소 그림이 먼저 감김, 소리 하나).
@export var tell_at: float = 1.0
## 돌풍(막는 맥) 시작 시각과 길이 (같은 수). 맥 ≤ 0.9초, 사이 틈 ≥ 0.5초, 마지막 틈 ≥ 1.0초 (설계 공통 규칙, 시험).
@export var gust_at: PackedFloat32Array = PackedFloat32Array([1.55, 2.85])
@export var gust_len: PackedFloat32Array = PackedFloat32Array([0.8, 0.8])
## 둘째 맥부터 이만큼 앞서 그림이 다시 감김 (예고).
@export var re_tell: float = 0.3
## 돌풍 동안 바람 쪽으로 밀림 (px/s). 12-22 반응 0.35초 넣어 4 영웅 도달 계산 → 160 (광개토 여유 +126px, 내닫기 0번).
@export var push_px: float = 160.0
## 돌풍 동안 걷기 0 (12-22 사용자 '전부 0').
@export var block_walk: bool = true
## 돌풍 동안 시작한 내닫기 거리 배.
@export var dash_k: float = 0.5
## 고른 난이도(Enemy.difficulty_mode: 0 보통·1 어려움·2 지옥)가 이 이상이면 바람이 영웅이 내닫는 쪽을 따라 돈다 (내닫는 쪽을 거슬러 불게, 최대 follow_deg).
@export var follow_level: int = 1
@export var follow_deg: float = 35.0
## 영웅 쪽 값이 다시 걸리지 않으면 이 초 뒤 저절로 풀림 (HeroHinder).
@export var hold: float = 0.12
## 돌풍마다 소리 (비우면 없음).
@export var gust_sfx: StringName = &"mat_water"
@export_group("큰 밀기")
## 갈고리가 박히는 순간 영웅을 사슬 반대쪽으로 한 번 크게 민다 (12-22 사용자, HeroBlast): 거리(px)를 blast_time초에, 뒤에 slide만큼 미끄러짐.
## 0 = 없음. 피해·기절·벽 튕김 없음. 자리는 PilsalPushPlan이 이 거리를 온전히 밀 수 있는 쪽으로 고른다.
@export var blast_px: float = 0.0
## 조작을 뺏는 시간 (0.35초 이하, 시험).
@export var blast_time: float = 0.3
@export var blast_slide_px: float = 40.0
@export var blast_slide_time: float = 0.12
## 답 창 열림에서 밀기까지 (= PilsalAnswerData.hook_at + hook_flight, 시험). 그림 박자용 — 실제 밀기는 박히는 틱에.
@export var blast_at: float = 1.55
@export var blast_lean_deg: float = 18.0
@export var blast_lift: float = 30.0
@export var blast_shake: float = 0.45
@export var blast_kick_px: float = 16.0
@export var blast_sfx: Array[StringName] = [&"e_heavy", &"mat_water"]
@export_group("그림")
## 바람 줄 그림 (붓 그림, 원소 본 재사용).
@export var streak: Texture2D
## 바람 줄 수 · 한 줄 크기(px) · 진하기 · 흐름 빠르기(px/s).
@export var streaks: int = 6
@export var streak_size: Vector2 = Vector2(260, 84)
@export var streak_alpha: float = 0.42
@export var flow_px: float = 520.0
## 영웅·사슬 줄에서 옆으로 비켜 놓는 거리 (가리지 않게): 줄마다 lane_min~lane_max 사이 엇갈림.
@export var lane_min: float = 70.0
@export var lane_max: float = 190.0
@export var tint: Color = Color(0.72, 0.77, 0.7, 1.0)
## 돌풍 때만: 굵은 빗줄기 (12-22 메인: 녹갈색 가닥은 해초로 읽힘 → 돌풍엔 비·물보라가 확 몰아치고 틈엔 거의 빔).
@export var rain: Texture2D
@export var rains: int = 16
@export var rain_size: Vector2 = Vector2(240, 14)
@export var rain_alpha: float = 0.6
@export var rain_flow: float = 1100.0
@export var rain_tint: Color = Color(0.8, 0.88, 0.96, 1.0)
@export var rain_lane_max: float = 195.0
## 돌풍 때만: 흰 물보라 붓 획.
@export var spray: Texture2D
@export var sprays: int = 4
@export var spray_size: Vector2 = Vector2(200, 66)
@export var spray_alpha: float = 0.9
@export var spray_flow: float = 760.0
## 박자별 진하기 (예고 · 틈). 돌풍 = 1.
@export var tell_alpha: float = 0.3
@export var lull_alpha: float = 0.04
## 큰 밀기 전 던지는 동안: 바람이 사슬 쪽으로 빨려 모임 (끝 진하기).
@export var gather_alpha: float = 0.8
## 돌풍이 시작될 때 영웅 몸이 바람 쪽으로 기울었다 돌아옴 (HeroCcReact 기울기 재사용, 그림만). 0 = 끔.
@export var lean_deg: float = 9.0
@export var lean_time: float = 0.8


func gust_count() -> int:
	return mini(gust_at.size(), gust_len.size())


func blast_total() -> float:
	return blast_px + blast_slide_px if blast_px > 0.0 else 0.0


## 마지막 돌풍이 끝나는 시각.
func last_end() -> float:
	var t := 0.0
	for i in gust_count():
		t = maxf(t, gust_at[i] + gust_len[i])
	return t
