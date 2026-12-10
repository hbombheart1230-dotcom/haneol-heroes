class_name HeroKnockData
extends Resource
## 우두머리 강타에 영웅이 날아가거나 뜬다 (메인 12-08 사용자 승인, 날아감·뜸).
## 날아감(FLY): 맞고 stop초 멈춘 뒤 fly_px를 날아가며 먹 자취, 전장 끝에 닿으면 벽에 박혀 먹이 튀고 살짝 튕겨 나온다.
## 뜸(LAUNCH): 하늘로 떴다가 그림자 위로 떨어지며 먹 먼지. 둘 다 떨어지면 down_time초 쓰러져 있다.
## 날아가는 동안·쓰러진 동안은 무적, 착지 순간(tech_window) 내닫기를 누르면 낙법으로 바로 일어난다. 피해는 그대로.
## 날아가는 길의 적은 다 맞는다 (영웅 공격으로 침, path_*). 어떤 공격이 무엇인지: 공격 칸 EnemyAttackData.hero_knock
## (AUTO = 아래 규칙: 우두머리의 큰 한 방만, 종류별).

const PATH := "res://data/feel/hero_knock.tres"

enum Knock { AUTO, NONE, FLY, LAUNCH }

@export_group("어떤 공격이")
## 규칙: 이 종류(EnemyAttackData.Kind 번호)의 우두머리 큰 한 방은 날아감 / 뜸. 둘 다 아니면 없음 (큰 한 방 밀림 그대로).
@export var fly_kinds: PackedInt32Array = PackedInt32Array([3, 4, 6])
@export var launch_kinds: PackedInt32Array = PackedInt32Array([0, 2])
## 규칙은 우두머리(EnemyData.is_boss)에만. 공격 칸에서 FLY·LAUNCH로 정하면 누구든.
@export var bosses_only: bool = true

@export_group("공통")
## 맞는 순간 멈춤 (실제 시간 초). 멈춤 끈 쪽(시뮬·도우미)은 안 멈춤.
@export var stop: float = 0.1
@export var stop_scale: float = 0.05
## 쓰러져 있는 시간(초)과 일어난 뒤 무적(초).
@export var down_time: float = 0.75
@export var rise_invuln: float = 0.3
## 낙법: 착지 뒤 이만큼(초) 안에 내닫기를 누르면 바로 일어나 그 내닫기를 한다. 착지 전 tech_early초 안에 누른 것도 받아 둔다.
@export var tech_window: float = 0.22
@export var tech_early: float = 0.12

@export_group("날아감")
@export var fly_px: float = 250.0
@export var fly_time: float = 0.36
## 날아가며 살짝 뜨는 높이(px, 그림만).
@export var fly_lift: float = 22.0
## 벽: 날아가다 막히면 (원래 갈 거리의 wall_block 비율 미만으로 갔으면) 박힘 멈춤 → 반대로 bounce_px를 bounce_time초에.
@export var wall_block: float = 0.4
@export var wall_stop: float = 0.06
@export var bounce_px: float = 34.0
@export var bounce_time: float = 0.16
@export var wall_shake: float = 0.45

@export_group("뜸")
@export var launch_px: float = 50.0
@export var launch_time: float = 0.6
@export var launch_height: float = 120.0
@export var land_shake: float = 0.35

@export_group("날아가는 길의 적")
## 영웅 몸 둘레 이 거리(px) 안(적 몸 크기 더함)에 닿은 적을 한 번씩 친다: 영웅 평타 피해 × path_damage_mult, 옆으로 path_knock 밀침.
@export var path_pad: float = 14.0
@export var path_damage_mult: float = 1.0
@export var path_knock: float = 180.0

@export_group("그림 (붓 그림만, 빨강 없음)")
## 쓰러진 자세: 날아간 쪽으로 몸이 down_deg도 눕는다 (일어날 때 rise_time초에 돌아옴).
@export var down_deg: float = 78.0
@export var rise_time: float = 0.14
## 먹 자취: 붓 획 그림, 간격(px), 굵기(px), 남는 시간(초), 색.
@export var trail_tex: Texture2D
@export var trail_gap: float = 26.0
@export var trail_width: float = 30.0
@export var trail_life: float = 0.45
@export var ink: Color = Color(0.07, 0.06, 0.06, 0.8)
## 벽 박힘 먹 튐·착지 먹 먼지: 붓 그림, 크기(px), 남는 시간(초).
@export var splat_tex: Texture2D
@export var splat_size: float = 120.0
@export var dust_tex: Texture2D
@export var dust_size: float = 110.0
@export var mark_life: float = 0.6

static var _cached: HeroKnockData


static func get_default() -> HeroKnockData:
	if _cached == null:
		_cached = load(PATH) as HeroKnockData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = HeroKnockData.new()
	return _cached


## 이 공격(d, 친 적이 우두머리인지 boss, 큰 한 방인지 big)이 영웅을 어떻게 하나: NONE / FLY / LAUNCH.
func knock_for(d: EnemyAttackData, boss: bool, big: bool) -> int:
	if d == null:
		return Knock.NONE
	if d.hero_knock != Knock.AUTO:
		return d.hero_knock
	if not big or (bosses_only and not boss):
		return Knock.NONE
	if d.pull_distance > 0.0 or d.push_distance > 0.0 or d.root_time > 0.0:
		return Knock.NONE  # 제 끌기·밀치기·묶기가 있는 공격은 그것만
	if fly_kinds.has(int(d.kind)):
		return Knock.FLY
	if launch_kinds.has(int(d.kind)):
		return Knock.LAUNCH
	return Knock.NONE
