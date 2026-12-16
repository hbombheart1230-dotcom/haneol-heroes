class_name ReelWord
extends Node2D
## 휘청 붓글씨 (ReelLook): 대장 머리 오른쪽 위에 '휘청'이 붓으로 그어지고(ink_stroke reveal) → 머물고 → 휘청 끝에 마르며 사라진다.
## 먹 그림자 한 장 + 한지빛 글 한 장 (같은 재질·같은 그림 → 그리기 호출 2). 대장을 따라가되 돌지 않는다.

var boss: Enemy
var life := 1.0
var age := 0.0
var d: ReelLookData
var _mat: ShaderMaterial


static func spawn(e: Enemy, secs: float, look: ReelLookData) -> void:
	var host := e.get_parent()
	if host == null:
		return
	for c in host.get_children():  # 이전 글이 남았으면 걷는다
		if c is ReelWord and (c as ReelWord).boss == e:
			c.queue_free()
	var w := ReelWord.new()
	w.boss = e
	w.life = secs
	w.d = look
	w.z_index = 40
	host.add_child(w)
	w._place()


func _ready() -> void:
	StrokeReveal.attach(self, Vector2.RIGHT)
	_mat = material as ShaderMaterial
	if _mat == null:  # 그어짐을 끈 측정 도구: 그냥 그린다
		return
	_mat.set_shader_parameter("ink", d.shadow_color)


func _process(delta: float) -> void:
	age += delta
	if age >= life or boss == null or not is_instance_valid(boss):
		queue_free()
		return
	_place()
	if _mat:
		_mat.set_shader_parameter("reveal", StrokeReveal.progress(age, d.write_time))
		var dry_from := life - d.dry_time
		_mat.set_shader_parameter("erode", clampf((age - dry_from) / maxf(d.dry_time, 0.001), 0.0, 1.0))
	queue_redraw()


func _place() -> void:
	var r := boss.body_radius * EnemySprite.look(boss)
	global_position = boss.global_position + Vector2(r * d.word_offset.x, r * d.word_offset.y)


func _draw() -> void:
	var t := d.word
	var h := d.word_height
	var w := h * float(t.get_width()) / maxf(float(t.get_height()), 1.0)
	var rect := Rect2(Vector2(-w * 0.5, -h * 0.5), Vector2(w, h))
	draw_texture_rect(t, Rect2(rect.position + d.shadow_px, rect.size), false, d.shadow_color)
	draw_texture_rect(t, rect, false, d.word_color)
