extends GdUnitTestSuite
## B5 강화 패 짝 (한산·순신): 노도 마무리(반격 → 3초 안 해룡참이 한 번 더 휘감음), 짝 상대 뽑기 가중치,
## 패 고르기의 "짝: …" (이 패를 고르면 맞는 짝), 짝이 맞은 순간 위쪽 띠 차례.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const WET := preload("res://data/upgrades/synergies/yi_sun_sin_wet.tres")
const SURGE := preload("res://data/upgrades/synergies/yi_sun_sin_surge.tres")
const DT := 1.0 / 60.0

var player: Player


func before_test() -> void:
	SynergyState.level = 1  # 어려움 판으로 (짝패는 SynergyDef.min_level부터, 지금 데이터는 보통부터)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2.ZERO


func after_test() -> void:
	SynergyState.reset()
	SynergyState.level = 0
	SkillHitStop.reset()
	GameTime.reset()


func _enemy(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = 99999
	e.health.current = 99999
	e.global_position = pos
	return e


func _ctx(d: SkillDef, enemies: Array) -> SkillContext:
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.skill = d
	ctx.enemy_source = func() -> Array: return enemies
	return ctx


func test_echo_window_expires_and_needs_pair() -> void:
	var tap: SkillDef = YI.kit.tap
	SynergyState.on_cast(_ctx(YI.kit.counter, []), 0.0)  # 짝이 없으면 아무 일 없음
	assert_object(SynergyState.on_cast(_ctx(tap, []), 0.0)).is_null()
	SynergyState.refresh(YI.upgrade_pool, {&"counter_power": 1, &"haeryong_deep": 1})
	SynergyState.on_cast(_ctx(YI.kit.counter, []), 0.0)
	var e := SURGE.effect as SynergyEcho
	player.set_meta(e._key(), SynergyMark.now() - 0.01)  # 창이 지났다
	assert_object(SynergyState.on_cast(_ctx(tap, []), 0.0)).is_null()


## Codex a7f168cb: "짝: …" 줄은 패 폭 안에 들어간다 (가장 긴 짝 이름도).
func test_pair_line_fits_card_width() -> void:
	var cards := UpgradeCards.new()
	add_child(auto_free(cards))
	for hero in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for syn: SynergyDef in (load("res://data/heroes/%s.tres" % hero) as HeroData).upgrade_pool.synergies:
			var line := "짝: " + syn.title
			var px := cards.fit_px(line, cards.card_size.x, cards.desc_px)
			assert_float(UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x).is_less_equal(cards.card_size.x - 8.0)
			assert_int(px).is_greater_equal(18)
