class_name ChargeScaling
extends Resource
## 충전 기술 공통 (순수 데이터 + 계산): 모은 시간 c(0~1)에 따라 피해·크기·사거리·넉백·연출이 커진다.
## 기술 자신의 최소·최대 값(피해·크기, 강화가 바꾸는 값)은 기술에 두고 이 곡선으로 잇는다 (between).
## 여기 있는 값은 Vector2(바로 놓음, 다 모음). 곡선은 curve(있으면) 또는 c^exponent.
## 단계(stages): 모으는 동안 눈에 보이고 소리 나는 마디 (위력은 이어서 커진다). 다 모으면 full_bonus를 더 곱한다.
## 기술마다 SkillDef에 붙여 쓴다 (순신 해일검기, 광개토 낙뢰, 세종 성좌진, 사임당 화폭 펼치기).
## stepped면 위력이 마디마다 계단으로 오른다 (마디 사이는 그대로, 다 모은 순간 최대로 뛴다: 다 모은 세기는 직선과 같다).

## 모은 비율 → 위력 비율 곡선 (0~1 → 0~1). 비면 c^exponent.
@export var curve: Curve
## 1보다 크면 끝으로 갈수록 가파르다 (덜 모은 것은 약하고, 다 모아야 세다).
@export var exponent: float = 1.5
## 눈에 보이는 마디 수 (표시 눈금·마디 소리). 1이면 다 모았을 때만.
@export var stages: int = 3
## 첫 마디가 차는 때 (모으기 시작 뒤 초, 사용자 12-25 '시작하자마자 놔도 나가게'). 그때 모은 비율이 1/stages로 뛰어 첫 마디 세기로 나간다.
## 둘째 마디·다 모으는 때와 세기는 그대로. 0이면 예전 (full_charge_time / stages). SkillInput이 읽는다.
@export var first_stage_time: float = 0.08
## 사거리 배율 (수명 × 이 값).
@export var reach: Vector2 = Vector2(0.75, 1.15)
## 넉백 (px/s, 0이면 없음).
@export var knockback: Vector2 = Vector2(60, 280)
## 연출 배율 (맞은 자리 이펙트·화면 흔들림).
@export var fx: Vector2 = Vector2(0.8, 1.5)
## 다 모았을 때 피해에 더 곱하는 값 (다 모은 보상).
@export var full_bonus: float = 1.0
## true면 위력 비율이 마디(stage_of / stages)에서만 오른다 (계단). false면 이어서 (해일검기).
@export var stepped: bool = false
@export_group("놓는 순간 (ChargeRelease)")
## 놓는 순간 화면 흔들림 (× fx 배율). 0이면 없음.
@export var release_shake: float = 0.12
## 다 모았으면 시전 이펙트(vfx_cast)를 이만큼 높은 단계로 한 번 더 (번쩍임). 0이면 없음.
@export var full_vfx_gain: int = 2
## 다 모았으면 이 반경(px, 0이면 없음)의 흰 고리가 한 번 번쩍인다 (범위가 뛰었다는 표시).
@export var full_ring: float = 0.0
@export_group("다 모아 놓는 순간 (짧게와 갈리게, 0.4.5 C2)")
## 다 모아 놓으면 판 시각 멈춤(초)·화면을 겨눈 쪽으로 미는 거리(px)·저음 (SoundBank 종류)·진동 (HapticBook charge_release_full,
## 무늬 '지금'일 때 한 번짜리 ms·세기). 짧게 놓을 때는 아무것도 더하지 않는다 (가벼운 휙 그대로). 모두 0·빈 값이면 예전 그대로.
@export var full_release_stop: float = 0.0
## 놓은 뒤 발이 박히는 시간(초, ChargePlant): 스틱을 쥐고 있어도 이만큼 걷지 않는다 + 먹 먼지. 0 = 예전 (바로 걸음).
@export var release_plant: float = 0.22
## 단추를 누른 첫 순간(모으기로 넘어가기 전, hold_threshold 0.2초) 걷기 배율 (사용자 12-10 C안: 반 걸음 → 모으기가 되면 딱 멈춤). 1 = 예전.
@export var press_walk: float = 0.5
@export var full_release_kick: float = 0.0
@export var full_release_sfx: StringName = &""
@export var full_release_haptic_ms: int = 0
@export var full_release_haptic_amp: float = 0.0
## 다 모았을 때만 더하는 개수 (광개토 벼락 등, 기술이 읽는다). 마디 계단(between)은 그대로라 짧게·중간 마디 값은 안 바뀐다.
@export var full_count_bonus: int = 0
@export_group("칸·단계 피해 배율 (메인 12-08 '칸이 찰 때마다 한 대가 커지고, 강화 단계가 오르면 피해도')")
## 칸(stage_of: 0 = 1칸 전, 1·2칸, stages = 가득)마다 피해 배율. 비면 1. SkillFlow가 기술의 피해 속성(TapCombo.scaled_def)에 곱한다.
@export var fill_damage: PackedFloat32Array = PackedFloat32Array()
## 기술 강화 단계(SkillGrowthData.stage_of(vfx_level), 0~4)마다 피해 배율. 비면 1 (지금은 단계가 범위·개수만 키운다).
@export var growth_damage: PackedFloat32Array = PackedFloat32Array()


## 위력 비율 0~1.
func k(c: float) -> float:
	c = clampf(c, 0.0, 1.0)
	if stepped:
		c = float(stage_of(c)) / float(maxi(stages, 1))
	if curve:
		return clampf(curve.sample_baked(c), 0.0, 1.0)
	return pow(c, maxf(exponent, 0.01))


func at(range_v: Vector2, c: float) -> float:
	return lerpf(range_v.x, range_v.y, k(c))


## 기술의 최소·최대 값을 곡선으로 잇는다.
func between(lo: float, hi: float, c: float) -> float:
	return lerpf(lo, hi, k(c))


## 모으기 칸(0 = 1칸 전 ~ stages = 다 모음)마다의 값: 표가 비거나 칸 정보가 없으면 dflt.
static func pick(table: PackedFloat32Array, sc: ChargeScaling, c: float, dflt: float) -> float:
	if table.is_empty() or c < 0.0 or sc == null:
		return dflt
	return table[clampi(sc.stage_of(c), 0, table.size() - 1)]


## 피해: 기술의 최소·최대 피해를 곡선으로, 다 모았으면 full_bonus배.
func damage_at(lo: int, hi: int, c: float) -> int:
	return maxi(roundi(between(lo, hi, c) * (full_bonus if is_full(c) else 1.0)), 1)


func is_full(c: float) -> bool:
	return c >= 0.999


## 지금 넘어선 마디 수 (0 ~ stages). 마지막 마디 = 다 모음.
func stage_of(c: float) -> int:
	var n := maxi(stages, 1)
	if is_full(c):
		return n
	return clampi(floori(clampf(c, 0.0, 1.0) * n), 0, n - 1)


## 칸·단계 피해 배율 (fill_damage × growth_damage, 둘 다 비면 1).
func damage_mult(c: float, vfx_level: int) -> float:
	var m := 1.0
	if not fill_damage.is_empty():
		m *= fill_damage[clampi(stage_of(c), 0, fill_damage.size() - 1)]
	if not growth_damage.is_empty():
		m *= growth_damage[clampi(SkillGrowthData.get_default().stage_of(vfx_level), 0, growth_damage.size() - 1)]
	return m
