class_name ElementDustFx
extends Node2D
## 원소 획을 따라 흩날리는 먹 가루 (12-20 와키 바람): 붓끝이 지난 자리에서 결(획 접선) 방향으로 날아가며 옅어지고 작아진다.
## 가루 그림 한 장(같은 텍스처)만 그려 그리기 호출 하나. 난수는 VfxRng (시뮬 결정성).

var data: ElementStrokeData
var _t := 0.0
## 가루마다 {at: 날 시각, pos, vel, size, rot, life}.
var _bits: Array[Dictionary] = []
## 바람 베임이 붙는 획 (머리를 따라감).
var _stroke: ElementStrokeFx
var _cut_size := Vector2.ZERO


## stroke의 붓끝이 지나는 자리들에서 n개 (그 획과 같은 부모·자리 기준).
static func along(parent: Node, d: ElementStrokeData, stroke: ElementStrokeFx, tier: int, size_k: float = 1.0) -> ElementDustFx:
	var n := d.dust(tier)
	if parent == null or d.dust_tex == null or n <= 0:
		return null
	var fx := ElementDustFx.new()
	fx.data = d
	fx.z_index = stroke.z_index
	parent.add_child(fx)
	fx.global_position = stroke.global_position
	fx._t = stroke._t
	for i in n:
		var p := lerpf(0.35, 1.0, (float(i) + VfxRng.f()) / float(n))  # 뒤쪽(빠른 붓끝)에 더 많이
		var tan := (stroke.point(minf(p + 0.01, 1.0)) - stroke.point(p - 0.01)).normalized()
		var out := stroke.point(p).normalized()
		var v := (tan + out * VfxRng.range_f(-0.15, 0.45)).normalized() * VfxRng.range_f(d.dust_speed.x, d.dust_speed.y)
		fx._bits.append({
			"at": _tip_time(p, d.draw_on), "pos": stroke.point(p), "vel": v,
			"size": d.dust_size * size_k * VfxRng.range_f(0.6, 1.1),
			"life": VfxRng.range_f(d.dust_life.x, d.dust_life.y)})
	var head := stroke.point(stroke.tip())  # 닿음 붓 터짐: 지금 붓끝 자리에서 결 방향으로, 짧게
	var htan := (stroke.point(minf(stroke.tip() + 0.01, 1.0)) - stroke.point(stroke.tip() - 0.01)).normalized()
	for i in d.snap_count:
		var sv := htan.rotated(VfxRng.range_f(-0.35, 0.35)) * d.dust_speed.y * 1.5
		fx._bits.append({"at": fx._t, "pos": head, "vel": sv, "size": d.dust_size * size_k * d.snap_size_k,
			"life": d.snap_life, "snap": true})
	var head2 := head.rotated(stroke.side * d.travel * 0.8)  # 두 번째 터짐: 나아간 머리 자리 (travel 80%쯤)
	for i in d.snap2_count:
		var sv := htan.rotated(stroke.side * d.travel * 0.8 + VfxRng.range_f(-0.5, 0.5)) * d.dust_speed.y * 1.2
		fx._bits.append({"at": fx._t + d.snap2_delay, "pos": head2, "vel": sv,
			"size": d.dust_size * size_k * d.snap_size_k * 0.8, "life": d.snap_life * 0.8, "snap": true})
	if d.cut_tex:
		fx._stroke = stroke
		fx._cut_size = d.cut_size * size_k
		fx._bits.append({"at": fx._t + d.cut_at, "life": d.cut_life, "cut": true})
	return fx


## 붓끝이 p에 닿는 시각 (progress 1-(1-k)²의 역).
static func _tip_time(p: float, draw_on: float) -> float:
	return (1.0 - sqrt(clampf(1.0 - p, 0.0, 1.0))) * draw_on


func _process(delta: float) -> void:
	_t += delta
	var alive := false
	for b in _bits:
		if _t < float(b["at"]) + float(b["life"]):
			alive = true
			break
	if not alive:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var age := _t - float(b["at"])
		var life := float(b["life"])
		if age < 0.0 or age >= life:
			continue
		var k := age / life
		if b.get("cut", false):
			_draw_cut(k)
			continue
		var v: Vector2 = b["vel"]
		var at: Vector2 = b["pos"] + v * life * (1.0 - pow(1.0 - k, 2.0)) * 0.6  # 감속
		var s: Vector2 = b["size"] * lerpf(1.0, 0.55, k)
		draw_set_transform(at, v.angle(), Vector2.ONE)
		var c := data.dust_tint
		c.a *= (1.0 - k) * (1.0 if b.get("snap", false) else smoothstep(0.0, 0.08, age))  # 터짐은 바로 쾅
		var tx := data.snap_tex if b.get("snap", false) and data.snap_tex else data.dust_tex
		draw_texture_rect(tx, Rect2(-s * 0.5, s), false, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 바람 베임: 매듭은 지금 획 머리, 붓털은 결 방향으로 뻗으며(0.85→1.2) 뒤 40%에서 빠짐.
func _draw_cut(k: float) -> void:
	if not is_instance_valid(_stroke):
		return
	var head := _stroke.point(1.0)
	var tan := (head - _stroke.point(0.98)).normalized()
	var s := Vector2(_cut_size.x * lerpf(0.85, 1.2, sqrt(k)), _cut_size.y)
	draw_set_transform(head, tan.angle(), Vector2.ONE)
	var c := Color(data.cut_tint, 1.0 - smoothstep(0.6, 1.0, k))
	draw_texture_rect(data.cut_tex, Rect2(Vector2(-s.x * 0.12, -s.y * 0.5), s), false, c)
