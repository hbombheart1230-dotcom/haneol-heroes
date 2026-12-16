class_name AllyHeroLook
extends RefCounted
## 불려 온 영웅 나타남·물러감 모습 시험 (12-16 안 가·나·라, HomeSummonData.ally_look — 통합 아님, 끄면 AllyHero가 만들지 않는다).
## 예전: 다 그려진 몸이 한 번에 놓이고(먹 번짐만), 물러갈 땐 서 있는 자세 그대로 미끄러지며 흐려졌다 (정지 그림 문제).
## 가: 3D 몸 그림(ink_live)이 머리부터 붓으로 칠해지고, 물러갈 땐 마른 붓처럼 갉아진다.
## 나·라: 나타날 때 발밑 먼지 + 붓 고리(0.15초), 물러갈 땐 실제로 달려(달리기 동작) 나가며 발치 먼지.
## 판정·피해·박자 그대로: 몸은 무적, 물러가는 시간(ally_exit_time)도 그대로.

var ally: AllyHero
var look: AllyLookData
var _dust: GPUParticles2D
## 나타난 자리 (붓 고리).
var _at := Vector2.ZERO


func _init(owner_ally: AllyHero, p_look: AllyLookData) -> void:
	ally = owner_ally
	look = p_look


func on_spawn() -> void:
	_at = ally.body.global_position
	_apply(0.0, 0.0)
	AllyLook.burst(ally, look, _at - ally.global_position + Vector2(0, 10), Vector2.UP)


## 물러가기 시작: 몸의 물리(걷기·휘두름)를 멈추고 (길은 AllyHero가 예전과 같게 옮긴다) 발치 먼지를 켠다.
func on_exit(dir: Vector2) -> void:
	ally.body.set_physics_process(false)
	running(dir)
	_dust = AllyLook.emitter(look, look.part_amount * 2)
	ally.add_child(_dust)
	_dust.emitting = true


## 물러가는 동안 매 틱: 휘두르던 동작을 끊고 걷기 입력만 남겨 그림이 달리기 동작을 돈다 (움직임은 AllyHero가).
func running(dir: Vector2) -> void:
	ally.body.set_move_input(dir)
	var view := ally.body.get_node_or_null("PlayerView")
	if view:
		view.set("_oneshot_left", 0.0)
		view.set("_hold_left", 0.0)


## 매 프레임: age = 나타난 뒤 초, exit_k = 물러감 진행 (0 → 1, 아니면 -1).
func tick(age: float, exit_k: float) -> void:
	if not is_instance_valid(ally.body):
		return
	var er := clampf((exit_k - (1.0 - look.dry_time / maxf(ally.data.ally_exit_time, 0.01))) / maxf(look.dry_time / maxf(ally.data.ally_exit_time, 0.01), 0.01), 0.0, 1.0) if exit_k >= 0.0 else 0.0
	_apply(AllyLook.reveal_of(age, look), er)
	if _dust:
		_dust.position = ally.body.global_position - ally.global_position + Vector2(0, 8)
		_dust.rotation = (-ally.body.facing).angle()


func draw() -> void:
	var age := ally._age
	AllyLook.ring(ally, look, _at - ally.global_position + Vector2(0, 10), age)


func _apply(reveal: float, erode: float) -> void:
	var view := ally.body.get_node_or_null("PlayerView") if is_instance_valid(ally.body) else null
	var raw: Variant = view.get("_sprite") if view else null
	var spr := raw as CanvasItem if is_instance_valid(raw) else null
	var m := spr.material as ShaderMaterial if spr else null
	if m == null:
		return
	m.set_shader_parameter("reveal", reveal)
	m.set_shader_parameter("erode", erode)
