class_name BandMarkFx
extends RefCounted
## 띠 표시(BossMark BAND)가 터질 때 그 적의 띠 그림을 띠를 따라 한 번 긋는다 (12-22 메인): 예전엔 가운데에 그림 한 장뿐이거나 아무것도
## 없어서, 돌진·찌르기 양옆 띠(lane_flanks)에 맞아도 까닭이 안 보였다. 겉모습만 — 판정·예고 그대로.
## 넓은 띠는 줄 몇 개로 나눠 폭을 채운다 (줄 폭의 합 = 띠 폭이라 밖으로 안 넘침). 몸 아래 바닥 층, 짧게.

## 줄 하나의 바라는 폭(px)과 최대 줄 수 (CombatFeelData.max_strips 12: 양옆 띠 둘 × 4 = 8). 넓은 줄은 붓 획이 뭉툭하게 눌려
## 나무·열쇠처럼 보였다 (첫 판 110, 12-22) — 길고 가는 줄로.
const LANE_W := 80.0
const LANES_MAX := 4
const TIME := 0.34
const REVEAL := 0.08

static var _made := {}
static var _strokes := {}
static var _tinted := {}


## 그을 띠 그림: 벌의 band_vfx → 그 적 원소의 붓 획(부채·기운·끌기 획의 몸 그림: 낙엽·벌떼·쇠·얼음 …) → 벌의 돌진·찌르기·끌기 띠. 없으면 null.
## 돌진·올가미 그림을 먼저 쓰지 않는다: 머리·고리가 있는 그림이라 나란히 놓으면 물건처럼 읽힌다.
static func pick(fx: EnemyFxSet) -> SkillVfxData:
	if fx == null:
		return null
	if fx.band_vfx:
		return fx.band_vfx
	var el := fx.element_set()
	if el:
		for s: ElementStrokeData in [el.cone, el.gather, el.pull]:
			if s and s.body_tex:
				return _stroke(s.body_tex)
	var k := EnemyAttackData.Kind
	for kind in [k.CHARGE, k.THRUST, k.PULL]:
		for v: SkillVfxData in [fx.hero_slot(EnemyFxSet.Slot.STRIKE, kind), fx.get_slot(EnemyFxSet.Slot.STRIKE, kind)]:
			if v and (v.strip or v.strip_sheet):
				return BossElementFx.swap_any(fx, fx.swapped(v))
	return null


static func _stroke(tex: Texture2D) -> SkillVfxData:
	if not _strokes.has(tex):
		var v := SkillVfxData.new()
		v.count = 0
		v.gold_ring = false
		v.strip = tex
		v.set_meta(BossElementSet.OWN_COLOUR, true)  # 원소 그림은 제 색 (틀 띠로 물들이지 않음)
		_strokes[tex] = v
	return _strokes[tex]


## 짧고 가벼운 사본: 띠 한 장만 (밑 그림자·빛 번짐은 줄마다 그리기가 늘어 뺌).
static func light(v: SkillVfxData) -> SkillVfxData:
	if v == null:
		return null
	var out: SkillVfxData = _made.get(v)
	if out == null:
		out = v.duplicate() as SkillVfxData
		out.strip_time = TIME
		out.strip_reveal = REVEAL
		out.strip_light = null
		out.ink_shadow = Color(0, 0, 0, 0)
		out.glow = 0.0
		_made[v] = out
	return out


## 줄 자리 (순수, 시험용): [{a, b, w}] — 띠 가운데 pos, 긴 쪽 dir, 길이 length, 폭 width.
static func lanes(pos: Vector2, dir: Vector2, length: float, width: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if length <= 1.0 or width <= 1.0:
		return out
	var n := clampi(roundi(width / LANE_W), 1, LANES_MAX)
	var w := width / n
	var d := dir.normalized()
	for i in n:
		var c := pos + d.orthogonal() * (-width * 0.5 + w * (i + 0.5))
		out.append({"a": c - d * length * 0.5, "b": c + d * length * 0.5, "w": w})
	return out


## 이 띠에 제 그림이 있나 (있으면 공용 획을 안 긋는다). 벌 공용 원 표시 그림(hero_mark)은 띠엔 안 친다 — 둥글게 터져 예고와 안 맞았다.
static func has_own(m: BossMarkData, fx: EnemyFxSet) -> bool:
	return m.top_vfx != null or (m.hero_top_vfx != null and fx != null and fx.grade == EnemyFxSet.Grade.HERO)


## 띠가 맞는 순간 (EnemyAttackFx.mark): 표시의 조각 → 표시의 띠 획 → 표시 제 그림(false = 부르는 쪽이 그림) → 벌의 띠 획 하나 (없으면 예비 획).
static func fill(m: BossMarkData, fx: EnemyFxSet, source: Enemy, pos: Vector2, dir: Vector2, length: float) -> bool:
	if m.scatter_tex:
		BandScatterFx.play(m, pos, dir, length)
	elif m.band_fx:
		play(m, fx, pos, dir, length)
	elif has_own(m, fx):
		return false
	elif piece_of(fx) and piece_of(fx).hit:
		var way := dir.normalized()  # 늘 달린 쪽으로 (띠가 길이보다 넓어도 가로지르지 않는다)
		BossHitFx.run(piece_of(fx).hit, pos - way * length * 0.5, pos + way * length * 0.5, m.band_width)
	elif piece_of(fx) and piece_of(fx).road:
		var l := road_line(pos, dir, length, m.band_width)
		RoadFx.play(piece_of(fx).road, l["a"], l["a"] + (l["aim"] as Vector2) * float(l["len"]), l["w"])
	else:
		stroke(piece_of(fx), source, pos, dir, length, m.band_width)
	return true


## 그 적의 띠 조각. 무대 원소를 빌리는 벌은 제 붓 그림에 그 원소의 세 색 (BossElementSet.band) — 어느 전장이나 같은 군대 색이던 것 (33).
static func piece_of(fx: EnemyFxSet) -> BandPieceData:
	var own: BandPieceData = fx.band_piece if fx and fx.band_piece else BandFillRules.it().fallback
	var el := fx.element_set() if fx and fx.element == null else null
	if el == null or el.band == null or own == null:
		return own
	var key := [own, el.band]
	if not _tinted.has(key):
		var out := own.duplicate() as BandPieceData
		out.body = el.band.body
		out.rim = el.band.rim
		out.light = el.band.light
		if el.band.tone:  # 띠는 그 그림의 밝기에 맞춘 것이라 그림도 같이
			out.tone = el.band.tone
			out.tone_range = el.band.tone_range
			out.tex = el.band.tex
			out.crop = el.band.crop
			out.flip = el.band.flip
		_tinted[key] = out
	return _tinted[key]


## 붓 획 하나: 한 줄 띠는 긴 쪽을 따라 지나가고, 네모 띠는 구석에서 구석으로 벤다 (네모에 맞춰 늘리면 획이 뭉개져 깔개·기와처럼 보였다). (12-23 사용자 '그림 붙이는 거 어색해': 낱장을 흩뿌리지 않는다). 쏜 적 쪽 끝 → 다른 끝, 폭 = 띠 폭. 그리기 호출 하나.
static func stroke(piece: BandPieceData, source: Enemy, pos: Vector2, dir: Vector2, length: float, width: float) -> ElementStrokeFx:
	var f := Feedback.instance
	if f == null or f.fx == null or piece == null or piece.tex == null or length <= 1.0 or width <= 1.0:
		return null
	var r := BandFillRules.it()
	var known := is_instance_valid(source)
	var l := line(pos, dir, length, width, source.global_position if known else pos)
	var tier := TierLookData.tier(source.data) if known else 1
	var lane := r.is_lane(length, width)
	if not lane:
		l = slash(pos, dir, length, width, source.global_position if known else pos, r, piece.slash_width)
	var fx := ElementStrokeFx.band(f.fx, r.lane if lane else r.square, l["a"], l["aim"], l["len"], float(l["w"]) * r.width_k(tier),
		FxWeightData.tier_of(source, source.attack.data) if known and source.attack and source.attack.data else 0)
	if not lane:  # 살짝 휜 획 (양옆 띠는 서로 거울)
		fx.twist_amp = float(l["bend"])
	dress(fx, piece)
	return fx


## 획에 이 조각의 붓(자른 자리)과 세 색을 입힌다 (띠·장판 공용).
static func dress(fx: ElementStrokeFx, piece: BandPieceData) -> void:
	fx.tex = piece.tex
	fx.uv = piece.uv()
	fx.colour(piece.body, piece.rim, piece.light)
	if piece.tone:
		var m := fx.material as ShaderMaterial
		m.set_shader_parameter("body_col", Color.TRANSPARENT)
		m.set_shader_parameter("use_tone", true)
		m.set_shader_parameter("tone_tex", piece.tone)
		m.set_shader_parameter("tone_range", piece.tone_range)
		m.set_shader_parameter("tone_solid", 1.0)
	if piece.flip:  # 꼬리부터 마르게
		(fx.material as ShaderMaterial).set_shader_parameter("axis", Vector2.LEFT)


## 획의 길 (순수, 시험용): {a 시작, aim 방향, len, w} — 긴 쪽을 따라, from(쏜 적)에 가까운 끝에서.
static func line(pos: Vector2, dir: Vector2, length: float, width: float, from: Vector2) -> Dictionary:
	var aim := dir.normalized() if length >= width else dir.normalized().orthogonal()
	if (from - pos).dot(aim) > 0.0:
		aim = -aim
	var n := maxf(length, width)
	return {"a": pos - aim * n * 0.5, "aim": aim, "len": n, "w": minf(length, width)}


## 길 효과의 길: 늘 띠가 놓인 쪽(dir)으로 달린다. 돌진 양옆 띠는 0.15초 늦게 터져 그때 대장은 이미 저쪽 끝이라, 가까운 끝에서 그으면 금이 거꾸로 달렸다.
static func road_line(pos: Vector2, dir: Vector2, length: float, width: float) -> Dictionary:
	return line(pos, dir, length, width, pos - (dir.normalized() if length >= width else dir.normalized().orthogonal()) * 10.0)


## 네모 띠의 획 (순수, 시험용): 쏜 적에 가까운 구석 → 맞은편 구석. 획 비율이 그림 그대로라 뭉개지지 않는다. 띠 밖으로 안 나간다.
static func slash(pos: Vector2, dir: Vector2, length: float, width: float, from: Vector2, r: BandFillRules, thick: float) -> Dictionary:
	var x := dir.normalized()
	var y := x.orthogonal()
	var to := from - pos
	var sx := 1.0 if to.dot(x) > 0.0 else -1.0
	var sy := 1.0 if to.dot(y) > 0.0 else -1.0
	var w := minf(thick, minf(length, width) * 0.4)
	var half := x * sx * (length * 0.5 - w * r.slash_inset) + y * sy * (width * 0.5 - w * r.slash_inset)
	var aim := (-half).normalized()
	var n := half.length() * 2.0
	return {"a": pos + half, "aim": aim, "len": n, "w": w, "bend": n * r.slash_bend * sx * sy}


static func play(m: BossMarkData, fx: EnemyFxSet, pos: Vector2, dir: Vector2, length: float) -> void:
	var dec := EnemyAttackFx.floor_layer()
	var v := light(EnemyAttackFx.framed(pick(fx), fx))
	if dec == null or v == null:
		return
	for l in lanes(pos, dir, length, m.band_width):
		dec.strip(v.strip_at(0.0), l["a"], l["b"], l["w"], v.strip_time, v.strip_reveal, 1.0, v.bright_for(0), v)
