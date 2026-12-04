class_name PalisadeArt
extends Node2D
## 경복궁 목책 그림 (gyeongbok_palisade, BossBinds.raise_walls — 사용자 "여진 대장 막는 기구물이 아예 안 보임"):
## 예전엔 몸 위에 먹 쪽으로 섞은 가는 말뚝 셋(약 12px)만 그려 어두운 궁 바닥에 묻혔다. 이제 붓 획 그림(InkPaint.STROKE)으로
## 밝은 종이 테 위에 굵은 나무 말뚝 셋(붓끝이 위 = 깎은 끝)과 가로대 둘을 한 묶음(그리기 호출 하나)으로 그리고,
## 땅에서 솟아오르듯 서고(rise_time) 수명이 다하기 전 가라앉으며 사라진다(sink_time). 빨강은 예고 전용이라 쓰지 않는다.
## 그림만 움직인다 (몸·충돌은 그대로 — 판 결과에 안 닿음). 처음 그릴 때 EnemyArt가 붙인다. 한 번 그리고 변환만 바꾼다 (다시 그리기 없음).

const NAME := &"PalisadeArt"
const WOOD := Color(0.46, 0.31, 0.17)
const WOOD_DARK := Color(0.22, 0.15, 0.09)
const HALO := Color(0.95, 0.91, 0.82, 0.78)
## 서기·가라앉기(초), 서는 동안 조금 넘쳐 솟는 정도.
const RISE_TIME := 0.18
const SINK_TIME := 0.3
const OVERSHOOT := 1.12

var enemy: Enemy
## 남은 수명을 세는 Lifetime (없으면 가라앉기 없음 — 부서질 때까지 선다).
var life: Lifetime
var _age := 0.0
var _batch := InkBatch.new()


## 목책 몸에 그림을 붙인다 (이미 있으면 그것). 같은 생성기에서 이 몸을 세는 Lifetime을 찾아 둔다.
static func ensure(e: Enemy) -> PalisadeArt:
	var got := e.get_node_or_null(NodePath(NAME)) as PalisadeArt
	if got:
		return got
	var a := PalisadeArt.new()
	a.name = NAME
	a.enemy = e
	var p := e.get_parent()
	if p:
		for c in p.get_children():
			if c is Lifetime and (c as Lifetime).target == e:
				a.life = c
				break
	a.scale = Vector2(1.0, 0.05)
	e.add_child(a)
	return a


func _process(delta: float) -> void:
	_age += delta
	var k := 1.0
	if _age < RISE_TIME:  # 땅에서 솟는다 (끝에 조금 넘쳤다가 자리)
		var t := _age / RISE_TIME
		k = lerpf(0.05, OVERSHOOT, ease(t, 0.4)) if t < 0.75 else lerpf(OVERSHOOT, 1.0, (t - 0.75) / 0.25)
	if life and is_instance_valid(life) and life.left < SINK_TIME:  # 가라앉으며 옅어진다
		var s := clampf(life.left / SINK_TIME, 0.0, 1.0)
		k = minf(k, s)
		modulate.a = s
	if scale.y != k:
		scale = Vector2(1.0 + (1.0 - k) * 0.15, k)  # 낮을 때 조금 넓게 (흙을 밀고 올라오는 느낌)
	var hit := enemy != null and is_instance_valid(enemy) and enemy.flash_left() > 0.0
	var want := Color(1.6, 1.6, 1.6, modulate.a) if hit else Color(1, 1, 1, modulate.a)
	if modulate != want:
		modulate = want


func _draw() -> void:
	var r := enemy.body_radius if enemy else 30.0
	_batch.clear()
	var xs := [-r * 0.62, 0.0, r * 0.62]
	var tops := [-r * 2.25, -r * 2.6, -r * 2.35]
	for pass_i in 2:  # 0: 밝은 종이 테 (어두운 바닥에서 윤곽), 1: 나무
		for i in 3:
			var bottom := Vector2(xs[i], r * 0.55)
			var top := Vector2(xs[i], tops[i])
			var w := r * (0.95 if pass_i == 0 else 0.55)
			var grow := r * (0.25 if pass_i == 0 else 0.0)
			_post(bottom + Vector2(0, grow * 0.5), top - Vector2(0, grow), w, HALO if pass_i == 0 else WOOD)
		for y in [-r * 1.45, -r * 0.35]:  # 가로대 둘 (묶은 띠)
			var w := r * (0.5 if pass_i == 0 else 0.26)
			var reach := r * (1.15 if pass_i == 0 else 1.0)
			_bar(Vector2(-reach, y), Vector2(reach, y + r * 0.08), w, HALO if pass_i == 0 else WOOD_DARK)
	_batch.flush(self, InkPaint.STROKE)


## 말뚝 한 획: 붓끝(그림 오른쪽)이 위 = 깎은 끝.
func _post(bottom: Vector2, top: Vector2, width: float, col: Color) -> void:
	var d := top - bottom
	_batch.stamp(Transform2D(d.angle(), (bottom + top) * 0.5), Rect2(Vector2(-d.length(), -width) * 0.5, Vector2(d.length(), width)), col)


## 가로대 한 획.
func _bar(a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var d := b - a
	_batch.stamp(Transform2D(d.angle(), (a + b) * 0.5), Rect2(Vector2(-d.length(), -width) * 0.5, Vector2(d.length(), width)), col)
