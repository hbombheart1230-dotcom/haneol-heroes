class_name PetalHop
extends Node2D
## 매화 '꽃잎 튐' (패 v4 변형): 매화에 맞은 적마다 꽃잎 per장이 옆 적에게 날아가 한 번 더 친다. 옆 적이 없으면 제자리로 되돌아와 친다
## (대장 하나뿐이어도 헛패가 아니게). 그림은 매화가 이미 쓰는 꽃잎 한 장 (새 그림 없음), 꽃잎 모두 그리기 한 묶음.

const TEX := preload("res://assets/vfx/plum_petal.png")
const RANGE := 170.0    ## 옆 적을 찾는 거리 px
const FLY := 0.28       ## 날아가는 초
const MAX_PETALS := 24  ## 한 번에 날리는 꽃잎 (떼에서 그리기·숫자가 넘치지 않게)
const SIZE := 50.0
const TRAIL := 4         ## 날아온 길에 이어지는 꽃잎 잔상 (작아지고 옅어짐)
const TRAIL_GAP := 0.12
const ARC := 72.0        ## 머리 위로 휘어 난다 (몸에 묻히지 않게)
const BRIGHT := Color(2.1, 1.9, 2.0)  ## 짙은 꽃잎 그림을 밝은 매화빛으로 (어두운 갑옷 위에서도 읽히게)
const CHEST := Vector2(0, -28)

var _hops: Array = []  # [[어디서, 어디로, 휘는 높이], ...]
var _t := 0.0


## 매화가 다 닿은 뒤(delay초) 꽃잎을 날린다. 피해 = 꽃잎 한 장 몫 그대로. 반환: 예약했는지 (시험).
static func after(ctx: SkillContext, hit: Array[Enemy], per: int, dmg: int, delay: float) -> bool:
	if per <= 0 or dmg <= 0 or hit.is_empty() or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return false
	TickDelay.after(ctx.player, delay, func() -> void: throw(ctx, hit, per, dmg))
	return true


## 지금 날린다. 반환: 날린 꽃잎 수 (시험).
static func throw(ctx: SkillContext, hit: Array, per: int, dmg: int) -> int:
	var hops: Array = []
	var live: Array = hit.filter(func(en: Variant) -> bool: return is_instance_valid(en) and (en as Enemy).health.is_alive())
	var goals: Array = live.map(func(en: Enemy) -> Array: return targets_of(ctx, en, per))
	for k in per:  # 맞은 적마다 한 장씩 먼저, 그다음 둘째 장 (떼에서 앞의 열둘이 두 장씩 쓰고 뒤의 적은 한 장도 못 튀던 것)
		for i in live.size():
			if hops.size() < MAX_PETALS:
				hops.append([(live[i] as Enemy).global_position, goals[i][k]])
	if hops.is_empty():
		return 0
	show_hops(ctx, hops)
	TickDelay.after(ctx.player, FLY, func() -> void:
		for h: Array in hops:
			var to: Enemy = h[1] if is_instance_valid(h[1]) else null  # 그사이 지워졌을 수 있다 (풀린 것을 as로 바꾸면 출시 엔진이 죽는다)
			if to and to.health.is_alive():
				ctx.hit(to, dmg, false))
	return hops.size()


## 꽃잎 per장이 갈 적: 가까운 옆 적부터, 모자라면 저 자신.
static func targets_of(ctx: SkillContext, en: Enemy, per: int) -> Array[Enemy]:
	var near: Array[Enemy] = []
	for o in ctx.enemies_in_radius(en.global_position, RANGE):
		if o != en and o.health.is_alive():
			near.append(o)
	near.sort_custom(func(x: Enemy, y: Enemy) -> bool:
		return x.global_position.distance_squared_to(en.global_position) < y.global_position.distance_squared_to(en.global_position))
	var out: Array[Enemy] = []
	for i in per:
		out.append(near[i] if i < near.size() else en)
	return out


## 그림만: [[어디서, 갈 적], ...]마다 꽃잎 줄기 하나 (화접도의 번짐도 쓴다).
static func show_hops(ctx: SkillContext, hops: Array) -> void:
	if hops.is_empty() or not is_instance_valid(ctx.fx):
		return
	var n := PetalHop.new()
	for i in hops.size():
		var a: Vector2 = hops[i][0]
		var to: Enemy = hops[i][1] if is_instance_valid(hops[i][1]) else null
		if to == null:
			continue
		var b := to.global_position
		n._hops.append([a + CHEST, b + CHEST, ARC if a.distance_to(b) > 8.0 else ARC * 1.3 + 14.0 * (i % 2)])
	ctx.fx.add_child(n)


func _process(delta: float) -> void:
	_t += delta
	if _t >= FLY:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var now := clampf(_t / FLY, 0.0, 1.0)
	for i in _hops.size():
		var h: Array = _hops[i]
		for j in range(TRAIL, -1, -1):  # 꼬리부터, 맨 앞 꽃잎이 위
			var k := now - TRAIL_GAP * j
			if k < 0.0:
				continue
			var at: Vector2 = (h[0] as Vector2).lerp(h[1], k) + Vector2(0, -float(h[2]) * sin(PI * k))
			var s := SIZE * (1.0 - 0.15 * j)
			draw_set_transform(to_local(at), k * 9.0 + i, Vector2(1.0, 0.55 + 0.45 * absf(cos(k * 8.0 + i))))
			draw_texture_rect(TEX, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(BRIGHT, 1.0 - 0.2 * j))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
