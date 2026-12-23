class_name HeroKnockData
extends Resource
## 우두머리 강타에 영웅이 날아가거나 뜬다 (메인 12-08 사용자 승인, 날아감·뜸).
## 날아감(FLY): 맞고 stop초 멈춘 뒤 fly_px를 날아가며 먹 자취, 전장 끝에 닿으면 벽에 박혀 먹이 튀고 살짝 튕겨 나온다.
## 뜸(LAUNCH): 하늘로 떴다가 그림자 위로 떨어지며 먹 먼지. 둘 다 떨어지면 down_time초 쓰러져 있다.
## 날아가는 동안·쓰러진 동안은 무적, 착지 순간(tech_window) 내닫기를 누르면 낙법으로 바로 일어난다. 피해는 그대로.
## 날아가는 길의 적은 다 맞는다 (영웅 공격으로 침, path_*). 어떤 공격이 무엇인지: 공격 칸 EnemyAttackData.hero_knock
## (AUTO = 아래 규칙: 우두머리의 큰 한 방만, 종류별).

const PATH := "res://data/feel/hero_knock.tres"

## EDGE: 화면 끝까지 밀침 (대장 그로기 끝 기 터뜨림, BossGroggyBurst) — 거리는 지금 카메라 화면 가장자리까지, 끝에서 벽 튕김.
## SLAM: 위에서 내려찍힘 — 납작하게 눌렸다가 그 자리에 눕는다 (안 뜸). PUSH: 찔려 줄을 따라 밀려나다 넘어진다 (12-23).
enum Knock { AUTO, NONE, FLY, LAUNCH, EDGE, SLAM, PUSH }

@export_group("어떤 공격이")
## 규칙: 이 종류(EnemyAttackData.Kind 번호)의 우두머리 큰 한 방은 날아감 / 뜸. 둘 다 아니면 없음 (큰 한 방 밀림 그대로).
@export var fly_kinds: PackedInt32Array = PackedInt32Array([3, 4])
@export var launch_kinds: PackedInt32Array = PackedInt32Array([2])
@export var slam_kinds: PackedInt32Array = PackedInt32Array([0])
@export var push_kinds: PackedInt32Array = PackedInt32Array([6])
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

@export_group("날아가는 쪽 (HeroBlow)")
## 쓸기: 적 반대쪽과 칼 가는 쪽을 섞는 몫 (0 = 적 반대쪽만, 1 = 칼 가는 쪽만).
@export_range(0.0, 1.0) var sweep_weight: float = 0.55
## 돌진: 줄 가장자리에 서 있었을 때 옆으로 비껴 나가는 몫 (줄 방향 1에 더함).
@export var charge_side: float = 0.4

@export_group("날아감")
@export var fly_px: float = 250.0
@export var fly_time: float = 0.36
## 날아가며 살짝 뜨는 높이(px, 그림만).
@export var fly_lift: float = 22.0
## 날아가는 시간 가운데 공중에 떠 있는 몫 (그 뒤는 땅에 닿아 미끄러진다, 그림만).
@export var fly_air: float = 0.62
## 날아가는 첫 stretch_time초 동안 몸이 날아가는 쪽으로 늘어나는 배 (만화처럼, 가로지르는 쪽은 그만큼 가늘게). 1 = 없음.
@export var stretch: float = 1.2
@export var stretch_time: float = 0.12
@export var stretch_fade: float = 0.06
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
## 꼭대기에 머무는 정도 (2 = 포물선, 클수록 빨리 솟고 오래 떠 있다 — 전체 시간·높이는 그대로, 그림만).
@export var launch_hang: float = 3.2
@export var land_shake: float = 0.35

@export_group("내려찍힘")
## 눌렸다가 누울 때까지(초)와 누워 있는 시간(초). 합은 뜸(launch_time + down_time)과 같게 — 못 움직이는·무적 시간이 안 늘게.
@export var slam_time: float = 0.5
@export var slam_down: float = 0.85
## 누운 채 친 적 반대쪽으로 미끄러지는 거리(px)와 시간(초) — 예전 뜸(launch_px)만큼 적에게서 떨어지게.
@export var slam_px: float = 50.0
@export var slam_skid: float = 0.25
## 납작하게 눌린 채 버티는 시간(게임 초 — 맞는 순간 멈춤 stop초가 앞에 더해져 눈에는 0.16초)과 눌린 크기 (발 자리 고정: 가로, 세로).
## 그 뒤 squash_back초에 squash_pop까지 튀어 올랐다가 pop_back초에 제 크기로.
@export var squash_hold: float = 0.06
@export var squash_back: float = 0.08
@export var squash: Vector2 = Vector2(1.7, 0.35)
@export var squash_pop: Vector2 = Vector2(0.84, 1.2)
@export var pop_back: float = 0.12

@export_group("화면 끝 밀침 (EDGE)")
## 지금 화면(흔들림 뺀 카메라 영역) 가장자리에서 이만큼(px) 안쪽 + 영웅 몸 반지름까지 민다. 위·아래는 HUD 몫(CombatFeelData)을 더 뺀다.
@export var edge_margin: float = 28.0
## 밀리는 거리 하한·상한(px) — 화면 끝이 너무 가깝거나(이미 끝) 카메라가 없을 때.
@export var edge_min_px: float = 140.0
@export var edge_max_px: float = 900.0
## 끝까지 가는 시간(초, 처음 빠르고 끝에서 덜 느려짐 — 벽에 '꽝').
@export var edge_time: float = 0.34
@export var edge_lift: float = 26.0
## 화면 끝 벽: 박힘 멈춤(실제 시간 초), 흔들림, 화면을 벽 쪽으로 차는 px, 되튐 거리·시간.
@export var edge_wall_stop: float = 0.1
@export var edge_shake: float = 0.7
@export var edge_kick_px: float = 18.0
@export var edge_bounce_px: float = 48.0
@export var edge_bounce_time: float = 0.18
## 튕긴 뒤 비틀거림(초, 무적·움직임 없음) — 짧게 (꼼짝 못 하게 묶기 금지). 낙법(내닫기)으로 바로 일어남은 그대로.
@export var edge_stagger: float = 0.3
## 비틀거림 기울기(도) — 눕지 않고 휘청.
@export var edge_tilt_deg: float = 24.0
## 밀리는 동안 카메라 따라가기 빠르기 (느리게 = 화면이 멈춰 있어 끝에 부딪히는 것이 보임). 0이면 평소 규칙.
@export var edge_follow_speed: float = 0.8
## 벽 박힘 소리 (차례대로 다 냄), 먹 터짐 크기 배율.
@export var edge_sfx: Array[StringName] = [&"thud", &"gugak_buk"]
@export var edge_splat_mult: float = 1.7
## 벽 박힘 먹 터짐 (영웅 몸 위 칸, 벽 쪽에서 되튀는 쪽으로 튐 — 땅 자국은 몸 아래라 무대 소품에 가려 덜 보였다). 비면 없음.
@export var edge_vfx: SkillVfxData
## 벽 박힘 먹 튐을 그리는 위 칸 z (HeroKnockFx 아래 칸 -1에 더함 — 무대 소품·영웅 위).
@export var top_z: int = 3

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


## 이 공격(d, 친 적이 우두머리인지 boss, 큰 한 방인지 big)이 영웅을 어떻게 하나: NONE / FLY / LAUNCH / SLAM / PUSH.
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
	if slam_kinds.has(int(d.kind)):
		return Knock.SLAM
	if push_kinds.has(int(d.kind)):
		return Knock.PUSH
	return Knock.NONE
