class_name BossHitDust
extends Node2D
## 맞는 순간 밀려나는 먼지 한 겹 (BossHitFx에서 나눔, 30). 몇 자리가 함께 터져도 그리기 하나 (네모는 RopeStrand.puff, 칠은 boss_hit_dust).
## 진한 먼지는 판정 끝에서 멈춘다: 넓은 먼지 속에 서 있어도 안 맞으면 어디가 위험한지 거꾸로 알려 준다 (메인 12-25).

const SHADER := preload("res://shaders/boss_hit_dust.gdshader")
const SEEN := 0.54  ## 가장 부푼 뭉치에서 눈에 보이는 반지름 ÷ dust_size

var d: BossHitData
var puffs: Array[Vector4] = []  # 자리, 반지름, 시작 때
var over := false  ## 몸 앞에 그리는 겹: 원의 앞쪽(아래) 반만
var _body: WeakRef
var _now := 0.0
var _strand := RopeStrand.new()


static func make(data: BossHitData) -> BossHitDust:
	var n := BossHitDust.new()
	n.d = data
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	n.material = m
	n.visible = false
	return n


## 큰 몸이 맞는 원을 다 가리는 거인: 먼지의 앞쪽 반을 몸 앞(적들 위, 영웅 아래)에 한 겹 더. 자리는 적들과 같은 층의 맨 끝.
static func front(data: BossHitData, body: Enemy) -> BossHitDust:
	var n := make(data)
	n.over = true
	n._body = weakref(body)
	body.get_parent().add_child(n)
	n.global_transform = Transform2D.IDENTITY
	return n


## 순수: 뭉치 가운데가 멈추는 자리 (반지름의 몫) — 부푼 끝이 판정 끝.
static func stop_at(data: BossHitData) -> float:
	return data.dust_to if data.dust_to > 0.0 else maxf(1.0 - SEEN * data.dust_size, minf(data.from, 0.5))


## 순수: 눈에 보이는 먼지의 끝 (반지름의 몫).
static func edge(data: BossHitData) -> float:
	return stop_at(data) + SEEN * data.dust_size


func add(at: Vector2, radius: float, when: float) -> void:
	puffs.append(Vector4(at.x, at.y, radius, when))
	visible = true


## 남은 자리 수.
func tick(now: float) -> int:
	_now = now
	if _body:
		z_index = PilsalPayoff.layer_of(_body.get_ref() as Enemy)  # 거인은 졸병보다 한 층 위 (HeroOcclusion), 영웅은 그 위
	puffs = puffs.filter(func(h: Vector4) -> bool: return now - h.w < d.dust_time)
	visible = not puffs.is_empty()
	queue_redraw()
	return puffs.size()


## 맞는 순간 가장 밝고 빽빽하게 확 밀려나고, 식으며 넓게 옅어진다. 뭉치마다 밑에 짙은 그늘을 먼저 깔아 밝은 바닥에서도 덩이로 읽힌다
## (밝은 먼지만 두면 모래 바닥에 묻히고 센 순간이 없었다, 이름 모르는 눈 12-25).
func _draw() -> void:
	_strand.clear()
	var p := d.palette
	var stop := stop_at(d)
	for low: bool in [true, false]:  # 그늘을 다 깐 뒤 밝은 것
		for h in puffs:
			var k := (_now - h.w) / d.dust_time
			if k <= 0.0 or k >= 1.0:
				continue
			var out := ease(k, 0.22)
			var fade := d.dust_alpha * (1.0 - smoothstep(0.25, 1.0, k))
			for i in d.dust:
				var a := TAU * i / d.dust + fposmod(h.x * 0.37 + h.y * 0.21, TAU)
				if over and sin(a) < -0.15:
					continue
				var far := lerpf(minf(d.from, stop), stop, out) * (0.86 + 0.14 * sin(i * 2.4))
				var up := d.dust_rise * out * (0.7 + 0.3 * cos(i * 1.7))
				var at := Vector2(h.x, h.y) + Vector2(cos(a), sin(a) * d.squash) * far * h.z
				var px := h.z * d.dust_size * lerpf(0.75, 1.15, out) * (0.8 + 0.2 * sin(i * 3.7))
				if low:
					_strand.puff(at + Vector2(0, px * 0.16), px * 1.18, Color(p.deep.lerp(p.ink, 0.35), fade * 0.5))
				else:
					var warm := p.core.lerp(p.hot, 0.45 * (1.0 - smoothstep(0.0, 0.2, k))).lerp(p.body, smoothstep(0.2, 0.8, k))
					_strand.puff(at - Vector2(0, h.z * up + px * 0.1), px, Color(warm, fade * 0.62))  # 겹쳐서 한 구름으로 (진하면 낱낱의 솜뭉치로 보였다)
	_strand.flush(self)
