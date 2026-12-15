class_name FlagArt
extends RefCounted
## 세운 깃발 그림 (EnemyArt가 부름, 서 있기만 하는 오라 적): 붓 획 깃대 + 붓 깃폭 + 문장. 도형·빨강 없이 붓 그림만.
## FlagArtData가 있으면 우두머리 깃발처럼 (먹 테두리 깃폭 + 한지빛 문장, 크게), 없으면 예전 한지빛 노보리 (메인 12-10).
## 그리기 묶음: 깃폭 붓(STROKE) → 깃대·가로대(STREAK) → 문장(CRESCENT·DOT) — 같은 그림끼리 이어 그려 묶음이 늘지 않게.


static func draw(e: Enemy, r: float) -> void:
	var hit := e.flash_left() > 0.0
	var fa: FlagArtData = e.data.aura.flag_art if e.data and e.data.aura else null
	var u := r * 2.6 * (fa.scale if fa else 1.0)
	var pole := Color(1, 1, 1) if hit else Ink.INK
	var cloth := Rect2(u * 0.08, -u * 2.9, u * 1.05, u * 2.0)
	var seed := float(e.get_instance_id() % 97)
	if fa == null:
		_stroke(e, InkPaint.STREAK, Vector2(0, r * 0.6), Vector2(0, -u * 3.0), u * 0.22, pole)
		InkPaint.brush_fill(e, cloth, Color(1, 1, 1) if hit else Color(0.9, 0.86, 0.76), seed, 4)
		_stroke(e, InkPaint.STREAK, Vector2(0, -u * 2.95), Vector2(u * 1.2, -u * 2.95), u * 0.16, pole)  # 가로대
		InkPaint.ring(e, cloth.get_center(), u * 0.36, Color(Ink.INK, 0.9))  # 문장
		return
	var g := u * fa.edge_k
	InkPaint.brush_fill(e, cloth.grow(g), Color(1, 1, 1) if hit else fa.edge, seed, 5)  # 먹 테두리 (영웅과 겹쳐도 깃폭 모양이 보이게)
	InkPaint.brush_fill(e, cloth, Color(1, 1, 1) if hit else fa.cloth, seed + 3.0, 4)
	_stroke(e, InkPaint.STREAK, Vector2(0, r * 0.6), Vector2(0, -u * 3.0), u * 0.16, pole)
	_stroke(e, InkPaint.STREAK, Vector2(-u * 0.04, -u * 2.95), Vector2(u * 1.22, -u * 2.95), u * 0.13, pole)  # 가로대
	var c := cloth.get_center() + Vector2(0, -u * 0.15)
	var s := u * fa.crest_k
	InkPaint.stamp(e, InkPaint.CRESCENT, c, -0.5, Vector2(s, s * 0.8), fa.crest)  # 문장: 초승달 붓 획
	InkPaint.stamp(e, InkPaint.DOT, c + Vector2(-s * 0.12, s * 0.05), 0.0, Vector2(s * 0.34, s * 0.34), fa.crest)  # 가운데 먹 방울


static func _stroke(e: Enemy, tex: Texture2D, a: Vector2, b: Vector2, thick: float, c: Color) -> void:
	var d := b - a
	e.draw_set_transform(a, d.angle(), Vector2.ONE)
	e.draw_texture_rect(tex, Rect2(0.0, -thick * 0.5, d.length(), thick), false, c)
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
