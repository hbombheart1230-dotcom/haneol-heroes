class_name BossChainView
extends Node2D
## 와키 쇠사슬 (12-23, BossDebuff TETHER): 예고 동안 머리 위에서 사슬을 휘돌리다가(갈수록 빠르고 크게) → 치기 THROW초 앞에 손을 떠나 맞는 틀에 영웅에게 걸리고 → 팽팽히 당기고 →
## 내닫기로 끊으면 고리가 튀며 감겨 들어감 / 다 끌면 늘어져 걷힘 / 빗나가면 길게 뻗었다 떨어짐.
## 사슬 몸은 고리 이음(ChainLinks, 구루시마 필살 사슬과 같은 것), 그 밑에 팽팽할수록 곧고 짙은 먹 획 하나.

const LINKS := preload("res://data/fx/kur_chain_links.tres")
const SNAP_CUE := preload("res://data/vfx/flipbook/kur_snap_cue.tres")
const SHADOW := Color(0.0, 0.0, 0.02, 0.45)
const INK := Color(0.05, 0.06, 0.08)
const SPIN_R := Vector2(46.0, 118.0)  ## 돌리는 반지름 처음 → 끝
const SPIN_HZ := Vector2(1.2, 3.4)
const LIFT := 96.0  ## 돌리는 높이 (발에서)
const THROW := 0.09
const FADE := 0.55
const CHEST := Vector2(0, -34)  ## 사슬이 걸리는 자리 (영웅 발에서)

enum Phase { SPIN, THROWN, HOLD, GONE }

var boss: WeakRef
var hero: WeakRef
var phase := Phase.SPIN
var _t := 0.0
var _ang := 0.0
var _links: ChainLinks
var _tip := Vector2.ZERO
var _from := Vector2.ZERO
var _aim := Vector2.ZERO
var _serial := 0
var _leads := false  ## 치기 전에 이미 손을 떠났다 (39: 맞는 틀에 사슬이 아직 손에 있던 것)
var _k := 1.0  ## 굵기 배율 (33)


static func make(e: Enemy) -> BossChainView:
	if e.get_parent() == null:
		return null
	var v := BossChainView.new()
	v.boss = weakref(e)
	v._serial = e.attack.windup_serial
	v.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 그늘은 같은 층에서 몸보다 먼저 = 몸 뒤 (사슬 몸은 z로 위)
	v.global_position = Vector2.ZERO
	v._from = e.global_position + Vector2(0, -LIFT)
	v._tip = v._from
	v._ang = e.attack.aim_dir.angle() + PI
	v._k = FxWeightData.data().debuff(e, LINKS.link_px)
	var links := LINKS
	if v._k > 1.0:  # 같은 고리를 더 굵게
		links = LINKS.duplicate() as ChainLinksData
		links.link_px = LINKS.link_px * v._k
	v._links = ChainLinks.make(v, links, Color(SHADOW, links.shadow_alpha), Vector2(0, LIFT * 0.8), true)
	v._links.begin_fly(v._from, v._from + Vector2(10, 0))
	return v


## 걸렸다.
func catch_hero(p: Player) -> void:
	hero = weakref(p)
	if not _leads:
		_throw(p.global_position)
		return
	_sound()
	phase = Phase.HOLD
	_t = 0.0
	_tip = _hero_at()
	_links.begin_bite(_tip)


## 안 맞았다: at까지 뻗었다 떨어진다.
func miss(at: Vector2) -> void:
	if phase == Phase.SPIN:
		hero = null
		_throw(at)
		var e := boss.get_ref() as Enemy if boss else null
		if e:
			_from = e.global_position + Vector2(0, -LIFT * 0.62)
		if e and e.attack and e.attack.data and e.attack.data.width > 0.0:
			_links.keep_in(e.attack.aim_origin, e.attack.aim_dir, e.attack.data.width * 0.5, _from, (e.attack.charge_end() - e.attack.aim_origin).dot(e.attack.aim_dir))


func _throw(at: Vector2) -> void:
	phase = Phase.THROWN
	_t = 0.0
	_aim = _tip
	_tip = at
	_sound()


func _sound() -> void:
	if Feedback.instance:
		Feedback.instance.play(&"mat_blade", 0.0, 0.7)


## 끝: broken = 내닫기로 끊음.
func let_go(broken: bool) -> void:
	if phase == Phase.GONE:
		return
	phase = Phase.GONE
	_t = 0.0
	if broken:
		var cut := _from.lerp(_hero_at(), 0.72)
		_links._aim = _hero_at()
		_links.begin_snap(_from, cut)
		FlipbookFx.cue(SNAP_CUE, 0, cut, _hero_at() - _from, 1.0)
		var fb := Feedback.instance
		if fb:
			fb.play(&"mat_blunt", 0.0, 1.2)
			fb.add_trauma(0.35, _hero_at() - _from)
	else:
		_links._aim = _hero_at()
		_links.begin_left()


func _hero_at() -> Vector2:
	var p := hero.get_ref() as Player if hero else null
	return p.global_position + CHEST if p else _tip


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e:
		_from = e.global_position + Vector2(0, -LIFT if phase == Phase.SPIN else -LIFT * 0.62)
	match phase:
		Phase.SPIN:
			if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial:
				let_go(false)  # 예고가 끊김
				return
			var left := EnemyAttackPhase.strike_left(e.attack)
			if left <= THROW:
				_lead(e, 1.0 - left / THROW, delta)
				queue_redraw()
				return
			var k := e.attack.windup_ratio()
			_ang += TAU * lerpf(SPIN_HZ.x, SPIN_HZ.y, k * k) * delta
			_tip = _from + Vector2(cos(_ang), sin(_ang) * 0.42) * lerpf(SPIN_R.x, SPIN_R.y, k)
			_links.tick(delta, _from, _tip, minf(_t / 0.12, 1.0))
		Phase.THROWN:
			var k := clampf(_t / THROW, 0.0, 1.0)
			var to := _hero_at() if hero else _tip
			_links.tick(delta, _from, _aim.lerp(to, k), 1.0)
			if k >= 1.0:
				if hero:
					phase = Phase.HOLD
					_t = 0.0
					_links.begin_bite(to)
				else:
					let_go(false)
		Phase.HOLD:
			if hero.get_ref() == null:
				let_go(false)
				return
			_links.tick(delta, _from, _hero_at(), 1.0)
		Phase.GONE:
			if _t >= FADE:
				queue_free()
				return
			_links.tick(delta, _from, _hero_at(), 1.0 - _t / FADE)
	queue_redraw()


## 치기 직전 (그림만, 판정·예고는 그대로): 겨눈 줄 위 영웅과 나란한 자리로 뻗는다. 비켜난 영웅을 따라 휘지 않는다 (오이당 혀와 같은 길).
func _lead(e: Enemy, k: float, delta: float) -> void:
	if not _leads:
		_leads = true
		_aim = _tip
	_from = e.global_position + Vector2(0, -LIFT * lerpf(1.0, 0.62, k))
	_tip = _aim.lerp(BossSwallowView.aim_point(e, MetaRef.valid(e.target) as Node2D) + CHEST, k)
	_links.tick(delta, _from, _tip, 1.0)


## 팽팽한 먹 획 (사슬 밑): 던질 때 확 짙고, 당기는 동안 떨린다.
func _draw() -> void:
	if phase == Phase.SPIN or phase == Phase.GONE or hero == null:
		return
	var a := _hero_at() if phase == Phase.HOLD else _aim.lerp(_hero_at(), clampf(_t / THROW, 0.0, 1.0))
	var w := (20.0 + 4.0 * sin(_t * 46.0)) * lerpf(1.0, _k, 0.5)  # 먹은 고리만큼 다 키우지 않음 (검정은 가늘게)
	InkPaint.along(self, InkPaint.STROKE, a, _from, w * (1.6 if phase == Phase.THROWN or (_leads and _t < THROW) else 1.0), Color(INK, 0.7), 0.04)
