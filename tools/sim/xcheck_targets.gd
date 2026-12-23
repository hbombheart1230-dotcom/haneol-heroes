class_name XcheckTargets
extends RefCounted
## 재기(hero_dps_scene) 곁 표적 둘 (12-23 메인 해룡참 표): 졸병 떼(HH_XCHECK_SWARM / 표 모드 swarm 수)와 군기 셋 꺾기(HH_XCHECK_FLAGS=1).
## 둘 다 안 죽는 정지 표적 (체력 100만, 안 움직임, 밀림 없음)이고 군기만 와키 틀(멀리 여럿)처럼 영웅 둘레 560px에 셋, 체력 × 0.6.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER_PATH := "res://data/enemies/waegun_soldier.tres"
const FLAG_PATH := "res://data/enemies/waegun_flag.tres"
const FAR_PX := 560.0
const HP_MULT := 0.6
const STOP_PX := 110.0

var swarm: Array[Enemy] = []
var flags: Array[Enemy] = []
var secs := -1.0


func owns(n: Node) -> bool:
	return swarm.has(n) or flags.has(n)


func _still(src_path: String, hp: int, hero: Player, m: Node, ai_seed: int = 0) -> Enemy:
	var d := (ResourceLoader.load(src_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = hp
	d.move_speed = 0.0
	d.attack = null
	d.knockback_scale = 0.0
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.target = hero
	e.ai_seed = ai_seed
	m.add_child(e)
	return e


## 졸병 n마리를 영웅 앞 부채꼴로 (피해는 모두 spy 몫에 더해진다).
func make_swarm(m: Node, hero: Player, spy: RefCounted, n: int) -> void:
	swarm.clear()
	for i in maxi(n, 0):
		var e := _still(SOLDIER_PATH, 1000000, hero, m)
		var a := deg_to_rad(-90.0 + (float(i) / maxf(n - 1, 1) - 0.5) * 130.0)
		e.global_position = hero.global_position + Vector2.from_angle(a) * (70.0 + float(i % 3) * 55.0)
		spy.watch(e)
		swarm.append(e)


## 군기 셋 (HH_XCHECK_FLAGS=1일 때만): 허수아비는 멀리 치운다.
func flags_setup(m: Node, hero: Player, dummy: Enemy, ai_seed: int) -> void:
	flags.clear()
	secs = -1.0
	if OS.get_environment("HH_XCHECK_FLAGS") != "1":
		return
	dummy.global_position = hero.global_position + Vector2(0, -6000)
	var hp := roundi((load(FLAG_PATH) as EnemyData).max_hp * HP_MULT)
	for i in 3:
		var e := _still(FLAG_PATH, hp, hero, m, ai_seed)
		e.global_position = hero.global_position + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 3.0) * FAR_PX
		flags.append(e)


func alive() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for f in flags:
		if is_instance_valid(f) and not f.health.is_dead():
			out.append(f)
	return out


## 군기 셋이 다 꺾였나 (처음 꺾인 때 초를 적는다).
func done(now_secs: float) -> bool:
	if flags.is_empty():
		return false
	if secs < 0.0 and alive().is_empty():
		secs = now_secs
	return secs >= 0.0


## 겨눌 것: 군기 재기면 가장 가까운 산 군기, 아니면 허수아비.
func aim(hero: Player, dummy: Enemy) -> Enemy:
	var best := dummy
	var bd := INF
	for f in alive():
		var dd := f.global_position.distance_to(hero.global_position)
		if dd < bd:
			bd = dd
			best = f
	return best


func move(hero: Player, dummy: Enemy) -> void:
	var to := aim(hero, dummy).global_position - hero.global_position
	hero.set_move_input(to.normalized() if to.length() > STOP_PX else Vector2.ZERO)


func report(id: String, deck: String, seed_: int) -> void:
	if flags.is_empty():
		return
	var broke := flags.filter(func(f: Enemy) -> bool: return not is_instance_valid(f) or f.health.is_dead()).size()
	print("[xcheck-flags] hero=%s deck=%s seed=%d secs=%.2f broke=%d" % [id, deck, seed_, secs if secs >= 0.0 else 99.0, broke])
