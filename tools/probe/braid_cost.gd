extends SceneTree
## 해룡참 많이 그림 계산 시간 (32): 용 넷을 따로 그리던 예전 방식과 꽈배기 하나의 _draw 시간. 한 틀 평균·최고 (µs).
## godot --headless --path . -s res://tools/probe/braid_cost.gd


class OldOne extends InkDragonFx:
	static var us: int = 0

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var u := Time.get_ticks_usec()
		super()
		us += Time.get_ticks_usec() - u


class NewOne extends YiDragonBraid:
	static var us: int = 0

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var u := Time.get_ticks_usec()
		super()
		us += Time.get_ticks_usec() - u


func _initialize() -> void:
	_run()


func _setup(fx: InkDragonFx) -> void:
	fx.data = YiFinisherFrame.get_default().clean_dragon
	fx.size_k = 1.3
	fx.reach = 224.0
	root.add_child(fx)


func _run() -> void:
	await process_frame
	for n in [2, 3, 4]:
		var olds: Array[OldOne] = []
		for i in n:
			var o := OldOne.new()
			_setup(o)
			olds.append(o)
		var b := NewOne.new()
		b.braid = YiBraidData.get_default()
		b.n = n
		_setup(b)
		var sum := [0, 0]
		var top := [0, 0]
		for f in 300:
			var t := 0.02 + 0.76 * (f % 30) / 30.0  # 무는 때와 마르는 동안까지 (33)
			for o in olds:
				o._t = t
			b._t = t
			OldOne.us = 0
			NewOne.us = 0
			await process_frame
			await process_frame
			sum[0] += OldOne.us
			sum[1] += NewOne.us
			top[0] = maxi(top[0], OldOne.us)
			top[1] = maxi(top[1], NewOne.us)
		print("[braid-cost] 용 %d: 예전 평균 %.0f 최고 %d · 꽈배기 평균 %.0f 최고 %d (µs, 두 틀 합)" % [n, sum[0] / 300.0, top[0], sum[1] / 300.0, top[1]])
		for o in olds:
			o.free()
		b.free()
	quit()
