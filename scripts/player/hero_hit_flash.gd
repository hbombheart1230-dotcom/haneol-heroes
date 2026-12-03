class_name HeroHitFlash
extends Node2D
## 영웅이 맞은 순간 몸 위에 한지색 실루엣을 잠깐 덮는다 (HeroFlinch.flash_k, 색은 HeroFlinchData.flash_color).
## 몸 재질은 건드리지 않는다 (3D 먹 셰이더와 겹치지 않게, EvadeRim과 같은 방식) — 지금 칸을 실루엣 셰이더로 한 번 더 그린다.
## 번쩍이는 동안만 그린다 (그 밖에는 그리기 0).

const SHADER := preload("res://shaders/silhouette.gdshader")

var player: Player
var sprite: AnimatedSprite2D


func _init(p: Player = null, s: AnimatedSprite2D = null) -> void:
	player = p
	sprite = s
	var m := ShaderMaterial.new()
	m.shader = SHADER
	material = m


func _process(_delta: float) -> void:
	if sprite != null and not is_instance_valid(sprite):
		queue_free()
		return
	if visible_now() or _drawn:
		queue_redraw()


var _drawn: bool = false


func visible_now() -> bool:
	return player != null and player.flinch.flash_k() > 0.0 and not player.is_dead()


func _draw() -> void:
	_drawn = false
	if not visible_now() or sprite == null or sprite.sprite_frames == null or not sprite.visible:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var d := player.flinch.data
	var col := Color(d.flash_color, d.flash_alpha * player.flinch.flash_k())
	draw_set_transform(sprite.position, sprite.rotation, sprite.scale)
	draw_texture(tex, sprite.offset - (tex.get_size() * 0.5 if sprite.centered else Vector2.ZERO), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_drawn = true
