class_name CardsV4Rig
extends GdUnitTestSuite
## 도우미 (시험 없음): 패 v4 광개토·사임당 (메인 12-24): 패마다 '켜면 정말 달라짐'. 넓게·많이는 장마다 늘고, 변형은 실제로 쳐서 견준다.
## 큰 나비는 패·갈래와 상관없이 늘 있는 능력.

const GW := preload("res://data/heroes/gwanggaeto.tres")
const SA := preload("res://data/heroes/shin_saimdang.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const MID := preload("res://data/enemies/waegun_commander.tres")
const BOSS := preload("res://data/enemies/boss_general.tres")
const EDGE := 340.0  ## 화면 끝 (넓게 3장 + 맨 위 단계)

var player: Player
var enemies: Array = []
var ctx: SkillContext
var _top := false
var _mode := -1
var _rules := []
var _caps := []


func before_test() -> void:
	SynergyState.reset()
	enemies = []
	_top = SkillGrowthData.top_open
	_mode = SkillGrowthData.mode
	_caps = [CardFree.on, CardFree.cap_all]
	SkillGrowthData.top_open = false  # 앞 시험이 남긴 판 상태에 흔들리지 않게: 늘 보통 전장과 같은 상태에서 (범위 상한 340 켜짐, StageApply)
	SkillGrowthData.mode = -1
	CardFree.on = false
	CardFree.cap_all = SkillGrowthData.get_default().cap_normal
	var f := UpgradeFormsData.get_default()
	_rules = [f.rules_on, f.lock_on]


func after_test() -> void:
	SkillGrowthData.top_open = _top
	SkillGrowthData.mode = _mode
	CardFree.on = _caps[0]
	CardFree.cap_all = _caps[1]
	var f := UpgradeFormsData.get_default()
	f.rules_on = _rules[0]
	f.lock_on = _rules[1]
	SynergyState.reset()
	for c in get_children():
		if c is DamageZone or c is SummonCritter or c is WaveRake or c is PlumTree:
			c.free()


func _build(hero: HeroData, cards: Dictionary = {}) -> RunBuild:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	add_child(player)
	player.set_physics_process(false)
	var rb := RunBuild.new()
	rb.begin(player, null, null)
	for id: StringName in cards:
		for i in int(cards[id]):
			rb.apply(_card(rb.hero, id))
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e))
	return rb


func _card(h: HeroData, id: StringName) -> UpgradeDef:
	for u: UpgradeDef in h.upgrade_pool.upgrades + h.major_pool.upgrades:
		if u.id == id:
			return u
	fail("패 없음: %s" % id)
	return null


func _foe(at: Vector2, data: EnemyData = HEAVY) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 9999999
	e.health.current = 9999999
	e.set_meta(&"n", 0)
	e.set_meta(&"raw", 0)
	e.health.damaged.connect(func(_e: Node, _t: HealthActionType.Enum, a: int, _i: int, _m: float, _ap: int) -> void:
		e.set_meta(&"n", int(e.get_meta(&"n")) + 1)
		e.set_meta(&"raw", int(e.get_meta(&"raw")) + a))
	enemies.append(e)
	return e


## slot 기술을 한 번 내고 secs초 돌린다. 반환: 모든 적이 맞은 횟수.
func _use(rb: RunBuild, slot: StringName, secs: float, charge: float = 1.0) -> int:
	var d := rb.hero.kit.get(slot) as SkillDef
	ctx.skill = d
	var run := d.cast(ctx, charge)
	for i in ceili(secs * 60.0):
		await get_tree().physics_frame
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	return enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"n")), 0)
