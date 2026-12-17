class_name AllyArrivalFx
extends RefCounted
## 집 영웅 부름 나타남·물러감 (AllyFxData, 12-17): 부른 영웅 색 붓 고리 + (나타남만) 빛 기둥·번쩍 심 + 붓 연기.
## 짧은 붓 조각 층(PaintFlashLayer)에 그린다 — 코드 도형 없음, 금빛 없음 (금은 '무력화' 몫).

const L := PaintFlashLayer.Layer


## 고리 색: 영웅 휘두름 색 (순신 쪽빛·광개토 주황·세종 주황·사임당 보라 — 영웅이 제 색을 가짐), 알파는 자료.
static func ring_color(hero: HeroData, d: AllyFxData) -> Color:
	var c: Color = hero.attack.swing_color if hero and hero.attack else Color(0.9, 0.94, 1.0)
	return Color(c, d.ring_alpha)


static func play(at: Vector2, hero: HeroData, arriving: bool) -> bool:
	if not AllyFxData.enabled() or GameTime.clock.is_valid():
		return false
	var l := PaintFlashLayer.shared()
	if l == null:
		return false
	put(l, at, hero, arriving)
	return true


static func put(l: PaintFlashLayer, at: Vector2, hero: HeroData, arriving: bool) -> void:
	var d := AllyFxData.get_default()
	var k := 1.0 if arriving else d.exit_scale
	var r0 := d.ring_size.x * k
	var grow := d.ring_size.y / maxf(d.ring_size.x, 1.0) - 1.0
	l.put(L.FLOOR, d.ring_art, at, Vector2.ZERO, Vector2(r0, r0 * d.ring_squash), 0.0, grow, d.ring_time, ring_color(hero, d))
	if arriving:
		l.put(L.ADD, d.glow_art, at + Vector2(0, -d.pillar_size.y * 0.4), Vector2.ZERO, d.pillar_size, 0.0, 0.15,
			d.pillar_time, d.pillar_color)
		l.put(L.ADD, d.core_art, at, Vector2.ZERO, Vector2.ONE * d.core_size, 0.0, 0.5, d.core_time, d.core_color)
	for i in d.smoke_count:
		var a := TAU * (float(i) + VfxRng.f() * 0.5) / maxf(d.smoke_count, 1)
		var off := Vector2.from_angle(a) * Vector2(40.0, 18.0) * k
		l.put(L.TOP, d.smoke_art, at + off + Vector2(0, -30), Vector2(off.x * 0.8, -d.smoke_rise), Vector2.ONE * d.smoke_size * k,
			VfxRng.f() * TAU, 0.8, d.smoke_time, d.smoke_color)
