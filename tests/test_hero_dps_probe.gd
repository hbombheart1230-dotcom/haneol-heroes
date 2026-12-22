extends GdUnitTestSuite
## 영웅 화력 재기 (보고용, 결정적): 영웅을 무적으로 두고 30초 동안 탭 연타 + 자동 공격만으로
##  - 한 놈: 움직이지 않는 큰 허수아비 하나에 준 초당 피해 (보스전 화력)
##  - 떼: 같은 왜군 졸병 여섯이 계속 다시 나올 때 초당 처치 (잡몹 구간 화력)
## 결과는 로그([hero-dps])에 남긴다. 보스 체력 배율(HeroData.boss_hp_mult)의 근거.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const SOLDIER_PATH := "res://data/enemies/waegun_soldier.tres"
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0
const TIME := 30.0
const TAP_GAP := 0.2
## 떼가 다시 나오는 자리 반지름(px) (원거리 세종도 근접 영웅도 닿는 거리).
const RING := 160.0

var _t := 0.0
## 피해 출처 나누기 (보고용, 동작 그대로): 지금 피해를 내는 것의 이름 · 이름별 피해 합 · 슬롯별 마지막 기술 id.
var _src := "평타"
var _tally := {}
var _slot_def := {}
## 진단 (보고용): 연타 최대 수 · 마무리 수 · 기술 시작 수.
var _dbg := {}
## 대장 바로 표 (영웅 자기 세 장의 우두머리 나오는 순간 경지·패).
const OWN_STAGES := {"yi_sun_sin": ["hansan_1592", "myeongnyang_1597", "noryang_1598"],
	"gwanggaeto": ["manchuria_395", "yodong_402", "silla_relief_400"],
	"sejong": ["gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443"],
	"shin_saimdang": ["chochungdo", "chochungdo2_garden", "mukpodo_garden"]}


func after_test() -> void:
	BossSim.reset_globals()


func _hero(id: String) -> HeroData:
	return ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


func _enemy(d: EnemyData, p: Player, at: Vector2, n: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.target = p
	e.ai_seed = n
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.health.damaged.connect(_on_hit)
	return e


func _on_hit(_a: Node, _b: int, _c: int, _d: int, _e: float, applied: int) -> void:
	_tally[_src] = int(_tally.get(_src, 0)) + applied


func _on_skill(slot: int, def: SkillDef) -> void:
	_dbg["started"] = int(_dbg.get("started", 0)) + 1
	_src = String(def.id) if def and def.id != &"" else "slot%d" % slot
	_slot_def[slot] = _src


func _on_grow_level(level: int, progress: RunProgress, build: RunBuild) -> void:
	var r := progress.rules()
	if r == null:
		return
	if r.grants_stats(level) and build.hero.level_up:
		build.apply(build.hero.level_up)
	build.set_level_vfx(r.vfx_bonus(level))
	if r.top_stage_level > 0 and level >= r.top_stage_level:
		SkillGrowthData.top_open = true


func _on_child(n: Node) -> void:
	if n is Projectile:
		n.set_meta(&"dps_src", _src)  # 투사체는 낸 쪽 이름을 단다


## 이번 프레임 기술 진행의 이름: 돌고 있는 첫 진행의 슬롯 → 마지막으로 시작한 그 슬롯 기술 id (없으면 평타).
func _runs_src(caster: SkillCaster) -> String:
	for r in caster.runs.list:
		return String(_slot_def.get(int(r[0]), "slot%d" % int(r[0])))
	return "평타"


## 대장 바로와 같은 길 (BossRush.grow + RunLevels 경지 오름): 표의 경지·패를 입힌다. 보통 난이도.
func _grow(p: Player, caster: SkillCaster, atk: AutoAttack, row: Dictionary) -> RunBuild:
	SynergyState.level = 0
	SkillGrowthData.mode = 0
	SkillGrowthData.top_open = false
	var build := RunBuild.new()
	build.begin(p, caster, atk)
	var progress := RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	progress.leveled_up.connect(_on_grow_level.bind(progress, build))
	BossRush.grow(progress, build, row)
	return build


## [허수아비 초당 피해, 떼 초당 처치, 떼 초당 피해, 허수아비 출처별 피해, 떼 출처별 피해]. row가 있으면 그 경지·패를 입고.
func _measure(hero: HeroData, row: Dictionary = {}) -> Array:
	BossSim.reset_globals()
	await get_tree().physics_frame
	FightRng.seed_run(5)
	_t = 0.0
	EnemyAttack.clock = func() -> float: return _t
	DashStyleRunner.clock = func() -> float: return _t
	var kept := {}
	for c in get_children():
		kept[c] = true
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(p)
	p.set_physics_process(false)
	p.grant_invulnerability(1000.0)
	var atk := AutoAttack.new()
	atk.name = "AutoAttack"
	atk.player = p
	atk.data = hero.attack
	atk.projectile_scene = PROJECTILE_SCENE
	atk.projectile_parent = self
	p.add_child(atk)
	atk.set_physics_process(false)
	var list: Array = []
	var caster := SkillCaster.new()
	caster.player = p
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return list
	add_child(caster)
	caster.set_physics_process(false)
	_slot_def = {}
	caster.skill_started.connect(_on_skill)
	var build: RunBuild = _grow(p, caster, atk, row) if not row.is_empty() else null
	if not child_entered_tree.is_connected(_on_child):
		child_entered_tree.connect(_on_child)
	var soldier := ResourceLoader.load(SOLDIER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	var dummy := soldier.duplicate() as EnemyData
	dummy.max_hp = 1000000
	dummy.move_speed = 0.0
	dummy.attack = null
	dummy.knockback_scale = 0.0
	# 한 놈
	var d := _enemy(dummy, p, Vector2(0, -90), 1)
	list.append(d)  # 같은 배열을 고친다: enemy_source 람다는 만들 때의 list를 잡아 다시 넣으면 기술이 빈 목록을 봤다 (12-22 전 재기는 기술 피해 0)
	_tally = {}
	_dbg = {}
	_loop(p, atk, caster, list, func() -> void: pass)
	var dps := float(d.health.max - d.health.current) / TIME
	var share_single := _tally.duplicate()
	print("[hero-dps2-dbg] %s hits_needed=%d tap=%s %s" % [hero.id, caster.kit.combo_hits if caster.kit else -1,
		caster.kit.tap.id if caster.kit and caster.kit.tap else &"none", str(_dbg)])
	_tally = {}
	d.free()
	# 떼
	var n := [1]
	var kills := [0]
	list.clear()
	for i in 6:
		list.append(_enemy(soldier, p, Vector2.from_angle(TAU * i / 6.0) * RING, n[0] + i))
	n[0] += 6
	var refill := func() -> void:
		for i in list.size():
			var e: Enemy = list[i]
			if not is_instance_valid(e) or e.health.is_dead():
				kills[0] += 1
				if is_instance_valid(e):
					e.free()
				n[0] += 1
				list[i] = _enemy(soldier, p, p.global_position + Vector2.from_angle(TAU * n[0] / 6.37) * RING, n[0])
	_t = 0.0
	_loop(p, atk, caster, list, refill)
	var kps: float = kills[0] / TIME
	var share_pack := _tally.duplicate()
	var pack_dps := 0.0
	for k in share_pack:
		pack_dps += float(share_pack[k]) / TIME
	child_entered_tree.disconnect(_on_child)
	build = null
	for c in get_children():
		if not kept.has(c):
			c.free()
	BossSim.reset_globals()
	return [dps, kps, pack_dps, share_single, share_pack]


func _loop(p: Player, atk: AutoAttack, caster: SkillCaster, list: Array, refill: Callable) -> void:
	var t0 := _t
	var tap_t := 0.0
	while _t - t0 < TIME:
		_t += DT
		Engine.time_scale = 1.0
		_src = "몸"
		p._physics_process(DT)
		_src = _runs_src(caster)
		caster.tick(DT, _t)
		tap_t -= DT
		if tap_t <= 0.0:
			tap_t = TAP_GAP
			_src = "평타"
			if caster.combo_tap() == SkillCaster.Slot.TAP:
				_dbg["fin"] = int(_dbg.get("fin", 0)) + 1
			_dbg["streak"] = maxi(int(_dbg.get("streak", 0)), caster.combo.streak)
			_dbg["ok"] = int(_dbg.get("ok", 0)) + (1 if TapChain.finisher_ok(caster) else 0)
		_src = "평타"
		atk.tick(DT, list)
		for c in get_children():
			if c is Projectile and not c.is_queued_for_deletion():
				var pr := c as Projectile
				_src = String(pr.get_meta(&"dps_src", "투사체"))
				pr._physics_process(DT)
				if pr.is_queued_for_deletion() or pr.ignore_collisions:
					continue
				for e in list:
					if is_instance_valid(e) and not e.health.is_dead() and not pr.has_meta(&"hit_%d" % e.get_instance_id()) \
							and pr.hit_reach(e.global_position) <= BossSim.HURT_R:
						pr.set_meta(&"hit_%d" % e.get_instance_id(), true)
						pr._on_area_entered(e.get_node("HurtBox2D"))
						if pr.ignore_collisions:
							break
		_src = "적 차례"
		for e in list:
			if is_instance_valid(e) and not e.health.is_dead():
				e._physics_process(DT)
		refill.call()


func test_hero_firepower_report() -> void:
	var out := {}
	for id in HEROES:
		var r: Array = await _measure(_hero(id))
		out[id] = r
		print("[hero-dps] %s: single %.1f dmg/s, pack %.2f kills/s" % [id, r[0], r[1]])
		_print2(id, "bare", r)
	var yi: Array = out["yi_sun_sin"]
	for id in HEROES:
		var r: Array = out[id]
		print("[hero-dps] %s vs 순신: single x%.2f, pack x%.2f" % [id, r[0] / maxf(yi[0], 0.01), r[1] / maxf(yi[1], 0.01)])
	assert_int(out.size()).is_equal(HEROES.size())


## 성장한 영웅 화력 (보고용, HH_GROWN=1일 때만): 자기 무대를 성장과 함께 돌아 대장이 나오는 순간의 사본(GrownHeroes)으로
## 같은 30초 재기. 씨앗 셋의 평균과 순신 대비 배율.
func test_grown_firepower_report() -> void:
	if OS.get_environment("HH_GROWN") != "1":
		assert_bool(true).is_true()
		return
	var out := {}
	for id in HEROES:
		var sum := [0.0, 0.0]
		for s in [11, 23, 37]:
			var g: Array = await GrownHeroes.take(self, id, s, GrownHeroes.At.BOSS)
			var r: Array = await _measure(g[0])
			print("[hero-dps-grown] %s seed %d level %d: single %.1f dmg/s, pack %.2f kills/s" % [id, s, g[1], r[0], r[1]])
			sum[0] += r[0] / 3.0
			sum[1] += r[1] / 3.0
		out[id] = sum
	var yi: Array = out["yi_sun_sin"]
	for id in HEROES:
		var r: Array = out[id]
		print("[hero-dps-grown] %s mean: single %.1f (x%.2f), pack %.2f (x%.2f)" % [id, r[0], r[0] / maxf(yi[0], 0.01), r[1], r[1] / maxf(yi[1], 0.01)])
	assert_int(out.size()).is_equal(HEROES.size())


## 출처별 몫 (%): {이름: 몫}, 큰 것부터.
static func _share(t: Dictionary) -> String:
	var total := 0.0
	for k in t:
		total += float(t[k])
	var keys := t.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return float(t[a]) > float(t[b]))
	var parts: PackedStringArray = []
	for k in keys:
		if float(t[k]) > 0.0:
			parts.append("%s:%.1f" % [k, 100.0 * float(t[k]) / maxf(total, 1.0)])
	return "{" + ", ".join(parts) + "}"


func _print2(id: String, state: String, r: Array) -> void:
	print("[hero-dps2] hero=%s state=%s mode=single dps=%.1f share=%s" % [id, state, r[0], _share(r[3])])
	print("[hero-dps2] hero=%s state=%s mode=pack dps=%.1f kills=%.2f share=%s" % [id, state, r[2], r[1], _share(r[4])])


## 대장 바로 표대로 자란 영웅 (자기 세 장의 우두머리 나오는 순간 평균 경지·패, 보통): 장마다 재고 셋의 평균.
func test_hero_dps2_grown_report() -> void:
	var t := BossRush.table()
	var out := {}
	for id: String in HEROES:
		var mean := [0.0, 0.0, 0.0, {}, {}]
		var stages: Array = OWN_STAGES[id]
		for st: String in stages:
			var row := t.row(StringName(id), StringName(st))
			assert_bool(row.is_empty()).override_failure_message("%s/%s" % [id, st]).is_false()
			var r: Array = await _measure(_hero(id), row)
			print("[hero-dps2-stage] hero=%s stage=%s level=%d single=%.1f pack_dps=%.1f kills=%.2f" % [id, st, int(row.get("level", 1)), r[0], r[2], r[1]])
			for i in 3:
				mean[i] += float(r[i]) / stages.size()
			for i in [3, 4]:
				for k in r[i]:
					mean[i][k] = float(mean[i].get(k, 0.0)) + float(r[i][k])
		out[id] = mean
		_print2(id, "grown", mean)
	var yi: Array = out["yi_sun_sin"]
	for id: String in HEROES:
		var r: Array = out[id]
		print("[hero-dps2] hero=%s state=grown vs_yi single=x%.2f pack_dps=x%.2f kills=x%.2f" % [id, r[0] / maxf(yi[0], 0.01), r[2] / maxf(yi[2], 0.01), r[1] / maxf(yi[1], 0.01)])
	assert_int(out.size()).is_equal(HEROES.size())
