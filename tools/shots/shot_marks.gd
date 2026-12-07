class_name ShotMarks
extends RefCounted
## 찍기용 우두머리 예고 (skill_gif HH_GIF_MARKS=1): 영웅 둘레에 BossMark 원 셋과 띠 하나를 깔고 예고 60%에서 멈춰 둔다.
## 주인 적은 멀리(화면 밖) 세워 물리를 꺼서 예고가 끝나지도 터지지도 않는다. 반격이 예고를 가리는지 전후 비교 (counter-18.1).

const SOURCE := "res://data/enemies/heavy.tres"


static func place(spawner: EnemySpawner, player: Player) -> Array[BossMark]:
	var out: Array[BossMark] = []
	var src := spawner.spawn_at(load(SOURCE) as EnemyData, player.global_position + Vector2(0, -900))
	if src == null or src.attack == null:
		return out
	src.set_physics_process(false)
	src.health.max = 99999
	src.health.current = 99999
	src.attack.state = EnemyAttack.State.WINDUP
	src.attack._windup_total = 2.0
	src.attack._timer = 0.8  # 예고 60%
	var circle := BossMarkData.new()
	circle.radius = 110.0
	for off: Vector2 in [Vector2(-150, -170), Vector2(165, -110), Vector2(-20, 200)]:
		out.append(_mark(spawner, src, player, circle, off, Vector2.RIGHT))
	var band := BossMarkData.new()
	band.shape = BossMarkData.Shape.BAND
	band.band_width = 120.0
	band.band_length = 900.0
	out.append(_mark(spawner, src, player, band, Vector2(0, -40), Vector2.RIGHT.rotated(0.5)))
	return out


static func _mark(spawner: EnemySpawner, src: Enemy, player: Player, d: BossMarkData, off: Vector2, dir: Vector2) -> BossMark:
	var m := BossMark.new()
	m.data = d
	m.source = src
	m.player = player
	m.dir = dir
	m._seed = off.x * 0.013 + off.y * 0.007
	spawner.add_child(m)
	spawner.move_child(m, 0)
	m.global_position = player.global_position + off
	return m
