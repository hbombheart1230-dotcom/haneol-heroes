class_name FixedGiant
extends RefCounted
## 고정 거대형 우두머리 진행 (FixedGiantData, BossStaging이 붙이고 매 물리 틱 tick).
##   조류: 영웅에게 늘 current_speed로 미는 힘 (Player 메타 CURRENT, PlayerMove가 걷기에 더함 — 내닫기는 조류를 끊고 지나감).
##   물때: 큰 박자(BossBigBeat)가 시작될 때마다 조류가 뒤집힌다.
##   뱃전: open_after 공격을 친 뒤 open_time초 동안만 제대로 맞는다 (EnemyDamage.update_mult가 mult를 곱함), 몸이 내려앉는다.

const META := &"fixed_giant"
const QUICK := 0.1
## 영웅에게 거는 조류 (Vector2, px/초).
const CURRENT := &"arena_current"
## 우두머리에 쌓는 횟수 (시험·시뮬 기록): 뱃전이 낮아진 수.
const OPENS := &"giant_opens"

## 끼운 공격이 닿지 않은 채 흐른 시간 (_repick).
var _far_left: float = 0.0
var _off_left: float = 0.0  # 화면 밖이라 못 치는 수를 끼운 채 지난 초
var quick := false  # 끊긴 바람 뒤 (BossFarWind): 다음 예고까지는 QUICK초 만에 바꾼다
var data: FixedGiantData
var boss: Enemy
var spawner: EnemySpawner
var dir: Vector2 = Vector2.RIGHT
## 뱃전이 낮아진 채 남은 시간 (초).
var open_left: float = 0.0
## 내려앉은 정도 0~1 (그림).
var sink_k: float = 0.0
var _last_since: float = -1.0
## 부위 파괴 (GiantPart): 팔에 쌓인 피해·부서졌나.
var part_dmg: float = 0.0
var part_broken: bool = false
var _beat_was_on: bool = false
## 움직이는 거인: 지난 틱에 깡충 뛰는 중이었나 (내려앉는 순간을 잡는다).
var _was_hopping: bool = false


static func attach(e: Enemy, sp: EnemySpawner, d: FixedGiantData) -> FixedGiant:
	if e == null or d == null:
		return null
	var g := FixedGiant.new()
	g.data = d
	g.boss = e
	g.spawner = sp
	g.dir = d.current_dir.normalized() if d.current_dir != Vector2.ZERO else Vector2.RIGHT
	e.set_meta(META, g)
	GiantDeck.attach(g)  # 뱃전 그림 (자료에 그림이 있을 때만)
	return g


static func of(e: Enemy) -> FixedGiant:
	if e == null or not is_instance_valid(e) or not e.has_meta(META):
		return null
	return e.get_meta(META) as FixedGiant


## 받는 피해 배율 (고정 거대형이 아니면 1).
static func mult(e: Enemy) -> float:
	var g := of(e)
	if g == null or g.open_left > 0.0:
		return 1.0
	return g.data.closed_mult


## 몸이 내려앉는 깊이 (px, 그림만 — EnemySprite).
static func sink(e: Enemy) -> float:
	var g := of(e)
	return g.data.sink_px * g.sink_k if g else 0.0


## 영웅에게 걸린 조류 (PlayerMove가 걷기에 더함).
static func drift(p: Node) -> Vector2:
	return p.get_meta(CURRENT, Vector2.ZERO) if p else Vector2.ZERO


func is_open() -> bool:
	return open_left > 0.0


## count: 거짓이면 OPENS 기록에 세지 않음 (보스 틀 셈·그로기 동안 여는 것, 화포로 연 횟수만 셈).
func open(seconds: float, count: bool = true) -> void:
	if open_left <= 0.0 and count:
		boss.set_meta(OPENS, int(boss.get_meta(OPENS, 0)) + 1)
	open_left = maxf(open_left, seconds)


func tick(delta: float) -> void:
	var p := MetaRef.valid(spawner.target if spawner else null) as Node
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead() \
			or (spawner and spawner.finale_playing()):
		stop()
		return
	var beat_on := BossBigBeat.started(boss)
	if beat_on and not _beat_was_on and data.flip_on_beat:
		dir = -dir  # 물때가 바뀜
	_beat_was_on = beat_on
	if p:
		p.set_meta(CURRENT, dir * data.current_speed)
	var a := boss.attack
	if a and a.data and a.since_strike() < _last_since and data.open_after.has(String(a.data.resource_name)):
		open(data.open_time)
	_last_since = a.since_strike() if a else INF
	open_left = maxf(open_left - delta, 0.0)
	if BossFrame.of(boss) and (BossBreakCheck.checking(boss) or BossBreak.broken(boss)):  # 보스 틀 셈·그로기 동안 뱃전을 연다 (12-13 공용 고침 1:
		open(delta, false)  # 다음 틱까지 (닫힌 뱃전 배율이 틀 갑옷에 겹쳐 셈 막대가 30%만 차고, 셈을 이기면 화포가 안 쳐 뱃전이 안 열리던 것)
	var want := 1.0 if open_left > 0.0 else 0.0
	sink_k = move_toward(sink_k, want, delta / maxf(data.sink_time, 0.01))
	EnemyDamage.update_mult(boss)
	GiantPart.tick(self)
	_repick(a, p, delta)
	var hop := boss.brain != null and boss.brain.is_hopping()
	if _was_hopping and not hop:
		_hop_landed()
	_was_hopping = hop


## 깡충 뛰기 착지 '쿵' (FixedGiantData.hop_land_*, 그림·흔들림·소리 — 피해 없음) + 발밑 장판 (hop_land_patch, 시뮬에서도).
func _hop_landed() -> void:
	if data.hop_land_patch and boss.get_parent():
		GroundPatch.lay(boss.get_parent(), data.hop_land_patch, boss.global_position, MetaRef.valid(spawner.target if spawner else null) as Player, self)  # 주인 = 거인 자료 (침·혀 장판 상한과 따로)
	if GameTime.clock.is_valid():
		return
	if data.hop_land_vfx:
		var fx: EnemyFxSet = boss.data.attack_fx if boss.data else null  # 원소 새로면 원소 그림으로 바꿔 붓으로 그어짐
		Feedback.vfx_burst(BossBrush.adopt(BossElementFx.swap_any(fx, data.hop_land_vfx), fx), boss.global_position, Vector2.UP)
	if data.hop_land_shake > 0.0:
		Feedback.shake(data.hop_land_shake)
	if data.hop_land_sfx != &"" and Feedback.instance:
		Feedback.instance.play(data.hop_land_sfx, 0.1)


## 움직이지 못하니, 끼운 공격이 닿지 않는 채 repick_after초가 지나면 지금 거리로 다시 고른다
## (가까울 때 고른 부채 휘두르기를 멀리 물러난 영웅 앞에서 마냥 기다리던 것 — 사임당 씨앗 11 9~18초, 18.9).
func _repick(a: EnemyAttack, p: Node, delta: float) -> void:
	if data.repick_after <= 0.0 or a == null or a.data == null or not (p is Node2D):  # 0 이하 = 끔 (19.0 Codex)
		_far_left = 0.0
		return
	var dist := boss.global_position.distance_to((p as Node2D).global_position)
	_take_offscreen(a, dist, delta)
	var far := a.state == EnemyAttack.State.READY and not a.has_meta(BossBigBeat.LOCK) and not a.patterns.is_empty() 		and dist > a.data.trigger_range and (a.is_chaining() or _reach(a) >= dist)  # 닿는 패턴이 하나라도 있을 때만 (모두 밖이면 다시 골라도 같아 되풀이하지 않음). 이어치기는 다 밖이어도 버린다: 쥐고 있으면 끌어오는 바람(BossFarWind)까지 막혀 10초를 섰다 (12-26)
	_far_left = (_far_left + delta) if far else 0.0
	if _far_left >= data.repick_after:
		_far_left = 0.0
		a._next_pattern(dist, false)
		if dist > a.data.trigger_range:
			_take_reaching(a, dist)


## 닿지만 화면 밖이라 시작 못 하는 수(갈고리 850px, 세로 화면 반 587px)를 끼운 채 repick_after초: 화면 밖에서도 되는 수(화포)로 바꾼다.
## 안 바꾸면 영웅이 돌아올 때까지 서 있었다 (12-25 재기: 어려움 멍한 가장 긴 시간 가운데 값 4.2초, 거의 다 갈고리).
## 이어치기도 같다: '꺾인 물살' 둘째 타(820px)는 거리 안이라 위의 '안 닿음'에 안 걸리고 화면 밖이라 못 쳐서 끝이 없었다 (32 통합 검토).
func _take_offscreen(a: EnemyAttack, dist: float, delta: float) -> void:
	quick = quick and a.state == EnemyAttack.State.READY
	var s := BossStaging.of(boss)
	var stuck := s != null and s.feel.onscreen_margin >= 0.0 and a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 and not boss.is_stunned() \
		and not a.has_meta(BossBigBeat.LOCK) and not s.offscreen_ok(a.data) and not s.on_screen(boss.global_position)
	_off_left = (_off_left + delta) if stuck else 0.0
	if _off_left < (QUICK if quick else data.repick_after):
		return
	_off_left = 0.0
	if a.is_chaining():  # 이어치기는 버리고 보통 고르기로 (쥐고 있으면 바람도 필살도 못 연다). 고른 것이 또 화면 밖에서 안 되면 아래에서 바로 바꾼다
		a._next_pattern(dist, false)
		if s.offscreen_ok(a.data):
			return
	for d: EnemyAttackData in a.patterns:
		if s.offscreen_ok(d) and dist <= d.trigger_range and dist >= d.min_range:
			if not AttackSwap.to(a, d):
				AttackSwap.basic(a, d)  # 바로 전도 화포였다: 그것밖에 없으니 한 번 더
			return


## 다시 골라도 닿지 않을 때: 닿는 다른 수를 다시 쓰기 기다림(reuse_after)을 넘어 바로 쓴다. 걷는 대장은 닿지 않는 수를 골라도 다가가지만 거인은 못 간다 —
## 영웅이 뱃칼(260px) 바로 밖에 서면 화포는 방금 친 종류, 갈고리는 기다림이라 뱃칼만 다시 골라 갈고리가 풀릴 때까지 5~6초 서 있었다 (진짜 판, 12-25).
## 같은 종류 연달아 금지가 먼저, 그것밖에 없으면 같은 종류라도.
static func _take_reaching(a: EnemyAttack, dist: float) -> void:
	var ok: Array = a.patterns.filter(func(d: EnemyAttackData) -> bool: return dist <= d.trigger_range and dist >= d.min_range)
	for d: EnemyAttackData in ok:
		if AttackSwap.to(a, d):
			return
	if not ok.is_empty():
		AttackSwap.basic(a, ok[0])


static func _reach(a: EnemyAttack) -> float:
	var r := 0.0
	for x in a.patterns:
		var d := x as EnemyAttackData
		if d:
			r = maxf(r, d.trigger_range)
	return r

## 우두머리가 쓰러지거나 연출이 시작되면 조류를 거둔다.
func stop() -> void:
	var p := MetaRef.valid(spawner.target if spawner else null) as Node
	if p and p.has_meta(CURRENT):
		p.remove_meta(CURRENT)
	open_left = 0.0
