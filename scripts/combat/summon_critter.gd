class_name SummonCritter
extends Node2D
## 내 편 소환물 (사임당 풀벌레): 가까운 적에게 날아가 닿으면 hit_interval초마다 피해. bites번 물면 사라진다
## (lifetime은 물 적이 없을 때의 안전 상한).
## 그림 속 생물처럼 먹선으로 그린다 (나비·방아깨비).

enum Kind { BUTTERFLY, GRASSHOPPER }

var ctx: SkillContext
var kind: Kind = Kind.BUTTERFLY
var owner_node: Node2D
var lifetime: float = 8.0
var speed: float = 380.0
var damage: int = 8
var hit_interval: float = 0.5
## 무는 횟수 상한 (0 = 없음, 시간으로만).
var bites: int = 0
## 멈칫하게 하는 물기 (CritterSkill.flinch): 0 = 모두, 1 = 첫·마지막만, 2 = 잡몹 모두·정예 이상 마지막만.
var flinch: int = 0
var seek_radius: float = 520.0
var touch_radius: float = 34.0
var color: Color = Color(0.85, 0.4, 0.55)
## 그려 넣은 벌레 그림 (B안 부품 그림, 위에서 본 모습·머리 = 위). 있으면 꽃잎 모양 대신 이 그림이 붓으로 그려지듯 나타나
## 날갯짓(가로 눌림)·뜀(세로 눌림)을 한다. 크기(px).
var art: Texture2D
var art_size: float = 64.0

## 켜면 같은 주인의 다른 풀벌레가 노리지 않는 적부터 고른다 (CritterSkill.spread_targets).
var spread: bool = false
## 지금 노리는 적 (다른 풀벌레가 피해 가는 기준).
var target: Enemy
## 적 → 그 적을 맡은 풀벌레 (퍼짐 켠 풀벌레끼리 나눠 갖는 표, 한 번 만들어 계속 씀: 틱마다 무리를 훑지 않는다).
static var _claims: Dictionary = {}
## 0보다 크면 한 적에 이만큼까지만 붙는다 (CritterSkill.max_on_one): 다 찼으면 다른 적, 없으면 영웅 곁에서 기다림.
## 사용자 2026-12-01 "우두머리한테 아직도 강력": 우두머리 혼자 남으면 풀벌레가 다 몰렸다.
var max_on_one: int = 0
## 우두머리급을 물 때 피해 배율 (CritterSkill.boss_bite_scale).
var boss_scale: float = 1.0
## 적 instance id → 그 적에 붙은 (상한 켠) 풀벌레 수 (한 번 만들어 계속 씀). 적이 먼저 지워져도 셀 수 있게 id로 센다
## (적 객체를 열쇠·인자로 쓰면 지워진 적에서 타입 오류, 2026-12-01 탐침).
static var _load: Dictionary = {}
## 내가 _load에 세어 둔 적 id (0 = 없음).
var _load_id: int = 0
var hits: int = 0
var _age: float = 0.0
var _cd: float = 0.0
var _wobble: float = 0.0


func age() -> float:
	return _age


## 이번 물기가 피해만 주는지 (적이 멈칫하지 않음, flinch).
func soft_bite(t: Enemy) -> bool:
	if flinch == 0 or is_last_bite():
		return false
	if flinch == 1:
		return hits > 0
	return t.reaction != null and t.reaction.tier != HitReaction.Tier.TRASH


## 이 적을 물 때 피해: 우두머리급(우두머리·정예)이면 boss_scale배 (최소 1).
func bite_damage(t: Enemy) -> int:
	if boss_scale >= 1.0 or t == null or t.data == null or not (t.data.is_boss or t.data.is_elite):
		return damage
	return maxi(1, roundi(damage * boss_scale))


## 이번 물기가 마지막인지 (횟수를 다 쓰거나, 안전 상한 전 마지막 간격).
func is_last_bite() -> bool:
	return (bites > 0 and hits + 1 >= bites) or _age + hit_interval > lifetime


func _ready() -> void:
	_wobble = randf() * TAU


## 다음 목표 (가장 가까운 산 적). 없으면 null.
func pick_target() -> Enemy:
	if ctx == null:
		return null
	var best: Enemy = null
	var best_d := seek_radius
	var any: Enemy = null  # 남는 적이 없을 때: 그냥 가장 가까운 적
	var any_d := seek_radius
	for en in ctx.enemies_in_radius(global_position, seek_radius):
		if en.health.is_alive() and not _full(en):
			var d := en.global_position.distance_to(global_position)
			if d < any_d:
				any_d = d
				any = en
			if d < best_d and not (spread and _taken_by_other(en)):
				best_d = d
				best = en
	var pick := best if best else any
	if max_on_one > 0:
		var pid := pick.get_instance_id() if pick else 0
		if pid != _load_id:
			_load_add(_load_id, -1)
			_load_add(pid, 1)
			_load_id = pid
	if spread and pick != target:
		_release_claim()
		if pick and not _taken_by_other(pick):
			_claims[pick] = self
	target = pick
	return target


## 같은 주인의 다른 (살아 있는) 풀벌레가 이 적을 맡았는지.
func _taken_by_other(en: Enemy) -> bool:
	var c: Variant = _claims.get(en)
	if c == null or not is_instance_valid(c) or c == self:
		return false
	var o := c as SummonCritter
	return o.owner_node == owner_node and not o.is_queued_for_deletion() and o.target == en


## 이 적에 붙은 다른 풀벌레가 이미 상한만큼인지 (내가 붙어 있으면 나는 빼고 센다).
func _full(en: Enemy) -> bool:
	if max_on_one <= 0:
		return false
	var id := en.get_instance_id()
	var n := int(_load.get(id, 0)) - (1 if id == _load_id else 0)
	return n >= max_on_one


static func _load_add(id: int, d: int) -> void:
	if id == 0:
		return
	var n := int(_load.get(id, 0)) + d
	if n <= 0:
		_load.erase(id)
	else:
		_load[id] = n


func _release_claim() -> void:
	if is_instance_valid(target) and _claims.get(target) == self:
		_claims.erase(target)


func _exit_tree() -> void:
	_release_claim()
	_load_add(_load_id, -1)
	_load_id = 0
	for k: int in _load.keys():  # 지워진 적 id
		if not is_instance_id_valid(k):
			_load.erase(k)
	for k in _claims.keys():  # 풀린 적 열쇠 (적이 먼저 지워짐)
		if not is_instance_valid(k):
			_claims.erase(k)


func _physics_process(delta: float) -> void:
	_age += delta
	_cd = maxf(_cd - delta, 0.0)
	var t := pick_target()
	var goal := t.global_position if t else (owner_node.global_position + Vector2(0, -60) if owner_node else global_position)
	var to := goal - global_position
	var wob := Vector2.from_angle(_age * 9.0 + _wobble) * 40.0
	global_position += ((to.normalized() * speed) + wob) * delta if to.length() > 6.0 else wob * delta
	if t and _cd <= 0.0 and t.global_position.distance_to(global_position) <= touch_radius + t.body_radius:
		t.soft_hit = soft_bite(t)
		var bit := ctx.tick_hit(t, bite_damage(t), is_last_bite())
		t.soft_hit = false
		if bit:  # 사라지기 전 마지막 물기는 크게
			hits += 1
			ctx.impact(t.global_position)  # 문 자리에 매화 꽃잎
		_cd = hit_interval
	if _age >= lifetime or (bites > 0 and hits >= bites):
		queue_free()
	queue_redraw()


## 붓으로 그려지듯 등장: 부위 j가 그려진 정도 (몸통 → 날개·다리 차례). 순수 계산.
static func part_progress(age: float, j: int, step: float = 0.09, stroke: float = 0.14) -> float:
	return clampf((age - step * j) / maxf(stroke, 0.01), 0.0, 1.0)


func _draw() -> void:
	var a := clampf((lifetime - _age) / 0.5, 0.0, 1.0)
	var flap := sin(_age * 22.0)
	var petal := VfxTextures.get_texture(SkillVfxData.Shape.PETAL)
	var blot := Feedback.feel_data().splat_art
	if blot and _age < 0.45:  # 화폭에서 붓이 찍히는 먹 자국
		var bk := _age / 0.45
		var bs := 90.0 * (0.6 + 0.6 * bk)
		draw_texture_rect(blot, Rect2(-Vector2.ONE * bs * 0.5, Vector2.ONE * bs), false, Color(0.08, 0.07, 0.06, 0.6 * (1.0 - bk)))
	if art:
		var pa := part_progress(_age, 0, 0.0, 0.3)
		var sq := Vector2(0.55 + 0.45 * absf(flap), 1.0) if kind == Kind.BUTTERFLY else Vector2(1.0, 0.85 + 0.15 * absf(flap))
		var h := art_size * art.get_height() / maxf(art.get_width(), 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, sq * lerpf(0.4, 1.0, pa))
		draw_texture_rect(art, Rect2(-art_size * 0.5, -h * 0.5, art_size, h), false, Color(1, 1, 1, a * pa))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif kind == Kind.BUTTERFLY:  # 꽃잎 날개 두 쌍이 팔랑인다 (윗날개 → 아랫날개 순으로 그려진다)
		for side in [-1.0, 1.0]:
			var p0 := part_progress(_age, 0 if side < 0.0 else 1)
			var p1 := part_progress(_age, 2 if side < 0.0 else 3)
			var w := 26.0 * (0.55 + 0.45 * absf(flap))
			if p0 > 0.0:
				draw_set_transform(Vector2(side * 10.0, -2.0), side * 0.6, Vector2(w / 26.0, 1.0) * p0)
				draw_texture_rect(petal, Rect2(-13, -16, 26, 32), false, Color(color, 0.9 * a * p0))
			if p1 > 0.0:
				draw_set_transform(Vector2(side * 8.0, 9.0), side * 1.1, Vector2.ONE * p1)
				draw_texture_rect(petal, Rect2(-8, -10, 16, 20), false, Color(color.darkened(0.2), 0.85 * a * p1))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:  # 방아깨비: 몸통 → 뒷다리 차례
		var pb := part_progress(_age, 0)
		if pb > 0.0:
			draw_set_transform(Vector2.ZERO, PI * 0.5, Vector2(1.0 * pb, 0.45))
			draw_texture_rect(petal, Rect2(-14, -26, 28, 52), false, Color(0.35, 0.6, 0.25, 0.95 * a * pb))
		for side in [-1.0, 1.0]:
			var pl := part_progress(_age, 1 if side < 0.0 else 2)
			if pl <= 0.0:
				continue
			draw_set_transform(Vector2(side * 14.0, 10.0 + flap * side * 3.0), side * 0.9, Vector2(0.5, 0.9) * pl)
			draw_texture_rect(petal, Rect2(-8, -14, 16, 28), false, Color(0.3, 0.5, 0.2, 0.9 * a * pl))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
