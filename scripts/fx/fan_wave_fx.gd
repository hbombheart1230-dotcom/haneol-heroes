class_name FanWaveFx
extends Node2D
## 부채 파도 그림 (FanWaveData): 붓 파도 마루 여럿이 부채 둘레에 나란히 서서(물결 앞줄) 몸 앞 start_px에서 닿는 끝까지 커지며 나간 뒤 옅어진다.
## 한 노드가 같은 그림을 여러 번 그려 그리기 호출이 하나로 묶인다. 시간은 _process (멈춤·느린 시간 그대로 따름).

var data: FanWaveData
var dir: Vector2 = Vector2.RIGHT
var reach: float = 200.0
var count: int = 5
## 금 갈래마다 (radial만): x = 겨눈 쪽에서 돈 각도, y = 길이 몫, z = 굵기 몫, w = 1 또는 -1 (그림 위아래 뒤집기). spawn에서 한 번 정한다.
var cracks: Array[Vector4] = []
var _t: float = 0.0


static func spawn(ctx: SkillContext, d: FanWaveData, center: Vector2, p_dir: Vector2, p_reach: float, level: int) -> FanWaveFx:
	if d == null or d.art == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := FanWaveFx.new()
	fx.data = d
	fx.dir = p_dir.normalized()
	fx.reach = p_reach
	fx.count = maxi(d.crests + (SkillRows.many_of(level) if SkillRows.packed(level) else maxi(level, 0)), 1)
	if d.crack_max > 0:
		fx.count = mini(fx.count, d.crack_max)
	if d.radial:
		fx.cracks = crack_layout(d, fx.count)
	fx.z_index = 5  # 기술 그림 층 (FxLayer와 같음): 4타 동안 영웅(hero_over_fx)은 그 위
	ctx.add_to_world(fx, center)
	StrokeReveal.attach(fx)  # 붓 획 그어짐 (12-16 '가')
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.wave_time + data.fade_time:
		queue_free()
		return
	StrokeReveal.update(self, _t, data.wave_time + data.fade_time)
	queue_redraw()


## 0~1: 마루가 나아간 정도 (빨리 나가 끝에서 느려짐).
func progress() -> float:
	return StrokeReveal.progress(_t, data.wave_time)


func _draw() -> void:
	var tex := data.art
	var k := progress()
	var fade := clampf(1.0 - (_t - data.wave_time) / maxf(data.fade_time, 0.001), 0.0, 1.0)
	var half := deg_to_rad(data.deg) * 0.5
	var dist := lerpf(data.start_px, reach - data.crest_size.x * 0.25, k)
	var sc := lerpf(data.crest_start_scale, 1.0, k)
	var col := Color(data.tint, data.tint.a * fade * minf(_t / 0.04, 1.0))
	if data.radial:
		_draw_cracks(tex, k, col)
		return
	for i in count:
		var a := dir.angle() + lerpf(-half, half, (i + 0.5) / float(count))
		var size := data.crest_size * sc
		draw_set_transform(Vector2.from_angle(a) * dist, a + PI * 0.5, Vector2.ONE)  # 긴 쪽이 부채 둘레, 마루 꼭대기가 바깥 = 펴지는 물결 앞
		draw_texture_rect(tex, Rect2(-size * 0.5, size), false, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 금 가르기 (FanWaveData.radial): 갈래마다 몸 앞 start_px에서 바깥으로, 그림 왼쪽부터 닿는 끝까지 드러난다 (늘이지 않고 잘라 보임).
## 갈래 자리·길이·굵기·뒤집기는 cracks (crack_layout).
func _draw_cracks(tex: Texture2D, k: float, col: Color) -> void:
	var full := maxf(reach - data.start_px, 1.0)
	var h := data.crest_size.y * lerpf(data.crest_start_scale, 1.0, k)
	var ts := tex.get_size()
	var src := Rect2(0.0, 0.0, ts.x * k, ts.y)
	var ink := Color(data.ink_under, data.ink_under.a * col.a)
	for pass_i in 2:
		if pass_i == 0 and data.ink_under.a <= 0.0:
			continue
		var hh := h * (data.ink_width if pass_i == 0 else 1.0)
		for c in cracks:
			_crack(tex, src, c, full * c.y * k, hh * c.z, ink if pass_i == 0 else col)
	if data.accent_tint.a > 0.0 and not cracks.is_empty():  # 가운데 금 위 가는 덧색 금 (같은 그림이라 묶여 그리기 그대로)
		var c := cracks[cracks.size() / 2]
		_crack(tex, src, c, full * c.y * k, h * data.accent_width, Color(data.accent_tint, data.accent_tint.a * col.a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _crack(tex: Texture2D, src: Rect2, c: Vector4, length: float, hh: float, col: Color) -> void:
	var a := dir.angle() + c.x
	draw_set_transform(Vector2.from_angle(a) * data.start_px, a, Vector2(1.0, c.w))
	draw_texture_rect_region(tex, Rect2(0.0, -hh * 0.5, length, hh), src, col)


## 금 갈래 자리 (radial). 흔들기 없으면 예전 그대로: 부채에 고르게, 가운데가 가장 길고 바깥은 0.85배.
## crack_jitter > 0 (둘레 들쭉날쭉 금): 둘레(360°)면 판마다 전체를 아무 각도로 돌리고 갈래마다 칸 안에서 어긋나게, 길이·굵기·뒤집기도 갈래마다 (VfxRng = 그림 난수 줄).
## 가장 긴 하나(가운데 = 덧색 금 자리)는 늘 닿는 끝까지.
static func crack_layout(d: FanWaveData, n: int) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var half := deg_to_rad(d.deg) * 0.5
	var spin := VfxRng.range_f(-PI, PI) if d.crack_jitter > 0.0 and d.deg >= 360.0 else 0.0  # 둘레만 (부채는 겨눈 쪽 그대로)
	for i in n:
		var f := (i + 0.5) / float(n)
		if d.crack_jitter <= 0.0:
			out.append(Vector4(lerpf(-half, half, f), 1.0 - 0.15 * absf(f * 2.0 - 1.0), 1.0, 1.0))
			continue
		var j := VfxRng.range_f(-d.crack_jitter, d.crack_jitter) / float(n)
		var len_k := 1.0 if i == n / 2 else VfxRng.range_f(d.crack_len_min, 1.0)
		var w := 1.0 + VfxRng.range_f(-d.crack_width_spread, d.crack_width_spread)
		out.append(Vector4(spin + lerpf(-half, half, f + j), len_k, w, 1.0 if VfxRng.f() < 0.5 else -1.0))
	return out
