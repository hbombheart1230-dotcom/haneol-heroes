class_name HeroOverlap
extends RefCounted
## 영웅 발이 대장급 적 몸 그림 안에 드는지 (OverlapRimData, 메인 12-14). 판정은 싸게: check_time마다 한 번,
## 적 그림 칸(AnimatedSprite2D 지금 칸 — 2D 구운 칸이든 3D 화면 그림이든 같다)의 사각형에서 빈 가장자리를 덜어 낸 안쪽에 발이 있는지만.

var on: bool = false
var data: OverlapRimData
var _t: float = 0.0


func _init(d: OverlapRimData = null) -> void:
	data = d if d else OverlapRimData.get_default()


## delta만큼 흐른 뒤 겹침을 (간격마다) 다시 본다. 바뀌었으면 true.
func tick(delta: float, hero: Node2D) -> bool:
	if data.color.a <= 0.0 or hero == null or not hero.is_inside_tree():
		var was := on
		on = false
		return was
	_t -= delta
	if _t > 0.0:
		return false
	_t = data.check_time
	var now := _any(hero.global_position, hero.get_tree().get_nodes_in_group(Enemy.GROUP))
	var changed := now != on
	on = now
	return changed


func _any(foot: Vector2, enemies: Array) -> bool:
	for n in enemies:
		var e := n as Enemy
		if e == null or e.data == null or TierLookData.tier(e.data) < data.min_tier:
			continue
		if e.sprite and e.sprite.is_visible_in_tree() and inside(foot, picture_rect(e.sprite, float(e.get_meta(EnemySprite.ROOM, 1.0))), data):
			return true
	return false


## 지금 칸 그림의 전역 사각형 (없으면 빈 사각형). room = 늘 넓힌 칸의 배 (EnemySprite.ROOM): 그 빈 여백은 뺀다.
static func picture_rect(s: AnimatedSprite2D, room: float = 1.0) -> Rect2:
	if s == null or s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		return Rect2()
	var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame)
	if tex == null:
		return Rect2()
	var size := tex.get_size() / maxf(room, 1.0)
	var tl := s.offset - (size * 0.5 if s.centered else Vector2.ZERO)
	return s.get_global_transform() * Rect2(tl, size)


## 발이 그림 사각형에서 가장자리 몫을 덜어 낸 안쪽에 있는지.
static func inside(foot: Vector2, r: Rect2, d: OverlapRimData) -> bool:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return false
	var inner := Rect2(r.position + Vector2(r.size.x * d.inset_side, r.size.y * d.inset_top),
		Vector2(r.size.x * (1.0 - 2.0 * d.inset_side), r.size.y * (1.0 - d.inset_top - d.inset_bottom)))
	return inner.has_point(foot)
