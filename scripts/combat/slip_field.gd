class_name SlipField
extends Node2D
## 디버프 WET 미끄러운 바닥 (구루시마 물벼락 12-23): 공격 띠 자리가 젖어 남는다. 밟으면 느려지지 않고, 방향을 바꾸거나 서려 해도 걷던 쪽으로
## 밀려 나간다 (HeroHinder.slip). 내닫는 동안과 다른 디버프에 걸린 동안은 아무 일 없음.
## 그림: 물살이 띠를 한 번 훑고 지나간 뒤 번들거리는 얇은 먹물 획들이 천천히 흐르다 마른다.

const HOLD := 0.06
const SWEEP := 0.22  ## 물살이 띠를 훑는 시간
const DRY := 0.7
const DEEP := Color(0.07, 0.13, 0.17)
const SHINE := Color(0.72, 0.84, 0.88)

var data: BossDebuffData
var player: Player
var boss: Enemy
var dir := Vector2.DOWN
var length := 480.0
var width := 150.0
var left := 3.0
var slip := 0.32
var _t := 0.0
var _told := false
var _brush := BrushRibbons.new()


static func lay(e: Enemy, b: BossDebuffData, from: Vector2, aim: Vector2, long: float, wide: float) -> SlipField:
	var host := e.get_parent()
	if host == null:
		return null
	var f: SlipField = (PowderSmoke.new() if b.dash_clear_px > 0.0 else Whiteout.new()) if b.kind == BossDebuffData.Kind.BLIND else VenomGrass.new() if b.kind == BossDebuffData.Kind.GRASS else HoneyPool.new() if b.kind == BossDebuffData.Kind.STICKY else SlipField.new() if b.spread_width <= 0.0 else IceSheet.new() if b.round_floor else WetDeck.new()
	f.boss = e
	f.data = b
	f.player = MetaRef.valid(e.target) as Player
	f.dir = aim.normalized() if aim.length_squared() > 0.01 else Vector2.DOWN
	f.length = long
	f.width = wide
	f.left = BossDebuffData.at(b.seconds, e.difficulty_mode)
	f.slip = BossDebuffData.at(b.slip, e.difficulty_mode)
	host.add_child(f)
	host.move_child(f, 0)  # 몸 아래
	f.global_position = from
	var sp := host as EnemySpawner
	f.settle(sp.walk_area if sp else PackedVector2Array())
	if b.kind != BossDebuffData.Kind.GRASS and not GameTime.clock.is_valid():
		SoundSlots.play_key(SoundSlots.FLOOR_SNOW if b.kind == BossDebuffData.Kind.BLIND else SoundSlots.FLOOR_WET)
	return f


## 놓인 뒤 한 번 (넓은 바닥들이 제 모양을 정한다).
func settle(_area: PackedVector2Array) -> void:
	pass


func covers(at: Vector2) -> bool:
	var off := at - global_position
	var along := off.dot(dir)
	return along >= 0.0 and along <= length and absf(off.dot(dir.orthogonal())) <= width * 0.5


func _physics_process(delta: float) -> void:
	_t += delta
	left -= delta
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead() or BossBigBeat.active(boss):  # 대장이 쓰러졌거나 필살이 시작됨: 곧 마른다 (필살과 안 겹침)
		left = minf(left, DRY * 0.5)
	if left <= 0.0:
		queue_free()
		return
	if is_instance_valid(player) and not player.is_dead() and not player.is_dashing() and not BossDebuff.held(player):
		_touch(delta)
	_look()


## 내닫지도 붙들리지도 않은 영웅에게 하는 일: 밟았으면 미끄러진다.
func _touch(_delta: float) -> void:
	if not covers(player.global_position):
		return
	player.hinder.slip(HOLD, slip)
	if not _told and is_instance_valid(boss):  # 처음 밟은 순간 벗어나는 법 한마디
		_told = true
		BossDebuff.say(boss, data, 1.0)


## 지금 영웅이 이 바닥에 걸려 있나 (다른 큰 수·부하가 기다린다, BossDebuff.busy).
func holds() -> bool:
	return is_instance_valid(player) and player.hinder.slipping()


## 틀마다 겉모습 (넓은 바닥은 셰이더 값만 — WetDeck).
func _look() -> void:
	queue_redraw()


func _draw() -> void:
	_brush.clear()
	var front := clampf(_t / SWEEP, 0.0, 1.0)
	var dry := clampf(left / DRY, 0.0, 1.0)
	var side := dir.orthogonal()
	var lanes := maxi(roundi(width / 34.0), 3)
	for i in lanes:
		var y := (i + 0.5) / lanes - 0.5
		var a := 0.06 * absf(sin(i * 2.4))
		var z := 1.0 - 0.1 * absf(cos(i * 1.7))
		_lane(side * width * y * 0.94, a, z * front, width / lanes * 1.75, Color(DEEP, 0.5 * dry), i)
		var at := fposmod(_t * 0.16 + i * 0.37, 1.0)  # 번들거림: 줄마다 짧은 빛이 흐름
		_lane(side * width * (y * 0.94 + 0.03), at, minf(at + 0.2, front), 7.0, Color(SHINE, 0.6 * dry), i)
	if front < 1.0 or _t < SWEEP + 0.18:  # 앞머리 물살
		var k := 1.0 - clampf((_t - SWEEP) / 0.18, 0.0, 1.0)
		for i in lanes:
			_lane(side * width * ((i + 0.5) / lanes - 0.5), maxf(front - 0.3, 0.0), front, width / lanes * 1.3, Color(SHINE, 0.85 * k), i)
	_brush.flush(self)


## 띠를 따라 a~b(0~1) 구간 붓 획 하나 (살짝 물결짐, 두 끝은 가늘게).
func _lane(off: Vector2, a: float, b: float, w: float, color: Color, n: int) -> void:
	if b - a < 0.02:
		return
	var pts := PackedVector2Array()
	var wide := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in 9:
		var u := i / 8.0
		var s := lerpf(a, b, u)
		pts.append(off + dir * length * s + dir.orthogonal() * 5.0 * sin(s * 9.0 + n * 2.0 + _t * 1.3))
		wide.append(w * smoothstep(0.0, 0.18, u) * smoothstep(0.0, 0.18, 1.0 - u))
		cols.append(color)
	_brush.ribbon(pts, wide, cols, n * 71.0)
