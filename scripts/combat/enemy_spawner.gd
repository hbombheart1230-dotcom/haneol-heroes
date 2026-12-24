class_name EnemySpawner
extends Node2D
## 플레이어 주변 화면 밖 고리 영역에 적을 생성한다. 동시 최대 max_alive마리.
## 등장 길 둘은 나눠 둔다: 물결 모드 SpawnWaves (예고 뒤 등장 포함), 시간 따라 나오는 모드 SpawnTimed. 여기는 공통 상태·한 마리 만들기·자리.

signal enemy_killed(enemy: Enemy)
signal boss_spawned(boss: Enemy)

@export var enemy_scene: PackedScene
@export var target: Node2D
@export var max_alive: int = 30
## 생성 간격(초). 시작 값에서 60초에 걸쳐 최소 값까지 줄어든다. 실험 값.
@export var interval_start: float = 0.6
@export var interval_min: float = 0.2
@export var ramp_time: float = 60.0
## 플레이어로부터 생성 거리 (세로 화면 밖 근처).
@export var ring_min: float = 520.0
@export var ring_max: float = 700.0
## 생성 가능 영역 (월드 좌표). 크기 0이면 제한 없음.
@export var arena_rect: Rect2 = Rect2()
## 걸을 수 있는 곳 (StageTheme.walk_area): 등장 자리와 적 이동을 이 안에 (WalkArea). 비면 arena_rect만.
var walk_area: PackedVector2Array = PackedVector2Array():
	set(v):
		walk_area = v
		walk_area_version += 1
## walk_area를 새로 넣을 때마다 하나씩 (PocketGuard가 칸 지도를 다시 만들 때를 안다: 적마다 매 틱 배열을 견주지 않게).
## walk_area는 통째로만 바꾼다 (StageApply·ZoneHop). 안을 고쳐 쓰면 이 수가 안 늘어 PocketGuard가 모른다.
var walk_area_version: int = 0
## 한꺼번에 부르는 무리(중간 우두머리 셋)·우두머리 부하를 하나씩 이만큼(초) 늦춰 만든다: 큰 적 여럿을 한 프레임에 만들면 폰에서 멈칫한다
## (2026-11-26 사용자 폴드 7 "몹이 갑자기 많이 확 뜰 때" 끊김, PC 측정: 셋 등장 프레임 3마리). 나오는 수·때는 그대로 (0.1초 안).
@export var group_spread: float = 0.05
@export var active: bool = true
## 적 종류와 가중치, 등장 시작 시각(초). 비어 있으면 enemy_scene 기본 데이터만.
@export var spawn_table: Array[EnemyData] = []
@export var spawn_weights: PackedFloat32Array = PackedFloat32Array()
@export var unlock_times: PackedFloat32Array = PackedFloat32Array()
## 보스와 등장 시각(초). 한 번만 나온다. null이면 보스 없음.
@export var boss_data: EnemyData
@export var boss_time: float = 40.0

var boss_spawned_once: bool = false
## 우두머리가 나올 자리 (INF면 영웅 둘레 아무 데나). 구역 건너뛰기(ZoneHop)가 마지막 배에서 정한다.
var boss_point: Vector2 = Vector2.INF
## 지금 구역의 얼음 바닥 (ZoneData.ice, ZoneHop이 넣는다): 여기서 나온 적이 미끄러진다. null = 얼음 없음.
var ice: IceFloorData
## 정예와 등장 시각(초, 오름차순). 시각마다 한 마리.
@export var elite_data: EnemyData
@export var elite_times: PackedFloat32Array = PackedFloat32Array()
var _elites_spawned: int = 0
signal elite_spawned(elite: Enemy)

var elapsed: float = 0.0
var rng := RandomNumberGenerator.new()
var _cooldown: float = 0.0
## 무리 이벤트 (포위·휩쓸기·떼). horde_enabled가 false면 없음 (테스트).
@export var horde_enabled: bool = true
var horde := HordeDirector.new(Enemy.ai_data())
signal horde_started(kind: int)
## 숨 고르기 (물결 끝 = slowmo true, 보스 단계 바뀜 = false): Main이 쌓인 강화를 연다.
signal breather(slowmo: bool)
## 물결이 곧 시작된다 (번호 0부터, 우두머리 물결 제외): 패 고르기가 끝나 숨 고르기가 다시 흐르는 때, 적 등장 전에.
signal wave_announce(index: int, elite: bool)
## 물결을 깨서 체력이 회복됐다 (회복한 양, 0보다 클 때만): Main이 회복 표시를 띄운다.
signal wave_healed(amount: int)
var _announced: int = -1

## 물결 모드 (무대 데이터 StageTheme.waves). null이면 시간 따라 계속 나오는 지금 방식.
var waves: WaveRunner
## 끝없는 싸움 (StageTheme.survival, SurvivalSpawn.setup): 있으면 물결·시간 등장 대신 가상 대기줄. null이면 지금 그대로.
var survival: SurvivalQueue
var survival_data: SurvivalData
var survival_run: SurvivalRounds  # 끝없는 바퀴 (졸병 모음이 없으면 상한 고정·무대 표)
var survival_scale: SurvivalScale
var survival_load: SurvivalLoad
## 예고 중인 등장 자리 수 (화면 최대에 센다).
var _warnings: int = 0
## 갈라지는 정예가 쓰러짐: 조각은 한 틀 뒤에 나오니 다음 물결 틱 한 번은 적이 남은 것으로 센다 (SpawnWaves, 12-24).
var split_wait := false
## 살아 있는 대형 머리들 (FormationSpawn).
var formations: Array[FormationBrain] = []
## 중간 우두머리 처치 연출이 끝나는 시각 (GameTime.now_ms, BossStaging.play_finale). 그때까지 물결이 끝나지 않아
## 숨 고르기·패 고르기가 연출 뒤에 뜬다. 판 시각이라 시뮬레이션(GameTime.clock)에서도 풀린다.
var finale_until_ms: int = 0
## true면 다음 물결을 기다린다 (강화 고르는 중, Main이 넣는다).
var hold_check: Callable
## 물결 등장 자리가 막힌 곳(벽·바위 같은 장애물)인지 묻는 함수 (p, 여유) → bool. 비면 검사 없음.
var blocked_check: Callable
## 영웅이 못 닿는 주머니 지킴 (등장 자리 옮기기·쏘기 막기, PocketGuard). obstacles는 StageApply가 넣는다.
var pockets := PocketGuard.new(self)
## 막힌 자리면 다시 뽑는 횟수.
@export var spawn_point_tries: int = 8
## 등장 자리 통계 (측정용): 첫 둘레가 다 막혀 넓힌 횟수, 끝까지 막힌 횟수.
var spawn_widened := 0
var spawn_stuck := 0
## 등장 자리와 장애물 사이 여유 (px, 몸 반지름쯤).
@export var spawn_clearance: float = 24.0
## 0 이상이면 near_point가 보이는 화면(카메라 줌 반영) 안 여유 px에 들게 타원으로 줄인다 (물결 모드).
var view_margin: float = -1.0
## 물결 적 데이터에 난이도를 입힌다 (Main이 넣는다, 비면 그대로).
var data_scaler: Callable
## 중간 우두머리 성질 (어려움 이상, 난이도 틀이 넣는다). null이면 보통 그대로.
var mid_traits: MidBossTraits
## 전장 성질 (StageTheme.grunt_traits): 나오는 적마다 for_ids에 든 것만 붙인다 (ReadMoves.for_id).
var stage_traits: Array[EnemyTraitData] = []
## 판의 난이도 단계 (StageApply가 넣는다): 나오는 적에게 넘겨 성질을 가른다. 0 = 보통.
## 고른 난이도 (0 보통·1 어려움·2 지옥): 지옥 전용 성질만 본다 (EnemyTraitData.min_mode 2).
var difficulty_mode: int = 0
## 판 씨앗 (BossDraw.seed_of, StageApply가 넣는다): 중간 우두머리 뽑기 묶음(boss_feel.draw_pool)도 우두머리처럼 판마다 고정.
var draw_seed: int = 0
## 우두머리 고유 수단 단계 (SmartsLadder.boss_level_of — 보통에서도 장을 따름): 길막 벽 수·격노 외침 정예 수.
var boss_level: int = 0
var difficulty_level: int = 0:
	set(v):
		difficulty_level = v
		if waves:
			waves.smarts = v
## 이 판에 나온·버려진 대형 묶음 수 (기록·시뮬 보고용, 사용자 2026-12-01 "대형은 다 나오게"): wave 물결 대형, boss 우두머리 부르기,
## mid 중간 우두머리 부르기, dropped 정했지만 끝내 못 낸 것 (부른 이 쓰러짐·판 끝·다시 시도 다 씀·영웅이나 대형 대원이 없음),
## retry 잠깐 막혀 (단계 전환 무적·처치 연출·강화 고르기) 다시 시도로 미룬 횟수. 동시 상한은 보지 않는다 (BossCalls).
## 구역 세대 (ZoneHop이 구역을 넘길 때 +1): 넘기기 전 부르기가 다시 시도로 새 구역에 나오지 않게 (BossCalls).
var zone_gen: int = 0
## 부르기 공용 줄 (CallQueue.of로 만든다): 우두머리급 부르기 묶음을 한 순간 burst_max까지, 나머지는 간격을 두고.
var call_queue: CallQueue
var formation_counts := {"wave": 0, "boss": 0, "mid": 0, "dropped": 0, "retry": 0}
## 장면에 정해 둔 무리 이벤트 켜짐 (물결 무대에서 물결 없는 무대로 바꾸면 되돌린다).
var _horde_default: bool = true


func _ready() -> void:
	_horde_default = horde_enabled
	AttackTokens.clear()  # 새 판: 지난 판의 공격권이 남지 않게
	VolleyBeat.reset()  # 지난 판 일제 사격의 명중 수도
	StageGuests.reset(self)  # 떠도는 적장은 판마다 새로 굴림
	EnemySpriteFrame.host = self  # 잡몹 그림은 그리기 프레임당 한 번 (_process에서 비움)


func alive_count() -> int:
	var n := 0
	for c in get_children():
		if c is Enemy and not c.is_queued_for_deletion() and not c.has_meta(EnemyDeathPose.META) 				and not ((c as Enemy).health and (c as Enemy).health.is_dead()):  # 쓰러진 몸·물러나는 몸(EnemyRetreat)·날아가는 처치 몸(EnemyFling)은 세지 않는다
			n += 1
	return n


func current_interval() -> float:
	return lerpf(interval_start, interval_min, clampf(elapsed / maxf(ramp_time, 0.001), 0.0, 1.0))


## 중심에서 고리 영역의 무작위 위치. arena_rect 안으로 보정한다.
func pick_spawn_position(center: Vector2) -> Vector2:
	var angle := rng.randf_range(0.0, TAU)
	var dist := rng.randf_range(ring_min, ring_max)
	var p := center + Vector2.from_angle(angle) * dist
	p = bounded(p)
	return p


## 지금 시각에 등장 가능한 종류 중 가중치로 하나 (SpawnTimed). 표가 비면 null.
func pick_data() -> EnemyData:
	return SpawnTimed.pick_data(self)


## 화면 밖 고리에 한 마리 (SpawnTimed). 생성 성공 시 적 노드, 아니면 null.
func spawn_one() -> Enemy:
	return SpawnTimed.spawn_one(self)


func spawn_boss() -> Enemy:
	if boss_data == null or boss_spawned_once:
		return null
	var at := boss_point
	if at == Vector2.INF and target:  # 정한 자리가 없는 전장 (적장 사냥 벌판): 멀찍이, 그러나 화면 안·장애물 밖 (12-24)
		at = near_point(target.global_position, ring_min, ring_max)
	var e := spawn_at(boss_data, at)
	if e:
		boss_spawned_once = true
		BossStaging.attach(self, e)  # 박자·연출 (boss_feel이 있는 보스만)
		boss_spawned.emit(e)
	return e


## 정예 한 마리 (동시 최대 수와 상관없이 나온다).
## configure: add_child 전에 적을 꾸민다 (elite_spawned 전, 예: 객귀 meta).
func spawn_elite(at: Vector2 = Vector2.INF, d: EnemyData = null, configure: Callable = Callable()) -> Enemy:
	var ed := d if d else elite_data
	var traits: Array[MidBossTraitData] = []  # 어려움 이상: 중간 우두머리 성질 (MidBossTraits, 보통은 없음)
	if ed and ed.boss_feel:  # 중간 보스: 변종 없이, 박자·연출 (BossStaging)
		if ed.boss_feel.draw_pool and not ed.is_boss:  # 어려움부터 뽑기 기술 (보통은 그대로, 명량 중간 셋 — myeongnyang_mid_moves.md §3)
			var group := BossDraw.group_moves(self)  # K2: 무리 단위 금지 짝 (앞서 나온 중장 — spawn_at이 곧장 자식으로 넣음)
			ed = BossDraw.apply(ed, draw_seed ^ hash(String(ed.id)), -1, difficulty_level, difficulty_mode, group)
		if mid_traits:
			traits = mid_traits.pick_for(ed)
		var md := MidBossTraits.apply(ed, traits)
		if band_scaler.is_valid():  # 뽑기·성질이 붙인 공격도 능력치 배율 (이미 받은 공격은 그대로)
			md = band_scaler.call(md, true)
		var m := spawn_at(md, at, configure)
		if m:
			if not traits.is_empty():
				MidBossTraits.after_spawn(m, traits)
			BossStaging.attach(self, m)
			elite_spawned.emit(m)
			_elite_moment(m)
		return m
	var affixes := Enemy.ai_data().elite_affixes
	var af: EliteAffixData = affixes[rng.randi() % affixes.size()] if not affixes.is_empty() else null
	if mid_traits and ed:  # 근접 정예 대장(무리의 돌격)도 성질을 받는다
		traits = mid_traits.pick_for(ed)
	var setup := func(en: Enemy) -> void:
		en.affix = af
		if configure.is_valid():
			configure.call(en)
	var e := spawn_at(MidBossTraits.apply(ed, traits), at, setup) if ed else null  # d(boss_feel 없는 무리·객귀 정예)도 제 자료로 (전엔 elite_data로 바뀌었음, 통합 18.8 Codex)
	if e:
		if not traits.is_empty():
			MidBossTraits.after_spawn(e, traits)
		elite_spawned.emit(e)
		_elite_moment(e)
	return e


## at(월드 좌표)에 생성 (INF면 고리 영역 무작위). configure는 add_child 전에 적을 꾸민다 (변종·떼 배율).
## extra = true(무리·분열)면 max_alive + horde_extra_alive까지만.
func spawn_at(d: EnemyData, at: Vector2, configure: Callable = Callable(), extra: bool = false) -> Enemy:
	if enemy_scene == null or target == null or FoeHuntOnly.blocked(d):  # 적장 사냥: 졸병은 어느 길로도 안 나온다
		return null
	if extra and alive_count() >= max_alive + Enemy.ai_data().horde_extra_alive:
		return null
	var e := enemy_scene.instantiate() as Enemy
	e.data = d
	e.target = target
	e.difficulty_level = difficulty_level
	e.difficulty_mode = difficulty_mode
	e.wave_number = waves.number() if waves else 0
	e.stage_traits = ReadMoves.for_id(stage_traits, d.id)
	var p := pick_spawn_position(target.global_position) if at == Vector2.INF else at
	p = bounded(p)
	e.position = p - global_position
	if configure.is_valid():
		configure.call(e)
	e.killed.connect(_on_killed)
	add_child(e)
	SpawnGrace.hold(self, e)  # 나온 뒤 잠깐 접촉 피해 없음 (바닥 예고 끈 뒤 바로 옆 등장)
	return e


func _on_killed(en: Enemy) -> void:
	enemy_killed.emit(en)
	BossCalls.on_killed(en, self)  # 중간 우두머리 셋 가운데 쓰러지면 대형을 부른다
	# 분열 변종: 작은 적으로 갈라진다 (변종은 물려받지 않음). 판이 끝났으면(플레이어 사망) 갈라지지 않는다.
	var hero := MetaRef.valid(target) as Player
	var over := not active or (hero != null and hero.is_dead())
	if en.affix and en.affix.split_count > 0 and not over:
		var af := en.affix
		split_wait = true
		for i in af.split_count:
			var off := Vector2.from_angle(TAU * i / af.split_count) * en.body_radius * 2.0
			_split_later.call_deferred(en.data, en.global_position + off, af)


## 분열 조각 (한 프레임 뒤). 그사이 판이 끝났으면 만들지 않는다.
func _split_later(d: EnemyData, at: Vector2, af: EliteAffixData) -> void:
	var hero := MetaRef.valid(target) as Player
	if not active or (hero != null and hero.is_dead()):
		return
	spawn_at(d, at, func(s: Enemy) -> void:
		s.hp_mult = af.split_hp_mult
		s.size_mult = af.split_scale, true)


## 무리 이벤트 하나를 연다 (SpawnTimed, 종류는 HordeDirector.Kind). 생성한 수를 돌려준다.
func start_horde(kind: int) -> int:
	return SpawnTimed.start_horde(self, kind)


## 물결 모드 켜기·끄기 (새 판마다 처음부터).
func set_waves(d: WaveSetData) -> void:
	waves = WaveRunner.new(d) if d else null
	if waves:
		waves.smarts = difficulty_level
	view_margin = d.spawn_screen_margin if d else -1.0
	_warnings = 0
	finale_until_ms = 0
	horde_enabled = false if d else _horde_default


## 중간 우두머리 처치 연출 중인지.
func finale_playing() -> bool:
	return GameTime.now_ms() < finale_until_ms


## 물결 모드에서 처치 경험치 배율 (아니면 1).
func xp_mult() -> float:
	if survival and survival_data:
		return survival_data.xp_at(survival.at_round)
	if waves and waves.phase == WaveRunner.Phase.BOSS and waves.data.boss_xp_mult >= 0.0:
		return waves.data.boss_xp_mult
	return waves.data.xp_mult if waves else 1.0


## 지금 강화를 열어도 되는지 (물결 싸움 중·보스전 중에는 숨 고르기까지 쌓아 둔다).
func can_offer() -> bool:
	return waves == null or waves.phase == WaveRunner.Phase.GAP or waves.phase == WaveRunner.Phase.BOSS_WAIT


## 화면 안 등장 자리: center에서 min~max px (전장 안). 자리 계산은 SpawnPlace (줄 수 나눔).
func near_point(center: Vector2, dmin: float, dmax: float) -> Vector2:
	return SpawnPlace.near_point(self, center, dmin, dmax)


## 화면 안에 들게 줄인 등장 오프셋 (SpawnPlace.fit_view).
func fit_view(off: Vector2, dmax: float) -> Vector2:
	return SpawnPlace.fit_view(self, off, dmax)


## 보이는 화면의 반폭·반높이 (월드 px, 카메라 줌 반영). 카메라가 없으면 INF.
func view_half() -> Vector2:
	return SpawnPlace.view_half(self)


## at이 장애물 속이거나 전장 밖이면 around 둘레에서 다시 뽑은 자리 (보스 부하 소환).
func safe_point(at: Vector2, around: Vector2, dmin: float, dmax: float) -> Vector2:
	return SpawnPlace.safe_point(self, at, around, dmin, dmax)


## 무리 정예(WaveData.elite_group)에 입힐 배율 (영웅 보스 배율 × 난이도 단계, StageApply가 넣는다). 없으면 data_scaler.
var elite_scaler: Callable
## 능력치 배율만 (StatBands, StageApply가 넣는다): (data, only_new) → 사본. 중간 우두머리 뽑기·성질로 나중에 붙은 공격, 공격이 부른 적.
var band_scaler: Callable


## 예고 뒤 등장 (SpawnWaves.warn). extra: 예고를 이만큼(초) 더 길게 (group_spread).
func warn_spawn(d: EnemyData, at: Vector2, elite: bool = false, extra: float = 0.0, configure: Callable = Callable()) -> void:
	if not FoeHuntOnly.blocked(d):  # 적장 사냥: 졸병 자리에 예고도 없다
		SpawnWaves.warn(self, d, at, elite, extra, configure)


func tick(delta: float) -> void:
	SpawnGrace.tick(self, delta)  # 꺼진 뒤에도 센다: 끄기 직전에 나온 장이 피해 0으로 남지 않게 (Codex 3fdb5715)
	if not active:
		return
	elapsed += delta
	if call_queue:
		call_queue.tick(delta)
	FormationSpawn.tick_all(self, delta)
	if waves:
		SpawnWaves.tick(self, delta)  # 물결 모드
	elif survival:
		SurvivalSpawn.tick(self, delta)  # 끝없는 싸움 (가상 대기줄)
	else:
		SpawnTimed.tick(self, delta)  # 시간 따라 계속 나오는 등장


func _physics_process(delta: float) -> void:
	tick(delta)


func _process(_delta: float) -> void:
	EnemySpriteFrame.flush()


func _exit_tree() -> void:
	EnemySpriteFrame.release(self)


## 걸을 수 있는 곳(walk_area, 있으면) 또는 전장 사각(arena_rect) 안으로 보정한 자리.
func bounded(p: Vector2) -> Vector2:
	if walk_area.size() >= 3:  # 무대의 걸을 수 있는 곳이 사각 경계를 대신한다
		return WalkArea.clamp_point(walk_area, p)
	return p.clamp(arena_rect.position, arena_rect.end) if arena_rect.has_area() else p


## 정예 등장 (큰 순간 시험판, 예전엔 그림만): 중장·대장은 깃발·카드가 따로 있어 정예 등급만.
func _elite_moment(m: Enemy) -> void:
	if m and m.data and TierLookData.tier(m.data) == 1:
		BigMoment.fire(&"elite")
