class_name SealSlamFx
extends Node2D
## 정복자의 옥새가 땅에 닿는 순간 (메인 12-27 "이미 다 놓인 판처럼 나타나"): 가장자리에서 짧은 흙먼지와 가는 금 셋이 밖으로 퍼진다.
## 새 그림 없음: 먼지는 GroundDust, 금은 뇌진격의 금 (quake_earth). 그리기 둘. 옥새의 자식이라 함께 걷힌다.

const EARTH: EarthCrackData = preload("res://data/vfx/skill/gw_earth/quake_earth.tres")
const GROW := 0.07   ## 금이 다 퍼지는 시간 (초)
const STAY := 0.3    ## 그 뒤 버티고 걷히는 시간
const FADE := 0.25
const WIDE := 15.0   ## 금의 굵기 (px)
const JOINTS := 5
const WAYS := [Vector2(-1.0, 0.35), Vector2(0.55, 1.0), Vector2(1.0, -0.3)]  ## 금이 떠나는 가장자리 (반 변의 몫). 영웅이 선 위쪽은 비운다
const PUFFS := [Vector2(-1.0, 0.1), Vector2(1.0, 0.2), Vector2(-0.45, 1.0), Vector2(0.5, 1.0)]

var paths: Array[PackedVector2Array] = []
var _t := 0.0


static func spawn(seal: Node2D, size: float) -> SealSlamFx:
	var fx := SealSlamFx.new()
	fx.show_behind_parent = true  # 금은 옥새 밑에서 나온다
	var half := size * 0.5
	for w: Vector2 in WAYS:
		var out := w.normalized().rotated(VfxRng.range_f(-0.25, 0.25))
		var from := w * half * 0.94
		var far := size * VfxRng.range_f(0.32, 0.48)
		var pts := PackedVector2Array()
		for j in JOINTS + 1:
			var jag := VfxRng.range_f(-6.0, 6.0) if j > 0 else 0.0
			pts.append(from + out * far * j / JOINTS + out.orthogonal() * jag)
		fx.paths.append(pts)
	seal.add_child(fx)
	var dust := GroundDust.new()
	fx.add_child(dust)
	for p: Vector2 in PUFFS:
		dust.pop(p * half, p.normalized(), size * 0.17)
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= GROW + STAY + FADE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var tint := Color(EARTH.tint, EARTH.tint.a * (1.0 - clampf((_t - GROW - STAY) / FADE, 0.0, 1.0)))
	var shown := clampf(_t / GROW, 0.0, 1.0) * JOINTS
	var s := BrushStrip.new()
	for pts in paths:
		s.cut()
		for j in JOINTS + 1:
			var f := minf(j, shown)
			var i := clampi(int(f), 0, JOINTS - 1)
			var n := (pts[i + 1] - pts[i]).normalized().orthogonal() * WIDE * 0.5 * lerpf(1.0, 0.25, f / JOINTS)
			var at := pts[i].lerp(pts[i + 1], f - i)
			s.pair(at - n, at + n, f / JOINTS, tint, tint)
			if j >= shown:
				break
	s.flush(self, EARTH.crack_tex)
