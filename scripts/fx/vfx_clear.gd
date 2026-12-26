class_name VfxClear
extends Node
## 한 자리에 남은 기술 그림을 서둘러 걷는다 (32 짝패 '피어난 그림': 화폭의 먹이 꽃으로 바뀐다). 고른 그림(datas)만, center에서 near 안의 것만.
## 그림의 시간을 빨리 감아 secs초 만에 제 끝에 닿게 한다. 되감지 않는다: 붓이 그어지는 단계(StrokeReveal)로 돌아가면 다시 그려진다 (독립 검토 12-26).
## 걷는 동안 같은 자리에 새로 나온 그림도 걷는다 (마지막 타의 먹이 한 틱 늦게 터질 수 있다). 피해·판정과 상관없다.

var _datas: Array
var _center: Vector2
var _near: float
var _secs: float
var _t := 0.0
var _items: Array[Dictionary] = []  ## {it 그림, rate 더 감는 빠르기}


static func hurry(datas: Array, center: Vector2, near: float, secs: float) -> VfxClear:
	var f := Feedback.instance
	if f == null or f.decals == null:
		return null
	var n := VfxClear.new()
	n._datas = datas
	n._center = center
	n._near = near
	n._secs = maxf(secs, 0.01)
	f.decals.add_child(n)
	n._find(f.decals)
	return n


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_t += delta
	for e in _items:
		var it: Dictionary = e["it"]
		if float(it["t"]) >= float(it["life"]):  # 이미 끝난 것은 건드리지 않는다
			continue
		it["t"] = minf(float(it["t"]) + delta * float(e["rate"]), float(it["life"]))
	if _t <= _secs:
		_find(get_parent() as VfxDecals)
	elif _t > _secs * 2.0 + 0.05:
		queue_free()


func _find(d: VfxDecals) -> void:
	if d == null:
		return
	for list: Array in [d._items, d.pieces._sets, d.ground._items]:
		for it: Dictionary in list:
			if not _datas.has(it.get("data")) or (it["pos"] as Vector2).distance_to(_center) > _near:
				continue
			if not _items.any(func(e: Dictionary) -> bool: return is_same(e["it"], it)):
				_items.append({"it": it, "rate": rate(float(it["t"]), float(it["life"]), _secs)})


## 제 빠르기에 더해 감을 빠르기 (secs초 뒤에 수명 끝). 이미 더 빨리 끝나면 0.
static func rate(t: float, life: float, secs: float) -> float:
	return maxf((life - t) / secs - 1.0, 0.0)
