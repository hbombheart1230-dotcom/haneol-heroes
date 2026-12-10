class_name DrawRig
extends RefCounted
## 우두머리 뽑기 기술 시험 받침 (test_boss_draw*): 생성기 + 영웅(gap 아래) + 기술 하나만 쥔 우두머리 사본 (물리는 끔).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")


## [Enemy, Player, EnemySpawner]
static func make(suite: GdUnitTestSuite, boss_path: String, attack_path: String, gap: float) -> Array:
	var sp: EnemySpawner = suite.auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	suite.add_child(sp)
	sp.set_physics_process(false)
	var p: Player = suite.auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	suite.add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, gap)
	sp.target = p
	var d := (load(boss_path) as EnemyData).duplicate() as EnemyData
	d.attack = load(attack_path)
	d.patterns = [d.attack]
	d.phases = []
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	sp.add_child(e)
	e.set_physics_process(false)
	e.target = p
	e.global_position = Vector2.ZERO
	return [e, p, sp]
