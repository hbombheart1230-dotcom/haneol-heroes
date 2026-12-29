class_name ChainSnareFx
extends Node2D
## 정예·중장의 올가미·갈고리 끌기 (37): 쇠 = 전장의 쇠사슬 (EliteBrushData.chain), 밧줄·덩굴 = 기술의 bind_look.
## 옛 사슬 그림은 띠에 눌려 불빛 번개로 보였다.
## 맞기 OUT초 전에 손에서 던진다. 띠 안의 영웅에게는 맞는 틀에 꼭 닿고, 띠가 비었으면 판정 끝까지 날아간다 → 걸리면 묶인 동안 영웅까지 팽팽 → 풀리면 늘어짐, 내닫기로 풀면 튕겨 끊김, 빗나가면 거둔다.
## 고리·그늘은 구루시마 사슬과 같은 ChainLinks (고리 크기 그대로, 길면 고리 수가 는다). 판정·묶기는 읽기만.

const META := &"chain_snare"
const SHADOW := Color(0.0, 0.0, 0.02)
const HAND := 72.0  ## 손 높이 (ChainLashFx와 같음)
const BITE := Vector2(20.0, 38.0)  ## 갈고리가 무는 자리 (발에서 옆·위): 적 쪽 어깨 옆 — 사슬이 얼굴 한가운데를 안 지나게
const OUT := 0.1
const REACH := 0.05  ## 빗나간 줄이 판정 끝까지 마저 날아가는 시간
const TURN := 6000.0  ## 날아가는 줄 끝이 영웅을 따라 옮겨 가는 빠르기 (px/초)
const BACK := 0.18
const DROP := 0.32

enum Phase { WAIT, FLY, REACHING, HOLD, BACK_IN, GONE }

var phase := Phase.WAIT
var _boss: WeakRef
var _hero: WeakRef
var _d: EnemyAttackData
var _serial := 0
var _t := 0.0
var _links: ChainLinks
var _look: ChainLinksData
var _from := Vector2.ZERO
var _tip := Vector2.ZERO
var _end := Vector2.ZERO
var _out := Vector2.ZERO  # 빗나간 틀의 줄 끝
var _alpha := 1.0
var _side := 1.0  # 무는 쪽 (걸린 틀에 정하고 안 바꾼다)


## 예고 시작 (EliteBrush.windup): 이 기술이 쇠사슬이면 걸어 둔다 (던질 때까지 안 보인다).
static func arm(e: Enemy) -> ChainSnareFx:
	var d := e.attack.data if e.attack else null
	var b := EliteBrush.of(e)
	if not EliteBrush.chains(b, d) or e.get_parent() == null:
		return null
	var v := ChainSnareFx.new()
	v._boss = weakref(e)
	v._d = d
	v._serial = e.attack.windup_serial
	v.z_index = 7  # 몸 위 (BossChainView와 같은 층)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 그늘은 몸 뒤 바닥에
	v.global_position = Vector2.ZERO
	v._look = d.bind_look if d.bind_look else b.chain
	v._links = ChainLinks.make(v, v._look, Color(SHADOW, v._look.shadow_alpha), Vector2(0, HAND * 0.6), true)
	e.set_meta(META, v)
	return v


## 치는 순간 (EliteBrush.strike): 쇠사슬 기술이면 true (다른 그림은 안 그린다).
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	if not EliteBrush.chains(EliteBrush.of(e), d):
		return false
	var v := MetaRef.live(e, META) as ChainSnareFx
	if v == null or v._serial != e.attack.windup_serial or v.phase > Phase.FLY:
		v = arm(e)
	if v:
		v._land(e, MetaRef.valid(e.target) as Player if e.attack.last_hit else null)
	return true


## 지금 치면 줄 끝이 닿을 자리: 판정 안에 선 영웅이면 무는 자리, 아니면 판정의 끝.
static func reach(e: Enemy, d: EnemyAttackData) -> Vector2:
	var p := MetaRef.valid(e.target) as Player
	if p and not p.is_dead() and not p.is_dashing() and e.attack.contains(p.global_position):
		return bite(p.global_position, side_of(e.global_position, p.global_position))
	return (e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position) + e.attack.aim_dir * d.length


static func side_of(from: Vector2, hero: Vector2) -> float:
	return -1.0 if from.x < hero.x else 1.0


func _see(e: Enemy, step: float = INF) -> void:
	_from = e.global_position - Vector2(0, HAND)
	if phase <= Phase.FLY:
		_end = _end.move_toward(reach(e, _d), step) if phase == Phase.FLY else reach(e, _d)


func _throw() -> void:
	phase = Phase.FLY
	_t = 0.0
	_links.begin_fly(_from, _end)


func _land(e: Enemy, p: Player) -> void:
	if phase == Phase.WAIT:
		_see(e)
		_throw()
		_tip = _from
	_hero = weakref(p) if p else null
	_t = 0.0
	phase = Phase.HOLD if p else Phase.REACHING
	if p:
		_side = side_of(_from, p.global_position)
		_tip = bite(p.global_position, _side)
		_links.begin_bite(_tip)
	else:
		_out = _tip
		_end = (e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position) + e.attack.aim_dir * _d.length


## 갈고리가 무는 자리 (순수).
static func bite(hero: Vector2, side: float) -> Vector2:
	return hero + Vector2(BITE.x * side, -BITE.y)


## 아직 이 사슬에 잡혀 있는 영웅 (없으면 null). 묶기 = CcGuard가 이 적의 묶기를 들고 있는 동안, 끌기 = 끄는 시간.
func held() -> Player:
	var p := MetaRef.valid(_hero.get_ref()) as Player if _hero else null
	var e := _boss.get_ref() as Enemy
	if p == null or e == null or p.is_dead() or p.is_dashing():
		return null
	if _t <= 0.05:  # 맞는 틀: 묶기는 그림 뒤에 걸린다
		return p
	if _d.root_time > 0.0:
		return p if p.cc_guard.rooted_by(e) else null
	return p if _t < _d.pull_time and not p.cc_guard.blocks(e) else null


func _process(delta: float) -> void:
	_t += delta
	var e := _boss.get_ref() as Enemy
	if e and e.attack:
		_see(e, TURN * delta)
	match phase:
		Phase.WAIT, Phase.FLY:
			if e == null or e.attack == null or e.attack.windup_serial != _serial or e.attack.state != EnemyAttack.State.WINDUP:
				if phase == Phase.WAIT:
					queue_free()
				else:
					_let_go(false)
				return
			var left := e.attack.strike_left()
			if phase == Phase.WAIT:
				if left > OUT:
					return
				_throw()
			_tip = _from.lerp(_end, clampf(1.0 - left / OUT, 0.02, 1.0))
		Phase.HOLD:
			var p := held()
			if p:
				_tip = bite(p.global_position, _side)
			else:
				var was := MetaRef.valid(_hero.get_ref()) as Player
				_let_go(was != null and was.is_dashing())
		Phase.REACHING:
			_tip = _out.lerp(_end, clampf(_t / REACH, 0.0, 1.0))
			if _t >= REACH:
				phase = Phase.BACK_IN
				_t = 0.0
		Phase.BACK_IN:
			var k := clampf(_t / BACK, 0.0, 1.0)
			_tip = _end.lerp(_from, k * k)
			if k >= 1.0:
				queue_free()
				return
		Phase.GONE:
			_alpha = 1.0 - clampf(_t / DROP, 0.0, 1.0)
			if _alpha <= 0.0:
				queue_free()
				return
	_links.loop_at = _tip + (Vector2(-BITE.x * _side, -8.0) if phase in [Phase.HOLD, Phase.GONE] else Vector2.ZERO)  # 걸리면 허리에 감긴다
	_links.tick(delta, _from, _tip, _alpha)
	queue_redraw()


## broken = 내닫기로 풀었다: 가운데가 끊겨 튕긴다. 아니면 그 자리에 늘어진다.
func _let_go(broken: bool) -> void:
	phase = Phase.GONE
	_t = 0.0
	_links._aim = _tip
	if broken:
		_links.begin_snap(_from, _from.lerp(_tip, 0.7))
	else:
		_links.begin_left()


## 사슬 끝의 갈고리 (마지막 고리 방향).
func _draw() -> void:
	if phase == Phase.WAIT or _look.hook == null:
		return
	var px := _look.hook_px
	var way := _tip - _from
	draw_set_transform(_tip, way.angle() - PI * 0.5, Vector2.ONE)
	draw_texture_rect(_look.hook, Rect2(-px * 0.5, -px * 0.3, px, px), false, Color(1, 1, 1, _alpha))
