class_name FanWaveFx
extends Node2D
## 부채 파도 그림 (FanWaveData): 붓 파도 마루 여럿이 부채 둘레에 나란히 서서(물결 앞줄) 몸 앞 start_px에서 닿는 끝까지 커지며 나간 뒤 옅어진다.
## 한 노드가 같은 그림을 여러 번 그려 그리기 호출이 하나로 묶인다. 시간은 _process (멈춤·느린 시간 그대로 따름).

var data: FanWaveData
var dir: Vector2 = Vector2.RIGHT
var reach: float = 200.0
var count: int = 5
var _t: float = 0.0


static func spawn(ctx: SkillContext, d: FanWaveData, center: Vector2, p_dir: Vector2, p_reach: float, level: int) -> FanWaveFx:
	if d == null or d.art == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := FanWaveFx.new()
	fx.data = d
	fx.dir = p_dir.normalized()
	fx.reach = p_reach
	fx.count = maxi(d.crests + maxi(level, 0), 1)
	fx.z_index = 5  # 기술 그림 층 (FxLayer와 같음): 4타 동안 영웅(hero_over_fx)은 그 위
	ctx.add_to_world(fx, center)
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.wave_time + data.fade_time:
		queue_free()
		return
	queue_redraw()


## 0~1: 마루가 나아간 정도 (빨리 나가 끝에서 느려짐).
func progress() -> float:
	var k := clampf(_t / maxf(data.wave_time, 0.001), 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 2.0)


func _draw() -> void:
	var tex := data.art
	var k := progress()
	var fade := clampf(1.0 - (_t - data.wave_time) / maxf(data.fade_time, 0.001), 0.0, 1.0)
	var half := deg_to_rad(data.deg) * 0.5
	var dist := lerpf(data.start_px, reach - data.crest_size.x * 0.25, k)
	var sc := lerpf(data.crest_start_scale, 1.0, k)
	var col := Color(data.tint, data.tint.a * fade * minf(_t / 0.04, 1.0))
	for i in count:
		var a := dir.angle() + lerpf(-half, half, (i + 0.5) / float(count))
		var size := data.crest_size * sc
		draw_set_transform(Vector2.from_angle(a) * dist, a + PI * 0.5, Vector2.ONE)  # 긴 쪽이 부채 둘레, 마루 꼭대기가 바깥 = 펴지는 물결 앞
		draw_texture_rect(tex, Rect2(-size * 0.5, size), false, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
