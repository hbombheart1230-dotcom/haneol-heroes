class_name PilsalHerd
extends Node2D
## 갈로한 필살의 말 떼 (메인 12-23: 물건은 구루시마 사슬처럼 제 힘으로 움직이게, 힘은 획 하나로): 거란 기마들이 저마다의 빠르기로 달린다 —
## 앞말에 막히면 늦추고, 옆말과 어깨가 닿으면 비켜서고, 걸음마다 솟았다 내린다. 흙먼지(PilsalStroke)는 그 뒤를 따라 그어진다.
## 그림만 (판정은 PilsalRange). 있는 기마 걸음 그림, 난수 없음 (말 번호로 정한 값).

const RIDERS := 6
const FPS := 22.0
const ROOM := Vector2(150.0, 58.0)  # 말 하나가 차지하는 앞뒤·옆 (px)
const PUSH := 26.0
const FADE := 160.0  # 띠 끝에서 옅어지는 거리

var sheet: SpriteSheetSet
var way := Vector2.RIGHT
var origin := Vector2.ZERO  # 띠 가운데 (영웅 자리)
var half := 170.0  # 띠 안쪽 반 너비
var pace := 2000.0
var far := 860.0
var wait := 0.0
var size := 240.0
var lift := Vector2.ZERO
var at: Array[Vector2] = []  # x = 띠를 따라, y = 옆으로
var vel: Array[Vector2] = []
var _t := 0.0


static func make(parent: Node2D, d: EnemyData, p_origin: Vector2, p_way: Vector2, p_half: float, p_pace: float, p_far: float, p_wait: float) -> PilsalHerd:
	if parent == null or d == null or d.sprite_sheet == null:
		return null
	var h := PilsalHerd.new()
	h.sheet = d.sprite_sheet
	h.way = p_way.normalized()
	h.origin = p_origin
	h.half = p_half
	h.pace = p_pace
	h.far = p_far
	h.wait = p_wait
	h.size = d.sprite_sheet.frame_size * d.sprite_scale * d.art_scale
	h.lift = d.sprite_offset
	h.gather()
	parent.add_child(h)
	return h


static func _own(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0)


func gather() -> void:
	at.clear()
	vel.clear()
	for i in RIDERS:
		at.append(Vector2(-far + 230.0 * _own(i, 1.0), lerpf(-half, half, (i * 5 % RIDERS + 0.5) / RIDERS) * 0.8))
		vel.append(Vector2(pace * lerpf(0.75, 0.95, _own(i, 2.0)), 0.0))


## 한 걸음 (순수 셈, 시험용): 제 빠르기로 다가가되 앞말에 막히면 늦추고 옆말에 밀리면 비킨다. 띠 밖으로 안 나간다.
func step(dt: float) -> void:
	for i in at.size():
		var want := pace * lerpf(0.92, 1.12, _own(i, 3.0))
		var side := 0.0
		for j in at.size():
			if j == i:
				continue
			var gap := at[j] - at[i]
			if absf(gap.y) < ROOM.y and absf(gap.x) < ROOM.x:
				side -= signf(gap.y if gap.y != 0.0 else float(j - i)) * PUSH * (1.0 - absf(gap.y) / ROOM.y)
				if gap.x > 0.0:
					want = minf(want, vel[j].x * 0.97)
		vel[i].x = move_toward(vel[i].x, want, pace * 2.5 * dt)
		vel[i].y = lerpf(vel[i].y, side * 12.0, minf(dt * 14.0, 1.0))
		at[i] += vel[i] * dt
		if absf(at[i].y) > half * 0.86:
			at[i].y = signf(at[i].y) * half * 0.86
			vel[i].y *= -0.3


func _process(delta: float) -> void:
	wait -= delta
	if wait > 0.0:
		return
	_t += delta
	step(delta)
	if at.all(func(p: Vector2) -> bool: return p.x > far):
		queue_free()
	queue_redraw()


func _draw() -> void:
	if wait > 0.0 or sheet == null:
		return
	var dir := sheet.dir_index(way)
	var order := range(at.size())
	var across := way.orthogonal() * -1.0
	order.sort_custom(func(a: int, b: int) -> bool: return (across * at[a].y).y < (across * at[b].y).y)  # 아래쪽 말이 앞에
	for i: int in order:
		var fade := clampf((far - absf(at[i].x)) / FADE, 0.0, 1.0)
		if fade <= 0.0:
			continue
		var beat := _t * FPS * lerpf(0.9, 1.1, _own(i, 4.0)) + i * 1.7
		var tex := sheet.frame_texture("run", dir, int(beat) % sheet.frame_count("run"))
		if tex == null:
			continue
		var hop := absf(sin(beat * PI / 3.0)) * 16.0
		var foot := origin + way * at[i].x + across * at[i].y
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.4))
		InkPaint.wash(self, Vector2.ZERO, 62.0, Color(0.05, 0.03, 0.02, 0.5 * fade))
		draw_set_transform(foot + Vector2(0, -hop), clampf(vel[i].y / 900.0, -0.12, 0.12), Vector2.ONE)
		draw_texture_rect(tex, Rect2(lift - Vector2(size, size) * 0.5, Vector2(size, size)), false, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)
