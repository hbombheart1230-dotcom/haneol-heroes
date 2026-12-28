class_name CraneWing
extends Node2D
## 학익진 포탄의 물기둥 (33): Pillars 노드 하나, 배 위 · 적·영웅 몸 아래 (한 그림이라 묶임). 판정과 무관 — AllyShow의 시간 u와 화면을 읽기만 한다
## (느슨한 타입: 순환 참조를 만들지 않게). 배 물길은 CraneWingPainter가 AllyWake로 그린다.

var show: Node2D
var d: CraneWingData
var reds: SetPieceReds
## 물기둥 [자리, 닿는 때, 크기] (CraneWingPainter.begin이 채운다).
var pillars: Array = []
var _pil := Node2D.new()
var _drawn := false


func _init(owner_show: Node2D, data: CraneWingData) -> void:
	show = owner_show
	d = data
	name = "CraneWing"
	z_as_relative = false
	z_index = 0
	_pil.name = "Pillars"
	_pil.z_as_relative = false
	_pil.z_index = 0
	_pil.draw.connect(_draw_pillars)


## 물기둥은 배 위·몸 아래: 배 층(AllyShow의 Hull)이 다 붙은 뒤에 같은 z로 뒤따라 붙인다.
func _ready() -> void:
	show.add_child.call_deferred(_pil)


## 붙기 전에 장면이 먼저 사라지면 물기둥 노드를 직접 치운다 (홀로 남지 않게).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_pil) and _pil.get_parent() == null:
		_pil.free()


func _physics_process(_delta: float) -> void:
	if show == null:
		return
	if show.active() or _drawn:
		_drawn = show.active()
		_pil.queue_redraw()


func _draw_pillars() -> void:
	if not show.active() or d.pillar_tex == null:
		return
	var cell := d.pillar_tex.get_size() / Vector2(3, 2)
	reds.look()
	for n in pillars.size():
		var p: Array = pillars[n]
		var f := CraneWingPlan.pillar_cell(d, show.u - p[1])
		if f < 0:
			continue
		var s: float = p[2] * reds.squat(n, p[0], p[2] * 0.8)
		_pil.draw_texture_rect_region(d.pillar_tex, Rect2(p[0] - Vector2(s * 0.5, s * 0.92), Vector2(s, s)), Rect2(Vector2(f % 3, f / 3) * cell, cell))
		show.stamps += 1
