class_name SpawnWarning
extends Node2D
## 적 등장 예고: 그 자리에 먹 번짐 원이 퍼진 뒤 time초 뒤 done을 부른다 (그동안 적은 없다 → 맞지 않음).
## 그림은 CombatFeelData.spawn_warn_art (없으면 붓 고리 ring_art).

var time: float = 0.6
var done: Callable
var _t: float = 0.0
var _seed: float = 0.0


func _ready() -> void:
	_seed = VfxRng.f() * TAU
	visible = Feedback.feel_data().spawn_warn_on  # 끄면 박자만 (그림 없음, CombatFeelData.spawn_warn_on)
	# z는 0 그대로: z -1이면 무대 바닥(Arena, z 0) 아래에 묻혀 안 보인다. 적 몸 아래는 EnemySpawner가 맨 앞 자식으로 둬서.


func _physics_process(delta: float) -> void:
	_t += delta
	if visible:
		queue_redraw()
	if _t >= time:
		set_physics_process(false)
		if done.is_valid():
			done.call()
		queue_free()


func _draw() -> void:
	var feel := Feedback.feel_data()
	var tex: Texture2D = feel.spawn_warn_art if feel.spawn_warn_art else feel.ring_art
	var k := clampf(_t / maxf(time, 0.001), 0.0, 1.0)
	var size := feel.spawn_warn_size * (0.45 + 0.55 * k)
	var col := Color(Ink.INK, 0.25 + 0.5 * k)
	if tex:
		draw_set_transform(Vector2.ZERO, _seed + k * 0.6, Vector2(1.0, 0.55))  # 바닥에 눕힌 원
		draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# 그림이 없을 때만 (지금 자료엔 늘 있음): 기본 원 대신 끊긴 붓 호 셋 (메인 12-17 '기본 도형 없음')
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		for i in 3:
			var a0 := _seed + k * 0.6 + TAU * float(i) / 3.0
			InkPaint.arc(self, Vector2.ZERO, size * 0.4, a0, a0 + TAU / 3.0 * 0.75, 6.0, col, 8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
