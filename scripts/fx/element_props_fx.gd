class_name ElementPropsFx
extends Node2D
## 방법 2 원소 소품 한 번 (ElementPropsData): 붓 그림 조각이 따로 튀어 솟았다 떨어지고, 고운 가루가 남아 흩날린다.
## 무리마다 CPUParticles2D 하나 (한 번 뿜기) = 그리기 호출 1. 게임 시간(멈춤에 같이 멈춤), 끝나면 스스로 풀림.

var data: ElementPropsData
var _t := 0.0


static func spawn(d: ElementPropsData, parent: Node, pos: Vector2, r: float) -> ElementPropsFx:
	if d == null or d.art == null or parent == null or not parent.is_inside_tree():
		return null
	var fx := ElementPropsFx.new()
	fx.data = d
	fx.z_index = d.z_index
	parent.add_child(fx)
	fx.global_position = pos
	var ring := r * d.ring_k
	if d.count > 0:
		fx.add_child(fx._burst(d.count, d.size_px, d.speed, d.gravity, d.life, d.spin, ring))
	if d.powder_count > 0:
		fx.add_child(fx._burst(d.powder_count, d.powder_size_px, d.powder_speed, d.powder_gravity, d.powder_life,
			d.spin * 0.5, ring * 1.3))
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.span() + 0.1:
		queue_free()


func _burst(n: int, size_px: Vector2, spd: Vector2, grav: float, life: float, spin: float, ring: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.texture = data.art
	var mat := CanvasItemMaterial.new()
	mat.particles_animation = true
	mat.particles_anim_h_frames = maxi(data.hframes, 1)
	mat.particles_anim_v_frames = maxi(data.vframes, 1)
	mat.particles_anim_loop = false
	p.material = mat
	p.anim_offset_max = 1.0  # 입자마다 아무 칸 하나 (조각 모양이 다 다르게)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = maxf(ring, 1.0)
	p.direction = Vector2.UP
	p.spread = data.spread_deg
	p.initial_velocity_min = spd.x
	p.initial_velocity_max = spd.y
	p.gravity = Vector2(0.0, grav)
	p.damping_min = 20.0
	p.damping_max = 60.0
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.angle_min = -180.0
	p.angle_max = 180.0
	var cell := maxf(data.art.get_width() / float(maxi(data.hframes, 1)), 1.0)
	p.scale_amount_min = size_px.x / cell
	p.scale_amount_max = size_px.y / cell
	var fade := Gradient.new()  # 다 보이다가 끝 30%에서 옅어짐 (마른 붓처럼 늦게)
	fade.set_color(0, data.color)
	fade.set_color(1, Color(data.color, 0.0))
	fade.add_point(0.7, data.color)
	p.color_ramp = fade
	p.emitting = true
	return p
