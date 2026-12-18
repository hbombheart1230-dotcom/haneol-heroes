class_name BigHitFeel
extends RefCounted
## 큰 한 방 맞는 느낌 (BigHitFeelData, 기본 꺼짐): HeroBadge가 체력이 줄 때 on_hp를 부르고, 체력 띠 위에 draw로 깎인 몫을 그린다.
## 흔들림·멈춤·느려짐은 Feedback.instance·GameTime으로 (멈춤 끔 설정이면 멈춤·느려짐 없음).

var data: BigHitFeelData
## 깎인 몫 (체력 몫 0~1): from(맞기 전) → to(맞은 뒤), 그 뒤 흐른 시간.
var from_frac := 1.0
var to_frac := 1.0
var t := 99.0


func _init(d: BigHitFeelData = null) -> void:
	data = d if d else BigHitFeelData.get_default()


## 체력이 old → new (최대 mx)로 줄었다. 큰 한 방이면 true (깎인 몫·흔들림·멈춤을 건다).
func on_hp(old: int, new: int, mx: int) -> bool:
	if not data.enabled or mx <= 0 or new >= old:
		return false
	if float(old - new) / mx < data.min_frac:
		return false
	if data.lost_chunk:
		from_frac = maxf(float(old) / mx, from_frac if t < data.lost_hold + data.lost_drain else 0.0)  # 이어 맞으면 처음 자리부터
		to_frac = float(new) / mx
		t = 0.0
	_jolt()
	return true


func tick(delta: float) -> void:
	t += delta


## 지금 띠에 남아 있는 깎인 몫의 오른쪽 끝 (몫 0~1). 없으면 -1.
func lost_end() -> float:
	if not data.enabled or not data.lost_chunk or t >= data.lost_hold + data.lost_drain:
		return -1.0
	var k := 1.0 if t < data.lost_hold else 1.0 - (t - data.lost_hold) / maxf(data.lost_drain, 0.01)
	return lerpf(to_frac, from_frac, clampf(k, 0.0, 1.0))


## 체력 띠 r 위에 깎인 몫 (한지색) + 맞은 순간 둘레 번쩍.
func draw(c: CanvasItem, r: Rect2) -> void:
	var e := lost_end()
	if e < 0.0:
		return
	var x0 := r.position.x + r.size.x * to_frac
	var x1 := r.position.x + r.size.x * e
	if x1 > x0:
		var chunk := Rect2(x0, r.position.y + 2.0, x1 - x0, r.size.y - 4.0)
		if chunk.size.x >= chunk.size.y * 0.8:  # 붓 획 (네모 없음)
			c.draw_texture_rect(InkPaint.BAR_FILL, chunk, false, data.lost_color)
		else:  # 아주 짧으면 붓머리가 찌그러지니 먹 번짐 (검토 20e2a0cb)
			InkPaint.wash_rect(c, chunk, data.lost_color)
	if t < data.lost_flash:
		InkPaint.wash_rect(c, Rect2(r.position - Vector2(4, 4), r.size + Vector2(8, 8)), Color(data.lost_color, data.lost_color.a * 0.5 * (1.0 - t / data.lost_flash)))  # 먹 번짐 번쩍 (네모 테두리 없음)


func _jolt() -> void:
	var fb := Feedback.instance
	if fb == null or not is_instance_valid(fb):
		return
	if data.shake_stop:
		fb.add_trauma(data.trauma)
	if not fb.is_inside_tree() or not ParryFx.stop_allowed(fb):
		return
	if data.slow:  # 긴 느려짐 먼저, 짧고 센 멈춤은 그 안에 (GameTime이 안쪽 멈춤으로 건다)
		GameTime.stop_world(fb.get_tree(), data.slow_time, data.slow_scale, 0.0, true, 0.0, &"big_hit_slow")
	if data.shake_stop:
		GameTime.stop_world(fb.get_tree(), data.stop_time, data.stop_scale, 0.0, true, 0.0, &"big_hit_stop")
