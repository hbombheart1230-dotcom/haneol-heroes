class_name ArrowDeflect
extends Node2D
## 튕겨낸 탄 (ArrowDeflectData): 쏜 적에게 붓 획으로 되날아간다. 움직임·맞힘은 물리 틱 (전투 결과라 벽시계 X).
## 쏜 적이 먼저 쓰러지거나 사라지면 날던 방향으로 잠깐 가다 옅어진다 (아무도 안 맞힘).

const DATA_PATH := "res://data/combat/arrow_deflect.tres"
static var _data: ArrowDeflectData
## 묶음 열쇠 → 되날린 수 (volley_cap).
static var _volley: Dictionary = {}

var data: ArrowDeflectData
var ctx: SkillContext
var shooter_ref: WeakRef
var damage: int = 0
var dir: Vector2 = Vector2.RIGHT
var hit_done: bool = false
var _age: float = 0.0
var _fade: float = -1.0
## 처치·사슬 (DeflectChain): 처음 탄 피해, 남은 이음 수, 이미 맞은 적 id.
var base_damage: int = 0
var hops_left: int = 0
var hit_ids: Array = []
## 몇 번째 이음인지 (0 = 처음 획): 소리 높이·멈칫은 처음만.
var hop_i: int = 0


## 내닫는 영웅에게 탄이 닿는 거리 덤 (EnemyArrow).
static func catch_px() -> float:
	var d := get_default()
	return d.dash_catch_px if d and d.enabled else 0.0


static func get_default() -> ArrowDeflectData:
	if _data == null:
		_data = load(DATA_PATH) as ArrowDeflectData
	return _data


## 정예·중간 우두머리·우두머리.
static func is_hard(en: Enemy) -> bool:
	return en != null and en.data != null and (en.data.is_elite or en.data.is_boss or en.data.boss_feel != null)


## 중간 우두머리 (지휘관 느낌, 우두머리 아님): 큰 몫·긴 묶임 없음.
static func is_mid(en: Enemy) -> bool:
	return en != null and en.data != null and en.data.boss_feel != null and not en.data.is_boss


## 탄 피해 → 되날아가는 피해 (쏜 적이 단단하면 elite_mult배, 적어도 1).
static func damage_for(arrow_damage: int, shooter: Variant, d: ArrowDeflectData) -> int:
	var en: Enemy = MetaRef.valid(shooter) as Enemy
	var k := d.elite_mult if is_hard(en) else 1.0
	if is_hard(en) and not en.data.is_boss and not is_mid(en) and d.hard_frac > 0.0 and en.health:  # 정예만 큰 몫 (12-09 '더 죽여'; 중간은 12-10 뺌)
		return maxi(maxi(roundi(arrow_damage * k), roundi(en.health.max * d.hard_frac)), 1)
	return maxi(roundi(arrow_damage * k), 1)


## 묶음 상한 안이면 하나 세고 true ("" 열쇠·상한 0이면 늘 true). 순수 계산이라 시험에서 직접 부른다.
static func volley_ok(key: String, cap: int) -> bool:
	if key == "" or cap <= 0:
		return true
	var n := int(_volley.get(key, 0))
	if n >= cap:
		return false
	if _volley.size() > 64:  # 오래된 묶음은 버린다 (열쇠가 끝없이 쌓이지 않게)
		_volley.clear()
	_volley[key] = n + 1
	return true


## 판이 바뀔 때 (시험·시뮬).
static func reset() -> void:
	_volley.clear()
	DeflectCue.label_shown = false
	DeflectCue.label_count = 0


## 화살 자리에서 쏜 적에게 튕겨낸다. 반환: 만든 노드 (꺼졌거나 쏜 적·영웅이 없으면 null).
static func spawn(arrow: EnemyArrow) -> ArrowDeflect:
	var d := get_default()
	var en: Enemy = MetaRef.valid(arrow.shooter) as Enemy
	if d == null or not d.enabled or en == null or arrow.target == null or not arrow.get_parent():
		return null
	var c := arrow.target.get_node_or_null("SkillCaster") as SkillCaster
	if c == null or not volley_ok(ShotTurns.deflect_key(arrow.volley_key), d.volley_cap):
		return null
	var n := ArrowDeflect.new()
	n.data = d
	n.ctx = c._context()
	n.shooter_ref = weakref(en)
	n.damage = damage_for(arrow.damage, en, d)
	n.base_damage = arrow.damage
	n.hops_left = d.chain_count
	n.dir = (en.global_position - arrow.global_position).normalized()
	if arrow.has_meta(BossPilsalAnswer.SHOT):  # 필살 답 탄 (오시와케 불화살): 되받은 것도 답 물체
		n.set_meta(BossPilsalAnswer.SHOT, true)
		n.add_to_group(BossPilsalAnswer.GROUP)
	arrow.get_parent().add_child(n)
	n.global_position = arrow.global_position
	if d.deflect_sfx != &"" and Feedback.instance:
		Feedback.instance.play(d.deflect_sfx, 0.0, 1.15)
	DeflectCue.on_deflect(d, n.ctx, n.global_position, n.dir, n.has_meta(BossPilsalAnswer.SHOT))
	return n


func _physics_process(delta: float) -> void:
	step(delta)


## 한 틱. 반환: 끝났는지 (시험에서 직접 부른다).
func step(delta: float) -> bool:
	_age += delta
	queue_redraw()
	if _fade >= 0.0:
		_fade += delta
		global_position += dir * data.speed * delta
		if _fade >= data.fade_time:
			queue_free()
			return true
		return false
	var en: Enemy = MetaRef.valid(shooter_ref.get_ref() if shooter_ref else null) as Enemy
	if en == null or en.is_queued_for_deletion() or en.health == null or not en.health.is_alive() or _age > data.max_time:
		_fade = 0.0
		return false
	var to := en.global_position - global_position
	var stepv := data.speed * delta
	if to.length() <= data.hit_radius + stepv:
		_hit(en)
		queue_free()
		return true
	dir = to.normalized()
	global_position += dir * stepv
	return false


func _hit(en: Enemy) -> void:
	hit_done = true
	if has_meta(BossPilsalAnswer.SHOT):
		PilsalReflectAnswer.hit(en)  # 필살 답: 되받은 불화살이 우두머리를 맞힘
	var dmg := DeflectChain.damage_on(en, damage, data)  # 졸병은 한 방 (12-09 A)
	if ctx and is_instance_valid(ctx.player) and not ctx.player.is_dead():
		ctx.hit(en, dmg, false)  # 영웅 공격으로 (피해 숫자·짝패), 멈춤 없음
	elif en.health:
		en.health.damage(dmg)  # 영웅이 먼저 풀렸으면 피해만 (풀린 영웅·그림 층에 손대지 않게, 검토)
	DeflectChain.after_hit(en, global_position, data)
	DeflectChain.hop(self, en)  # 둘레 원거리 적에게 이어 날아감
	if data.hit_vfx:
		Feedback.vfx_burst(data.hit_vfx, en.global_position, dir, 0)
	if data.hit_sfx != &"" and Feedback.instance:
		Feedback.instance.play(data.hit_sfx, data.sfx_gap, 1.0 + data.hop_pitch_step * hop_i)  # hop_pitch_step 0 = 계단 없음
	DeflectCue.on_hit(data, ctx, en, dir, hop_i)


func _draw() -> void:
	var tex := data.stroke if data.stroke else Feedback.feel_data().stroke_art
	if tex == null:
		return
	var a := 1.0 - clampf(_fade / maxf(data.fade_time, 0.001), 0.0, 1.0) if _fade >= 0.0 else 1.0
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	var w := data.width * data.shadow_width
	draw_texture_rect(tex, Rect2(-data.length, -w * 0.5, data.length, w), false, Color(data.shadow, data.shadow.a * a))  # 먹 그림자
	draw_texture_rect(tex, Rect2(-data.length, -data.width * 0.5, data.length, data.width), false, Color(data.color, data.color.a * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
