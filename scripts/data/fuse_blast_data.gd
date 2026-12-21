class_name FuseBlastData
extends Resource
## 광폭 도화선 폭발 (12-21 사용자 '도화선' — 소다): 광폭이 켜지면 등 화약통에 불이 붙고, 도화선이 타들어 간다 (남은 길이 = 남은 시간).
## 다 타면 우두머리 둘레 큰 화약 폭발 (원, 마지막 tell초 붉은 바닥 예고), 맞으면 큰 수급 피해 + 날아감. 폭발 뒤 통을 다시 채우고
## (refill초, 불 없음) 다시 불 → burn초 → 폭발, 광폭 동안 되풀이. 그동안 우두머리는 평소 기술 그대로 쫓아온다.
## FuseBlast(판정·바닥 예고)가 읽고, FuseArt(등 도화선 그림)가 그린다. BossFrameData.frenzy_fuse에 건다.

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

@export_group("봇")
## 봇(시뮬)이 남은 시간 이만큼(초)부터 원 밖으로 걷는다 (사람은 도화선을 보고 미리 뜬다). 0 = 끔.
@export var bot_lead: float = 1.6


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
## 허리에 찬 화약통 (12-21: 등은 영웅 쪽을 보면 몸에 가리고 거인 윗몸은 화면 위로 나가 — 엉덩이 뼈 옆, 몸 위에 2D로).
## 뼈 화면 자리에서 통 가운데까지 (3D 화면 px, 몸이 왼쪽을 보면 x가 뒤집힌다)와 통 한 변 (3D 화면 px).
@export var art_bone: String = "Hips"
@export var keg_art: Texture2D
@export var keg_offset: Vector2 = Vector2(120, 10)
@export var keg_px: float = 180.0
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
@export var spark_px: float = 34.0
@export var glow_color: Color = Color(0.95, 0.5, 0.12, 0.5)
@export var core_color: Color = Color(1.0, 0.88, 0.55, 1)
@export var smoke_color: Color = Color(0.12, 0.1, 0.09, 0.45)
## 불 붙는 순간 번쩍 (초)과 크기 배.
@export var flare_time: float = 0.35
@export var flare_k: float = 3.2
## 지지직 (12-21 Codex 검토 '마지막 1초 변화 크게'): 터지기 crackle_time초 전부터 떨림이 flick_hz → flick_hz_end로 빨라지고,
## 불티가 tell_grow배까지 커지고, 불똥이 spark_n → spark_n_end개로 늘며 두 배 길게, 불티 자리가 jitter_px만큼 튄다.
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
