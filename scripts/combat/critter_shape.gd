class_name CritterShape
extends RefCounted
## 그림이 없는 풀벌레를 꽃잎 붓으로 그린다 (SummonCritter에서 옮김, 그림 그대로).


static func draw(c: SummonCritter, a: float, flap: float) -> void:
	var petal := VfxTextures.get_texture(SkillVfxData.Shape.PETAL)
	if c.kind == SummonCritter.Kind.BUTTERFLY:  # 꽃잎 날개 두 쌍이 팔랑인다 (윗날개 → 아랫날개 순으로 그려진다)
		for side in [-1.0, 1.0]:
			var p0 := SummonCritter.part_progress(c._age, 0 if side < 0.0 else 1)
			var p1 := SummonCritter.part_progress(c._age, 2 if side < 0.0 else 3)
			var w := 26.0 * (0.55 + 0.45 * absf(flap))
			if p0 > 0.0:
				c.draw_set_transform(Vector2(side * 10.0, -2.0), side * 0.6, Vector2(w / 26.0, 1.0) * p0)
				c.draw_texture_rect(petal, Rect2(-13, -16, 26, 32), false, Color(c.color, 0.9 * a * p0))
			if p1 > 0.0:
				c.draw_set_transform(Vector2(side * 8.0, 9.0), side * 1.1, Vector2.ONE * p1)
				c.draw_texture_rect(petal, Rect2(-8, -10, 16, 20), false, Color(c.color.darkened(0.2), 0.85 * a * p1))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:  # 방아깨비: 몸통 → 뒷다리 차례
		var pb := SummonCritter.part_progress(c._age, 0)
		if pb > 0.0:
			c.draw_set_transform(Vector2.ZERO, PI * 0.5, Vector2(1.0 * pb, 0.45))
			c.draw_texture_rect(petal, Rect2(-14, -26, 28, 52), false, Color(0.35, 0.6, 0.25, 0.95 * a * pb))
		for side in [-1.0, 1.0]:
			var pl := SummonCritter.part_progress(c._age, 1 if side < 0.0 else 2)
			if pl <= 0.0:
				continue
			c.draw_set_transform(Vector2(side * 14.0, 10.0 + flap * side * 3.0), side * 0.9, Vector2(0.5, 0.9) * pl)
			c.draw_texture_rect(petal, Rect2(-8, -14, 16, 28), false, Color(0.3, 0.5, 0.2, 0.9 * a * pl))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
