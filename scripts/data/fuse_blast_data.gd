class_name FuseBlastData
extends Resource
## 광폭 도화선 폭발 (12-21 사용자 '도화선' — 소다): 광폭이 켜지면 등 화약통에 불이 붙고, 도화선이 타들어 간다 (남은 길이 = 남은 시간).
## 다 타면 우두머리 둘레 큰 화약 폭발 (원, 마지막 tell초 붉은 바닥 예고), 맞으면 큰 수급 피해 + 날아감. 폭발 뒤 통을 다시 채우고
## (refill초, 불 없음) 다시 불 → burn초 → 폭발, 광폭 동안 되풀이. 그동안 우두머리는 평소 기술 그대로 쫓아온다.
## FuseBlast(판정·바닥 예고)가 읽고, FuseArt(도는 통·도화선 그림)가 그린다. BossFrameData.frenzy_fuse에 건다.

@export_group("박자")
## 첫 불 → 첫 폭발 (초, 광폭이 켜진 순간부터).
@export var first_burn: float = 6.0
## 폭발 뒤 통 다시 채우기 (초, 불 없음).
@export var refill: float = 1.5
## 다시 불 → 폭발 (초).
@export var burn: float = 5.5
## 마지막 이만큼(초) 붉은 바닥 예고.
@export var tell: float = 0.8
## 붉은 예고가 깔리는 순간 원이 그 자리에 선다 (우두머리가 계속 쫓아와도 원은 안 따라감 — 걸어서·내달아 빠질 수 있게, 12-21 시뮬).
@export var tell_fixed: bool = true
## 우두머리가 그로기(무력화)인 동안 도화선이 멈춘다 (빈틈을 폭발이 지우지 않게).
@export var pause_when_broken: bool = true

@export_group("폭발")
## 반지름 (px, 우두머리 자리 둘레). 거인 몸 + 여유.
@export var radius: float = 330.0
## 맞힘 (피해·날아감): 큰 수 피해 (BossFrame.hit_damage — 큰 수면 영웅 최대 체력 몫), hero_knock = 날아감.
@export var hit: EnemyAttackData
## 터짐 그림 (Codex image_gen 한 장, 소다 화약통 것) — 지름 = 반지름 × blast_scale.
@export var blast_art: Texture2D
@export var blast_scale: float = 2.3
@export var blast_time: float = 0.7
@export var blast_trauma: float = 0.6
## 머리 위 통이 터지는 작은 그림 (지름 = 반지름 × 이 몫, 초) — 큰 폭발은 판정 중심.
@export var keg_burst_scale: float = 1.0
@export var keg_burst_time: float = 0.45
## 통 터짐 그림(머리 위 통 자리)을 화면 가장자리에서 이만큼 안쪽으로 당긴다 (px, 가까이선 머리 위가 화면 밖).
@export var blast_view_margin: float = 110.0

@export_group("봇")
## 봇(시뮬)이 남은 시간 이만큼(초)부터 원 밖으로 걷는다 (사람은 도화선을 보고 미리 뜬다). 0 = 끔.
@export var bot_lead: float = 1.6
## 그림만 (소다 12-23 사용자 "통은 도는 건데"): 터지지 않고 광폭 동안 몸 둘레를 돌기만 한다 — 판정·바닥 예고·봇 피하기 없음, 시뮬에는 없다.
## 필살 답의 불이 닿으면 (PilsalFireRun → set_off) 사라졌다가 refill초 뒤 (기꺾 동안은 멈춤) 돌아온다. 도는 빠르기는 orbit_w0 = orbit_w1로 고르게.
@export var picture_only: bool = false


## 순수 로직: 광폭이 켜진 뒤 t초 (멈춘 시간 뺌) — {cycle: 몇 번째 주기 (0부터), lit: 불 붙었나, left: 폭발까지 남은 초 (불 없을 땐 -1),
## frac: 남은 도화선 몫 (1 → 0, 불 없을 땐 1)}.
func state_at(t: float) -> Dictionary:
	if t < first_burn:
		return {"cycle": 0, "lit": true, "left": first_burn - t, "frac": (first_burn - t) / maxf(first_burn, 0.01)}
	var period := maxf(refill + burn, 0.01)
	var u := t - first_burn
	var n := int(floor(u / period))
	var r := u - n * period
	if r < refill:
		return {"cycle": n + 1, "lit": false, "left": -1.0, "frac": 1.0}
	var left := burn - (r - refill)
	return {"cycle": n + 1, "lit": true, "left": left, "frac": left / maxf(burn, 0.01)}


## 순수 로직: t0 → t1 사이에 터진 횟수 (폭발 시각 = first_burn + k × (refill + burn)).
func blasts_between(t0: float, t1: float) -> int:
	return _count_to(t1) - _count_to(t0)


func _count_to(t: float) -> int:
	if t < first_burn:
		return 0
	return 1 + int(floor((t - first_burn) / maxf(refill + burn, 0.01)))


@export_group("그림 (FuseArt)")
## 광폭 전엔 3D 모델 등 뼈에 붙은 판 (Live3DHeroData.attachments, 같은 그림 — 12-22 '둥둥 떠다녀'). 광폭이 켜지면 그 판은 숨고
## 통이 어깨 높이로 몸 둘레를 돈다 (12-22 '나', KegOrbit): 도화선이 탈수록 빨라지고 마지막 tell초 머리 위로 솟아 거기서 터짐 그림.
@export var keg_art: Texture2D
## 도화선 길·불티 크기를 잡은 통 크기 (3D 화면 px) — 도는 통 크기(orbit_keg_px)에 맞춰 늘고 준다.
@export var keg_px: float = 180.0

@export_group("돌기 (FuseArt, KegOrbit)")
## 돌기 중심 (가슴 높이) = 이 뼈들의 가운데 (3D 화면 px) + orbit_lift. 솟는 자리 = top_bone + (0, -rise_px).
@export var orbit_bones: PackedStringArray = PackedStringArray(["LeftShoulder", "RightShoulder"])
@export var orbit_lift: Vector2 = Vector2(0, 45)  # 가슴 높이 (12-22: 가까이서도 화면 안)
@export var top_bone: String = "Head"
@export var rise_px: float = 90.0
## 화면 타원 반지름 (3D 화면 px): 가로 rx, 세로 ry (내려다보는 각도만큼 납작).
@export var orbit_rx: float = 150.0
@export var orbit_ry: float = 50.0
## 빠르기 (바퀴/초): 불 붙을 때 → 터질 때. 처음 자리 (바퀴 몫, 0.75 = 몸 뒤 한가운데 — 등에서 떠오름).
@export var orbit_w0: float = 0.5
@export var orbit_w1: float = 2.0
@export var orbit_phase: float = 0.75
## 도는 통 크기 (3D 화면 px), 앞뒤 원근 (몸 앞에서 이 몫만큼 크고 뒤에서 작음), 솟을 때 커지는 몫.
@export var orbit_keg_px: float = 120.0
@export var depth_k: float = 0.12
@export var rise_grow: float = 0.25
## 몸 앞을 지날 때 밝게. 뒤 반 바퀴는 몸에 가려진다 (12-22 '뒤로 갈 땐 안 보이는 게 좋을 듯' — 실루엣·잉걸 테 없음).
@export var front_tint: Color = Color(1.25, 1.12, 0.98, 1)
## 통 뒤 먹 꼬리 (붓 잔상): 몇 마디, 마디 사이 시간 (초 — 빨라질수록 꼬리가 길어진다), 굵기 (통 크기 몫).
@export var tail_n: int = 10
@export var tail_dt: float = 0.035
@export var tail_w: float = 0.6
@export var tail_color: Color = Color(0.07, 0.05, 0.05, 0.55)
## 다시 불 붙을 때 통이 나타나는 시간 (초).
@export var appear_time: float = 0.25
## 통 그림 안 심지 끄트머리 자리 (통 한 변 몫, 가운데 기준) — 도화선이 여기서 이어진다.
@export var fuse_base: Vector2 = Vector2(0.06, -0.4)
## 도화선 길 (구멍 기준 3D 화면 px, 처음 → 끝). 타면 끝에서부터 줄어든다.
@export var fuse_path: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(10, -38), Vector2(40, -68), Vector2(82, -80), Vector2(115, -65), Vector2(130, -32)])
@export var rope_width: float = 10.0
@export var rope_color: Color = Color(0.62, 0.48, 0.32, 1)
@export var ink_color: Color = Color(0.08, 0.06, 0.05, 0.95)
## 불티 (3D 화면 px): 빛 번짐 반지름, 심 크기, 튀는 불똥 길이.
@export var glow_px: float = 28.0
@export var core_px: float = 30.0
@export var spark_px: float = 26.0
@export var glow_color: Color = Color(0.95, 0.5, 0.12, 0.5)
@export var core_color: Color = Color(1.0, 0.88, 0.55, 1)
@export var smoke_color: Color = Color(0.12, 0.1, 0.09, 0.45)
## 불 붙는 순간 번쩍 (초)과 크기 배.
@export var flare_time: float = 0.35
@export var flare_k: float = 3.2
## 지지직 (12-21 Codex 검토 '마지막 1초 변화 크게'): 터지기 crackle_time초 전부터 떨림이 flick_hz → flick_hz_end로 빨라지고,
## 불티가 tell_grow배까지 커지고, 불똥이 spark_n → spark_n_end개로 늘며 조금 길게, 불티 자리가 jitter_px만큼 튄다.
@export var crackle_time: float = 1.0
@export var tell_grow: float = 1.9
@export var flick_hz: float = 11.0
@export var flick_hz_end: float = 42.0
@export var spark_n: int = 4
@export var spark_n_end: int = 9
@export var jitter_px: float = 10.0
## 흰 심 색, 먹 테 크기 (심 대비 배).
@export var hot_color: Color = Color(1.0, 0.98, 0.9, 1)
@export var rim_k: float = 1.45
