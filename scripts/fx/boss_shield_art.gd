class_name BossShieldArt
extends Node2D
## 오시와케 방패벽의 큰 나무 방패 그림 (silla_boss_shield, 12-24 메인: 떠 있던 잿빛 널판을 빼고 진짜 방패가 땅에서 솟으며 서게).
## 예전 그림은 붓 토막 넷이라 방패로 안 읽혔다. 이미 있는 나무 방패 그림을 땅에서 밀려 올라오게 그린다: 솟는 동안은 위쪽부터 보이는 몫만
## (땅에 묻힌 아래는 안 그림), 끝에 조금 넘쳤다가 자리. 수명이 다하면 같은 길로 가라앉는다. 그림만 움직인다 (몸·막기는 그대로).
## 붙이는 법과 때는 PalisadeArt(경복궁 목책)와 같다. 솟거나 가라앉는 동안만 다시 그린다.

const NAME := &"BossShieldArt"
const TEX := preload("res://assets/sprites/silla_wood_shield/idle.png")
## 다 선 높이 = 몸 반지름 × 이 배, 밑동은 발 아래 FOOT × 반지름.
const HEIGHT := 3.3
const FOOT := 0.55
const RISE_TIME := 0.24
const SINK_TIME := 0.3
const OVERSHOOT := 1.08

var enemy: Enemy
var life: Lifetime
var _age := 0.0
var _k := 0.0


static func ensure(e: Enemy) -> BossShieldArt:
	if not is_instance_valid(e) or e.is_queued_for_deletion():
		return null
	var got := e.get_node_or_null(NodePath(NAME)) as BossShieldArt
	if got:
		return got
	var a := BossShieldArt.new()
	a.name = NAME
	a.enemy = e
	var p := e.get_parent()
	if p:
		for c in p.get_children():
			if c is Lifetime and (c as Lifetime).target == e:
				a.life = c
				break
	e.add_child(a)
	return a


## 솟은 몫 (순수): 나온 뒤 age초, 남은 수명 left초 (없으면 INF).
static func risen(age: float, left: float) -> float:
	var k := 1.0
	if age < RISE_TIME:
		var t := age / RISE_TIME
		k = OVERSHOOT * ease(t / 0.8, 0.4) if t < 0.8 else lerpf(OVERSHOOT, 1.0, (t - 0.8) / 0.2)
	return minf(k, clampf(left / SINK_TIME, 0.0, 1.0)) if left < SINK_TIME else k


func _process(delta: float) -> void:
	_age += delta
	var k := risen(_age, life.left if life and is_instance_valid(life) else INF)
	if k != _k:
		_k = k
		queue_redraw()
	var want := Color(1.5, 1.5, 1.5) if enemy != null and is_instance_valid(enemy) and enemy.flash_left() > 0.0 else Color.WHITE
	if modulate != want:
		modulate = want


func _draw() -> void:
	if _k <= 0.01:
		return
	var r := enemy.body_radius if enemy else 40.0
	var size := Vector2(TEX.get_size())
	var h := r * HEIGHT
	var w := h * size.x / size.y
	var shown := minf(_k, 1.0)
	var top := r * FOOT - h * _k  # 넘친 몫은 통째로 들린다
	draw_texture_rect_region(TEX, Rect2(-w * 0.5, top, w, h * shown), Rect2(0.0, 0.0, size.x, size.y * shown))
