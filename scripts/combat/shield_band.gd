class_name ShieldBand
extends RefCounted
## 방패 무리 하나 (ShieldMarch가 돌린다): 앞에 선 방패들과 뒤에 숨은 졸병·활. 들고 나는 것·흩어짐·풀림만 여기 (걸음은 ShieldMarch, 줄 자리는 ShieldWall).

static var of: Dictionary = {}  # 적 번호 → ShieldBand

var shields: Array[Enemy] = []  # 벽이면 왼쪽부터 (front.orthogonal() 쪽으로)
var men: Array[Enemy] = []
var phase := 0
var since := 0.0
var clock := 0.0  # 앞 방패가 마지막으로 무리를 돌린 시각 (벽이 나아가는 몫)
var watch := 0.0  # 이 무리의 누군가가 마지막으로 움직인 시각 (빠진 틱만 잰다). clock과 나눈 까닭: 앞 방패는 나무 차례로 맨 뒤라, 한 시계면 늘 0초가 흘렀다 (12-30)
var missed := 0.0  # 다른 이는 움직이는데 앞 방패만 멎어 있던 시간 (모두 같이 멎은 동안은 세지 않는다)
var planted := 0
var volley := false  # 세운 뒤 뒤의 활·총이 겨눴다
var flank := -1.0
var off := -1.0  # 앞 방패가 화면 밖으로 나간 시각
var lags := false  # 뒤가 처졌다 (앞 방패가 틱마다 한 번 본다)
## 벽 (ShieldWall): 줄 가운데와 앞쪽, 칸 수와 방패마다의 칸, 틈을 메우기 시작할 시각.
var at := Vector2.ZERO
var front := Vector2.ZERO
var wall := false
var width := 0
var gap := 0.0  # 방패 사이 (그려진 너비로, ShieldWall.cell)
var host: FormationBrain  # 뒤에 숨긴 활·총의 줄 (ShieldScreen)
var trip := false  # 활병 앞으로 자리를 옮기는 중 (방패가 걸어오는 동안 줄 자리는 그대로)
var most := 0  # 줄을 맡은 동안 가장 많았던 방패 수
var broken := 0  # 줄을 맡은 뒤 무너진 방패 수 (새로 온 방패가 지우지 않는다)
var host_at := 0.0  # 다음에 볼 시각
var behind := -1.0  # 영웅이 줄 뒤로 간 시각
var cells: Dictionary = {}  # 적 번호 → 칸
var close_at := INF
var aside := 0.0  # 돌을 비켜 옆으로 옮길 거리 (front.orthogonal() 쪽)
var aside_at := 0.0  # 다음에 볼 시각
var hole := -1.0  # 무너진 칸 (메울 때까지)


static func band_of(e: Enemy) -> ShieldBand:
	return of.get(e.get_instance_id())


static func bound(e: Enemy) -> bool:
	return not of.is_empty() and of.has(e.get_instance_id())


## 어깨를 맞댄 벽인가 (둘 이상이 된 적이 있으면 하나 남아도 벽).
func is_wall() -> bool:
	return wall


## 이 적이 무리의 앞 방패인가 (평타로 안 내려간다, ShieldGrunt.on_hit).
static func leads(e: Enemy) -> bool:
	var b := band_of(e)
	return b != null and b.shields.has(e)


func add(o: Enemy) -> void:
	of[o.get_instance_id()] = self
	if o.formation or o.brain == null:
		return
	GruntSquads.forget(o.brain.id)
	AttackTokens.release(o.brain.id)
	o.brain.on_ring = false


## 이 방패의 칸이 빈다.
func open(e: Enemy, now: float) -> void:
	broken += 1
	hole = float(cells.get(e.get_instance_id(), -1.0))
	close_at = now + ShieldMarch.DATA.close_time


## 방패 하나가 무리에서 빠진다. 그 칸은 비어 있다가 close_time초 뒤 옆 방패들이 메운다.
func lose(s: Variant, now: float) -> void:
	shields.erase(s)
	flank = -1.0
	close_at = now + ShieldMarch.DATA.close_time
	if is_instance_valid(s):
		open(s, now)
		ShieldMarch.lower(s)
		of.erase((s as Enemy).get_instance_id())
		(s as Enemy).set_meta(ShieldMarch.REST, now + ShieldMarch.DATA.broken_rest)


## 뒤에 숨었던 무리가 움찔하며 물러난다 (TroopFlinch와 같은 몸짓·같은 잠금).
func scatter(hero: Vector2, now: float) -> void:
	if host:
		ShieldScreen.split(self, hero, now)
	var d := TroopFlinch.data()
	var was: Array[Enemy] = men.duplicate()
	end(now, ShieldMarch.DATA.broken_rest)
	for o in was:
		if is_instance_valid(o) and not o.health.is_dead() and not o.is_stunned():
			TroopFlinch.flinch(o, hero, now, d)


func leave(o: Variant) -> void:
	men.erase(o)
	if is_instance_valid(o):
		of.erase((o as Enemy).get_instance_id())


func end(now: float, rest: float) -> void:
	for s in shields:
		if is_instance_valid(s):
			ShieldMarch.lower(s)  # 세운 채 풀리면 미끄러지지 않게
			s.set_meta(ShieldMarch.REST, now + rest)
	for id: int in of.keys():
		if of[id] == self:
			of.erase(id)
	men.clear()
	shields.clear()


## 방패병이 쓰러졌다 (TroopFlinch.on_died): 제 틱이 멎으므로 여기서 푼다.
static func fell(e: Enemy) -> void:
	var b := band_of(e)
	if b == null:
		return
	of.erase(e.get_instance_id())
	if not b.shields.has(e):
		b.men.erase(e)
		return
	b.shields.erase(e)
	b.flank = -1.0
	b.open(e, EnemyAttack.now_sec())
	if b.shields.is_empty():
		var p := MetaRef.valid(e.target) as Node2D
		b.scatter(p.global_position if p else e.global_position, EnemyAttack.now_sec())


## 죽지 않고 치워졌다 (Enemy._exit_tree: 멀리 남은 적 치우기·수명). 흩어짐 없이 푼다.
static func gone(e: Enemy) -> void:
	var b := band_of(e)
	if b == null:
		return
	of.erase(e.get_instance_id())
	b.men.erase(e)
	if b.shields.has(e):
		b.shields.erase(e)
		b.flank = -1.0
		b.open(e, EnemyAttack.now_sec())
		if b.shields.is_empty():
			b.end(EnemyAttack.now_sec(), ShieldMarch.DATA.rest)


## 뒤에 숨은 활·총의 줄 (없으면 null).
func line() -> FormationBrain:
	for o in men:
		if is_instance_valid(o) and o.formation and not o.formation.is_over():
			return o.formation
	return null
