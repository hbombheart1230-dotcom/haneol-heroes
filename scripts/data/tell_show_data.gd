class_name TellShowData
extends Resource
## 바닥 예고 보이기 난이도별 (data/ui/tell_show.tres, 2026-12-02 시안 build/plan/tell_options.gif — 결정 2번, 아침에 사용자가 고른다):
## 0 지금 (예고 내내 바닥 원·부채·띠·조준선), 1 가 (바닥 예고 없음 — 몸짓·떨림·소리만), 2 나 (예고 시간을 short_mult배로 짧게, 바닥은 그대로),
## 3 다 (바닥 예고는 맞기 late_window초 전부터만). mode_by_level[0 보통, 1 어려움, 2 지옥], 비면(기본) 모두 지금 = 게임 그대로.
## 추천: 보통 지금, 어려움 다, 지옥 가 = [0, 3, 1]. 몸짓만으로 못 읽는 공격은 always_floor에 넣어 바닥 예고를 남긴다
## (목록 build/plan/tell_body_read_list.md). 우두머리 표시(BossMark)·따라붙는 내닫기 띠는 여기 밖.

const PATH := "res://data/ui/tell_show.tres"
enum Mode { NOW, NONE, SHORT, LATE }
## 둘레 표시를 깐 공격 (EnemyAttack meta, 값 = 그 공격 자료. BossMark.spawn이 단다).
const RINGED := &"tell_ringed"

@export var mode_by_level: PackedInt32Array = PackedInt32Array()
## (나) 예고 시간 배율과 바닥 (초, 이보다 짧게는 안 줄인다 — 예고 바닥 규칙 EnemyAIData.min_windup 0.6과 같게, 검토 aacdbaf5).
## 광폭 우두머리 바닥(BossFrenzyData.windup_min 0.8)보다 짧아질 수 있다 — 나를 고르면 함께 정할 것.
@export var short_mult: float = 0.6
@export var short_min: float = 0.6
## 줄로 쏘는 탄(SHOOT, 포물선 빼고)의 겨눔에 더하는 초 (난이도별 보통·어려움·지옥, 비면 0). 39: 탄이 예고 줄 위로 날면서 줄 위에 서면 꼭 맞게 되어, 보통은 그만큼 빠져나올 틈을 준다.
@export var shot_add: PackedFloat32Array = PackedFloat32Array()
## (다) 바닥 예고가 뜨는 마지막 구간(초).
@export var late_window: float = 0.4
## 늘 바닥 예고를 보이는 공격 (EnemyAttackData.resource_scene_unique_id 또는 resource_path) — 가·다에서도.
## 기본: 한산 우두머리(수군 장수 waegun_commander) 둘레 충격파 Boss_shockwave(r250, 몸보다 훨씬 큼). 나머지는 아래 규칙으로 (build/plan/tell_body_read_list.md '남길 것').
@export var always_floor: PackedStringArray = PackedStringArray(["Boss_shockwave"])

@export_group("가·다에서도 바닥 예고를 남기는 규칙")
## 일제 사격(volley), 예고가 이보다 짧은 공격(예고 바닥 규칙 0.6초), 사격 조준선(공중 획, 화면 밖 사수), 이 반지름 이상 충격파,
## 당기기·묶기(맞으면 대가가 크고 길이가 몸에 안 보임).
@export var keep_volley: bool = true
@export var keep_below_windup: float = 0.6
@export var keep_shoot: bool = true
## 250: 한산 우두머리 충격파와 그 이어치기(r250)까지 (둘 다 이름 대신 크기로 잡는다 — 단계·광폭에서 복사돼 이름이 빠져도, 다시 매김 23530c93).
@export var keep_shockwave_radius: float = 250.0
@export var keep_pull_root: bool = true

@export_group("가: 몸짓 손질 (가일 때만, 2026-12-02 몸짓 읽기 목록)")
## ① 가일 때 앞질러 겨누기 끔 (가벼운 잡몹이 영웅 앞 150px를 치면 바닥 원 없이는 못 읽는다).
@export var no_lead_aim: bool = true
## ② 공격 종류별 예고 소리: Kind 번호 → sfx 이름. 비어 있으면 지옥에서 치기 전 소리가 없다 (사용자 37 "예고 소리 빼" — 몸짓·번쩍·표시만).
## 공격에 따로 정한 windup_sfx(총 장전 등)는 그대로 난다 (EnemyActions.windup_sound).
@export var kind_sfx: Dictionary = {}
## 예고 소리의 급 (TellSound, 소리 점검 12-24): 정예·중장, 대장이 낼 때 더할 dB와 높낮이. 대장 큰 한 방은 떼 소리를 boss_focus_db만큼 boss_focus_time초 낮춘다.
@export var elite_db: float = 9.0
@export var elite_pitch: float = 0.92
@export var boss_db: float = 13.0
@export var boss_pitch: float = 0.82
## 대장 원소 이름 (BossElementSet.element) → 예고음 위에 얇게 얹을 소리 자리. 묶음에 그 소리가 없으면 안 난다 (지금은 비어 있음).
@export var element_tell: Dictionary = {&"iron": &"tell_iron", &"fire": &"tell_fire", &"powder": &"tell_fire", &"typhoon": &"tell_water",
	&"ice": &"tell_water", &"moss": &"tell_water", &"wind": &"tell_wind", &"leaves": &"tell_wind", &"snow": &"tell_wind", &"blizzard": &"tell_wind"}
@export var elite_strike_db: float = 3.0
@export var boss_strike_db: float = 6.0
@export var boss_focus_db: float = 7.0
@export var boss_focus_time: float = 0.35
## ③ 맞기 직전 번쩍·떨림을 더 일찍(초)·세게(px) — 지금은 0.15초·3px.
@export var flash_time: float = 0.32
@export var shake_px: float = 5.5
## ④ 영웅 자리에 떨어지는 공격(SLAM)은 큰 원 대신 떨어질 자리에 작은 표시 (반지름 px, 조여드는 붓 획 넷 — 가운데 빈 틈·획 길이·굵기는 반지름 배수).
@export var slam_mark: bool = true
@export var slam_mark_radius: float = 14.0
@export var slam_mark_gap: float = 1.15
@export var slam_mark_stroke: float = 1.2
@export var slam_mark_thick: float = 0.42
## 치기 직전 호박빛 (12-25, 세 난이도 같은 색·때는 저마다): 처음 이만큼(초)은 몸 전체가 튀고, 그 뒤엔 실루엣 테만 남는다.
@export var strike_pop: float = 0.08

static var _cached: TellShowData


static func get_default() -> TellShowData:
	if _cached == null:
		_cached = load(PATH) as TellShowData
		if _cached == null:
			_cached = TellShowData.new()
	return _cached


## 번쩍임이 시작된 지 since초일 때 몸빛의 세기 (1 = 흰 번쩍만큼, 0 = 테만).
func strike_body(since: float) -> float:
	return clampf(1.0 - (since - strike_pop) / 0.05, 0.0, 1.0)


func mode_for(level: int) -> Mode:
	if level < 0 or level >= mode_by_level.size():
		return Mode.NOW
	return clampi(mode_by_level[level], 0, 3) as Mode


func keeps_floor(d: EnemyAttackData) -> bool:
	if d == null:
		return false
	if always_floor.has(d.resource_scene_unique_id) or always_floor.has(d.resource_path):
		return true
	if (keep_volley and d.volley) or d.floor_shown or float(d.get_meta(EnemyAttackData.TELL_RAW, d.windup)) < keep_below_windup:
		return true
	if keep_shoot and d.kind == EnemyAttackData.Kind.SHOOT:
		return true
	if d.kind == EnemyAttackData.Kind.SHOCKWAVE and d.radius >= keep_shockwave_radius:
		return true
	return keep_pull_root and (d.kind == EnemyAttackData.Kind.PULL or d.root_time > 0.0)


## 이 난이도가 '가'(바닥 예고 없음)인지 — 몸짓 손질(①~④)은 이때만.
func no_floor(level: int) -> bool:
	return mode_for(level) == Mode.NONE


## ③ 맞기 직전 번쩍·떨림 시간·세기 (가가 아니면 base 그대로).
func flash_time_for(level: int, base: float) -> float:
	return maxf(flash_time, base) if no_floor(level) else base


func shake_px_for(level: int, base: float) -> float:
	return maxf(shake_px, base) if no_floor(level) and base > 0.0 else base


## ② 예고 소리 (가이고 공격에 따로 정한 소리가 없을 때만 종류별 — 비스듬한 띠는 칼 휘두름, 아니면 빈 이름).
func windup_sfx_for(d: EnemyAttackData, level: int) -> StringName:
	if not no_floor(level) or d == null or d.windup_sfx != &"":
		return &""
	return StringName(kind_sfx.get(int(EnemyAttackData.Kind.CONE) if d.band_tilt_deg != 0.0 else int(d.kind), &""))


## 줄 양옆에 빠질 길 막기 띠(BossMark FLANKS)가 정말 깔린 예고인가. 양옆 띠는 어느 난이도든 처음부터 보이므로 가운데(제 띠)도 함께 보인다 —
## 가운데만 늦거나 숨으면 맞는 자리가 빈틈으로 읽혔다 (사용자 12-25 '가'). 띠를 안 깐 줄 공격은 난이도 규칙 그대로.
static func flanked(a: EnemyAttack) -> bool:
	return a.escape_blocked.is_valid()  # BossMark.spawn이 양옆 띠를 깔 때만 넣고, 새 예고마다 비운다


## 둘레 표시(BossMark AROUND: 화살 비·화약 단지·덫)가 깔린 예고인가. 둘레 원은 처음부터 보이니 가운데(제 원)도 함께 — 발밑만 늦거나 숨으면
## 가장 맞기 쉬운 자리가 안전해 보였다 (12-25, 위 '가'와 같은 원칙). 가운데가 안 치는 공격(반지름 0)은 그대로.
static func ringed(a: EnemyAttack) -> bool:
	return a.data != null and a.has_meta(RINGED) and a.get_meta(RINGED) == a.data


## 곁에 처음부터 보이는 표시가 깔려 가운데도 처음부터 보여야 하는 예고인가.
static func middle_told(a: EnemyAttack) -> bool:
	return flanked(a) or ringed(a)


## 이 예고의 바닥 그림을 지금 그리나 (a: 예고 중인 공격, level: 그 적의 난이도).
func floor_visible(a: EnemyAttack, level: int) -> bool:
	if middle_told(a):
		return true
	match mode_for(level):
		Mode.NONE:
			return keeps_floor(a.data)
		Mode.LATE:
			return keeps_floor(a.data) or a.windup_left() <= late_window
	return true


## 예고 시간 (나에서만 줄임).
func windup_for(d: EnemyAttackData, level: int) -> float:
	if mode_for(level) != Mode.SHORT or keeps_floor(d):
		return d.windup + shot_extra(d, level)
	return maxf(d.windup * short_mult, minf(short_min, d.windup))


func shot_extra(d: EnemyAttackData, level: int) -> float:
	if d.kind != EnemyAttackData.Kind.SHOOT or d.lob != null or level < 0 or level >= shot_add.size():
		return 0.0
	return shot_add[level]
