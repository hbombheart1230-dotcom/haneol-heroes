class_name ChainSnareFx
extends Node2D
## 정예·중장의 쇠사슬 올가미·갈고리 끌기 (37, EliteBrushData.chain): 옛 사슬 그림은 띠에 눌려 불빛 번개로 보였다.
## 맞기 OUT초 전에 손에서 던져 맞는 틀에 닿는다 → 걸리면 묶인 동안 영웅까지 팽팽 → 풀리면 늘어짐, 내닫기로 풀면 튕겨 끊김, 빗나가면 거둔다.
## 고리·그늘은 구루시마 사슬과 같은 ChainLinks (고리 크기 그대로, 길면 고리 수가 는다). 판정·묶기는 읽기만.

const META := &"chain_snare"
const HOOK := preload("res://assets/vfx/kur_hook.png")
const HOOK_PX := 46.0
const SHADOW := Color(0.0, 0.0, 0.02)
const HAND := 72.0  ## 손 높이 (ChainLashFx와 같음)
const WAIST := 34.0  ## 갈고리가 무는 높이 (BossChainView와 같음). 사슬은 몸 아래 층이라 얼굴을 안 덮고, 갈고리만 몸 위
const OUT := 0.1
const BACK := 0.18
const DROP := 0.32

enum Phase { WAIT, FLY, HOLD, BACK_IN, GONE }

var phase := Phase.WAIT
var _boss: WeakRef
var _hero: WeakRef
var _d: EnemyAttackData
var _serial := 0
var _t := 0.0
var _links: ChainLinks
var _from := Vector2.ZERO
var _tip := Vector2.ZERO
var _end := Vector2.ZERO
var _alpha := 1.0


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
	v.z_index = 7  # 갈고리: 몸 위 (BossChainView와 같은 층)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 그늘은 몸 뒤 바닥에
	v.global_position = Vector2.ZERO
	v._links = ChainLinks.make(v, b.chain, Color(SHADOW, b.chain.shadow_alpha), Vector2(0, HAND * 0.6), true)
	var under := Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	for n: CanvasItem in [v._links, v._links.get_child(0)]:  # 고리와 그늘 (그늘이 먼저)
		n.z_as_relative = false
		n.z_index = under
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


## 던져 닿는 자리 (순수): 겨눈 자리까지, 판정 띠 안에서.
static func reach(from: Vector2, aim: Vector2, target: Vector2, length: float) -> Vector2:
	return from + aim * clampf((target - from).dot(aim), length * 0.35, length)


func _see(e: Enemy) -> void:
	_from = e.global_position - Vector2(0, HAND)
	if phase <= Phase.FLY:
		var o := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
		_end = reach(o, e.attack.aim_dir, e.attack.target_point, _d.length)


func _throw() -> void:
	phase = Phase.FLY
	_t = 0.0
	_links.begin_fly(_from, _end)


func _land(e: Enemy, p: Player) -> void:
	if phase == Phase.WAIT:
		_see(e)
		_throw()
	_hero = weakref(p) if p else null
	_t = 0.0
	phase = Phase.HOLD if p else Phase.BACK_IN
	_tip = _waist(p) if p else _end
	if p:
		_links.begin_bite(_tip)


static func _waist(p: Player) -> Vector2:
	return p.global_position - Vector2(0, WAIST)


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
		_see(e)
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
				_tip = _waist(p)
			else:
				var was := MetaRef.valid(_hero.get_ref()) as Player
				_let_go(was != null and was.is_dashing())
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
	if phase == Phase.WAIT:
		return
	var way := _tip - _from
	draw_set_transform(_tip, way.angle() - PI * 0.5, Vector2.ONE)
	draw_texture_rect(HOOK, Rect2(-HOOK_PX * 0.5, -HOOK_PX * 0.3, HOOK_PX, HOOK_PX), false, Color(1, 1, 1, _alpha))
