extends RefCounted
## 영웅 화력 재기 틀 (보고용·결정적): 무적 영웅 하나와 적 목록을 프레임마다 손으로 돌린다. 세계 한 틱·출처는 tests/hero_dps_world.gd.
## 손: 0.2초 탭 연타(1번 4타 기술은 연타 끝) + 자동 평타. all_skills면 2·3·4번도:
##  - 3번: 적이 counter_gap초마다 예고된 공격을 한다고 보고, 그때 영웅이 피했다(SkillCaster.on_evade, 게임의 회피 성공 길) →
##    COUNTER_LATE초 뒤 반격 (창이 열려 있고 쿨타임이 끝났으면). 실제 몸 피하기는 돌리지 않는다.
##  - 2번: 쿨타임이 끝나면 가장 가까운 적 쪽으로 정말 내닫는다 (Player.request_dash). 기술은 게임과 같이 DashAutoSkill이 낸다.
##    내닫기가 끝나고 BACK_AFTER초 뒤 영웅을 home으로 되돌린다 (걸어 돌아오는 시간 0).
##  - 4번: 쿨타임이 끝나면 kit.full_charge_time초 동안 탭·자동 평타를 멈추고 모은 뒤 가장 가까운 적 쪽을 보고 다 모아 낸다.
##  돌고 있는 다른 기술 진행(여진·장판 등)은 막지 않는다.
## 피해 출처: 적 Health.damaged 순간의 src (평타 / "N번 기술id" / 몸 / 적 차례).
## 판 꾸리기: setup(허수아비·떼 — 이 틀이 영웅을 만든다) 또는 adopt(우두머리 판 — BossSim이 만든 영웅을 쓴다, tests/hero_boss_ttk.gd).

const World := preload("res://tests/hero_dps_world.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const SOLDIER_PATH := "res://data/enemies/waegun_soldier.tres"
const DT := 1.0 / 60.0
const TAP_GAP := 0.2
## 떼가 다시 나오는 자리 반지름(px) (원거리 세종도 근접 영웅도 닿는 거리).
const RING := 160.0
const COUNTER_LATE := 0.15
const BACK_AFTER := 0.4
const SLOT_NUM := {SkillCaster.Slot.TAP: 1, SkillCaster.Slot.DASH: 2, SkillCaster.Slot.COUNTER: 3, SkillCaster.Slot.CHARGE: 4}

var suite: Node
var t := 0.0
var src := "평타"
var tally := {}
var slot_def := {}
var all_skills := true
var taps := true
var counter_gap := 6.0
## 끄면 12-22 이전 틀처럼 (A 견주기): TickDelay·트윈을 안 돌림 / 진행 출처를 첫 진행 하나로.
var tick_delays := true
var wrap_delays := true
var per_run := true
var p: Player
var atk: AutoAttack
var caster: SkillCaster
var list: Array = []
var build: RunBuild
var kills := 0
var stun_frames := 0
var enemy_frames := 0
var home := Vector2.ZERO
## 우두머리 판: 있으면 적 차례를 이것이 맡는다 (BossSim 세계 틱). stop이 참이면 run을 끝낸다. refresh: 프레임 앞 적 목록 다시.
var enemy_tick: Callable
var stop: Callable
var refresh: Callable
var methods := {}
## 손 틀 프레임 수와 물리 프레임 문 표시 (World.frame_gates).
var frame := 0
var gates := {}
var _skip := {}
var _tick_skip := {}  # _skip + 영웅·시전기 (세계 틱에서 뺀다)
var _n := 1
var _soldier: EnemyData
var _charge_left := 0.0
var _next_threat := 0.0
var _counter_at := -1.0
var _dashing := false
var _back_at := -1.0


func _init(p_suite: Node) -> void:
	suite = p_suite


## 허수아비·떼 판 (부르기 전에 물리 프레임 하나를 기다릴 것). row가 있으면 대장 바로 표의 경지·패 (보통).
func setup(hero: HeroData, row: Dictionary = {}) -> void:
	BossSim.reset_globals()
	FightRng.seed_run(5)
	t = 0.0
	EnemyAttack.clock = func() -> float: return t
	DashStyleRunner.clock = func() -> float: return t
	_skip = {}
	for c in suite.get_children():
		_skip[c] = true
	p = Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	suite.add_child(p)
	p.set_physics_process(false)
	atk = AutoAttack.new()
	atk.name = "AutoAttack"
	atk.player = p
	atk.data = hero.attack
	atk.projectile_scene = PROJECTILE_SCENE
	atk.projectile_parent = suite
	p.add_child(atk)
	atk.set_physics_process(false)
	caster = SkillCaster.new()
	caster.player = p
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = suite
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return list  # list는 늘 같은 배열 (다시 넣지 말고 고칠 것)
	caster.name = "SkillCaster"  # 게임처럼 영웅 아래 (순신 이어 베기·칼 평타 등이 영웅의 SkillCaster를 찾는다 — 12-22 실제 판 견주기에서 찾음)
	p.add_child(caster)
	caster.set_physics_process(false)
	_wire(row)
	_soldier = ResourceLoader.load(SOLDIER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


## 우두머리 판: 이미 꾸린 영웅을 쓴다 (BossSim.setup 뒤). skip: 판 전부터 있던 시험 노드 자식 + 생성기.
func adopt(player: Player, attack: AutoAttack, sc: SkillCaster, skip: Dictionary, row: Dictionary = {}) -> void:
	p = player
	atk = attack
	caster = sc
	_skip = skip
	home = p.global_position
	_wire(row)


func _wire(row: Dictionary) -> void:
	p.grant_invulnerability(100000.0)
	_tick_skip = _skip.duplicate()
	_tick_skip[p] = true
	_tick_skip[caster] = true
	slot_def = {}
	caster.skill_started.connect(_on_skill)
	if not row.is_empty():
		_grow(row)
	if per_run:
		World.attribute_runs(self, caster)
	suite.child_entered_tree.connect(_on_child)
	p.child_entered_tree.connect(_on_child)  # 영웅 밑 TickDelay (벼락·해룡 뒤따름 등)


## 시험 노드 신호를 끊는다 (우두머리 판은 이것만 하고 BossSim.free_all로 지운다).
func detach() -> void:
	if suite.child_entered_tree.is_connected(_on_child):
		suite.child_entered_tree.disconnect(_on_child)
	list.clear()
	build = null


func teardown() -> void:
	detach()
	build = null
	for c in suite.get_children():
		if not _skip.has(c):
			c.free()
	BossSim.reset_globals()


## 움직이지 않고 치지 않는 큰 허수아비 (한 놈).
func dummy() -> Enemy:
	var d := _soldier.duplicate() as EnemyData
	d.max_hp = 1000000
	d.move_speed = 0.0
	d.attack = null
	d.knockback_scale = 0.0
	var e := enemy(d, Vector2(0, -90))
	list.append(e)
	return e


## 왜군 졸병 여섯 (떼). 죽으면 refill_pack이 다시 세운다.
func pack() -> void:
	for i in 6:
		list.append(enemy(_soldier, Vector2.from_angle(TAU * i / 6.0) * RING))


func refill_pack() -> void:
	for i in list.size():
		var e: Enemy = list[i]
		if not is_instance_valid(e) or e.health.is_dead():
			kills += 1
			if is_instance_valid(e):
				e.free()
			list[i] = enemy(_soldier, p.global_position + Vector2.from_angle(TAU * _n / 6.37) * RING)


func enemy(d: EnemyData, at: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.target = p
	e.ai_seed = _n
	_n += 1
	suite.add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	watch(e)
	return e


## 이 적이 받은 피해를 출처별로 센다 (우두머리 판은 우두머리만).
func watch(e: Enemy) -> void:
	e.health.damaged.connect(_on_hit)


func total() -> int:
	var s := 0
	for k in tally:
		s += int(tally[k])
	return s


## seconds초를 돌린다 (stop이 참이면 먼저 끝). refill: 프레임 끝마다 (떼 다시 세우기).
func run(seconds: float, refill: Callable = Callable()) -> void:
	var t0 := t
	var tap_t := 0.0
	_charge_left = 0.0
	_next_threat = t + counter_gap * 0.5
	_counter_at = -1.0
	_dashing = false
	_back_at = -1.0
	while t - t0 < seconds:
		if stop.is_valid() and stop.call():
			break
		t += DT
		Engine.time_scale = 1.0
		if refresh.is_valid():
			refresh.call()
		World.frame_gates(self, p)
		src = "몸"
		p._physics_process(DT)
		_dash_back()
		src = "평타" if per_run else _first_run_src()
		caster.tick(DT, t)
		if all_skills:
			_skills()
		tap_t -= DT
		if taps and tap_t <= 0.0 and _charge_left <= 0.0:
			tap_t = TAP_GAP
			src = "평타"
			caster.combo_tap()
		src = "평타"
		if _charge_left <= 0.0:
			atk.tick(DT, list)
		_world()
		if enemy_tick.is_valid():
			enemy_tick.call()
		else:
			src = "적 차례"
			for e in list:
				if is_instance_valid(e) and not e.health.is_dead():
					e._physics_process(DT)
					enemy_frames += 1
					stun_frames += 1 if e.is_stunned() else 0
			if tick_delays:
				World.step_tweens(suite.get_tree(), DT)
		if refill.is_valid():
			refill.call()


## 한 기술만 (홀로 재기): slot을 한 번 내고 seconds초 동안 세계만 돌린다 (탭·자동 평타·다른 기술 없음).
func solo(slot: SkillCaster.Slot, seconds: float) -> void:
	all_skills = false
	taps = false
	if slot == SkillCaster.Slot.COUNTER:
		caster.on_evade()
	_face()
	if slot == SkillCaster.Slot.DASH:
		p.request_dash(p.facing)  # 내닫기 길이 허수아비를 지나며 DashAutoSkill이 2번을 낸다
	else:
		caster.cast(slot, 1.0 if slot == SkillCaster.Slot.CHARGE else 0.0)
	while seconds > 0.0:
		seconds -= DT
		t += DT
		World.frame_gates(self, p)
		src = "몸"
		p._physics_process(DT)
		src = "평타"
		caster.tick(DT, t)
		_world()
		src = "적 차례"
		for e in list:
			if is_instance_valid(e) and not e.health.is_dead():
				e._physics_process(DT)
		World.step_tweens(suite.get_tree(), DT)


## 기술이 붙인 노드 · (우두머리 판이 아니면) TickDelay 무리.
func _world() -> void:
	World.tick_children(self, suite, _tick_skip, list, DT)
	if tick_delays and not enemy_tick.is_valid():  # 우두머리 판은 BossSim 세계 틱(SimWorld.tick_world)이 돌린다
		World.tick_delays(suite.get_tree(), DT)


## 3번 > 2번 > 4번 (한 프레임 하나). 모으는 동안은 다른 기술·탭·자동 평타 없음.
func _skills() -> void:
	if _charge_left > 0.0:
		_charge_left -= DT
		if _charge_left <= 0.0:
			_face()
			caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		return
	if t >= _next_threat:  # 적의 예고된 공격 → 피함
		_next_threat += counter_gap
		caster.on_evade()
		_counter_at = t + COUNTER_LATE
	if _counter_at >= 0.0 and t >= _counter_at:
		_counter_at = -1.0
		if caster.is_counter_open():
			_face()
			caster.cast(SkillCaster.Slot.COUNTER)
			return
	if caster.kit.dash and caster.is_ready(SkillCaster.Slot.DASH) and not _dashing and _back_at < 0.0:
		_face()
		_dashing = p.request_dash(p.facing)
	elif caster.kit.charge and caster.is_ready(SkillCaster.Slot.CHARGE):
		_charge_left = maxf(caster.kit.full_charge_time, DT)


## 내닫기가 끝나면 BACK_AFTER초 뒤 home으로.
func _dash_back() -> void:
	if _dashing and not p.is_dashing():
		_dashing = false
		_back_at = t + BACK_AFTER
	if _back_at >= 0.0 and t >= _back_at:
		_back_at = -1.0
		p.global_position = home


## 가장 가까운 살아 있는 적 쪽을 본다.
func _face() -> void:
	var best := INF
	var to := Vector2.ZERO
	for e in list:
		if is_instance_valid(e) and not e.health.is_dead():
			var d: Vector2 = e.global_position - p.global_position
			if d.length_squared() < best and d.length_squared() > 1.0:
				best = d.length_squared()
				to = d.normalized()
	if to != Vector2.ZERO:
		p.facing = to


func _on_hit(_a: Node, _b: int, _c: int, _d: int, _e: float, applied: int) -> void:
	tally[src] = int(tally.get(src, 0)) + applied


func _on_skill(slot: int, def: SkillDef) -> void:
	src = "%d번 %s" % [int(SLOT_NUM.get(slot, 0)), String(def.id) if def else "?"]
	slot_def[slot] = src


func _on_child(n: Node) -> void:
	World.tag(self, n)


## 칸의 출처 이름: 마지막으로 시작한 그 칸 기술.
func slot_label(slot: int) -> String:
	return String(slot_def.get(slot, "%d번" % int(SLOT_NUM.get(slot, 0))))


## 12-22 이전 출처 (per_run 끔): 돌고 있는 첫 진행 하나의 칸.
func _first_run_src() -> String:
	for r in caster.runs.list:
		return slot_label(int(r[0]))
	return "평타"


## 대장 바로와 같은 길 (BossRush.grow + RunLevels 경지 오름): 표의 경지·패를 입힌다. 보통 난이도.
func _grow(row: Dictionary) -> void:
	SynergyState.level = 0
	SkillGrowthData.mode = 0
	SkillGrowthData.top_open = false
	build = RunBuild.new()
	build.begin(p, caster, atk)
	var progress := RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	progress.leveled_up.connect(_on_grow_level.bind(progress))
	BossRush.grow(progress, build, row)


func _on_grow_level(level: int, progress: RunProgress) -> void:
	var r := progress.rules()
	if r == null:
		return
	if r.grants_stats(level) and build.hero.level_up:
		build.apply(build.hero.level_up)
	build.set_level_vfx(r.vfx_bonus(level))
	if r.top_stage_level > 0 and level >= r.top_stage_level:
		SkillGrowthData.top_open = true
