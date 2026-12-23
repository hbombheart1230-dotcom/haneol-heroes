class_name BossMoveName
extends RefCounted
## 대장 기술 이름을 예고 시작에 대장 옆 붓글씨로 띄운다 (메인 12-13: 필살 크게, 간판 작게, 판마다 처음 몇 번만 크게).
## FxLayer.add_label을 그대로 쓴다 (한지빛 글씨 + 먹 테두리, 떠오르며 흐려짐). 판정·시간은 건드리지 않는다.

const STYLE := preload("res://data/feel/move_name_style.tres")
## add_label이 글을 올려 놓는 몫 (pos -34, 그릴 때 -30): 글 윗끝 = 자리 - (이 값 + 떠오름 + 글 크기).
const LABEL_RISE := 64.0


## 글씨 크기 (순수, 시험용). n = 이 판에서 이 이름을 이미 띄운 횟수. 0이면 안 띄움.
static func size_for(rank: EnemyAttackData.MoveRank, n: int, st: MoveNameStyle = STYLE) -> int:
	if rank == EnemyAttackData.MoveRank.NONE:
		return 0
	if n >= st.big_count:
		return st.small_size
	return st.pilsal_size if rank == EnemyAttackData.MoveRank.PILSAL else st.signature_size


## 이 판에서 이 이름을 띄운 횟수를 적는 meta 키. 이름에 빈칸·한글이 있어 그대로는 meta 이름이 안 됨 (Godot가 거부 → 셈이 안 늘어 늘 크게 뜨던 것, 12-14) → 이름의 md5.
static func count_key(move_name: String) -> StringName:
	return StringName("move_name_n_" + move_name.md5_text())


## 이번에 띄울 글씨 크기를 정하고 횟수를 하나 올린다 (0이면 안 띄움, 셈도 그대로).
static func take_size(o: Object, d: EnemyAttackData) -> int:
	var key := count_key(d.move_name)
	var n := int(o.get_meta(key, 0))
	var fs := size_for(d.move_rank, n)
	if fs > 0:
		o.set_meta(key, n + 1)
	return fs


## 예고 시작 (EnemyAttackFx.windup).
static func show(e: Enemy, d: EnemyAttackData) -> void:
	if d == null or d.move_name == "" or e == null:
		return
	if is_big_beat(d, e.data):  # 큰 박자 필살 이름은 BossBreakCheck 외침 글자(BigBeat.label)가 띄운다 (boss-big-beat 12-13 (가))
		return
	var fs := take_size(e, d)
	if fs <= 0:
		return
	var fb := Feedback.instance
	if fb == null or fb.fx == null:
		return
	var im := Feedback.feel_data().impact_data()
	var dur_mult := BossFrenzySkill.name_secs(e, d, STYLE.time) / maxf(im.number_time * 1.3, 0.01)
	var k := STYLE.signature_offset_k if d.move_rank == EnemyAttackData.MoveRank.SIGNATURE else STYLE.offset_k
	var pos := e.global_position + k * e.body_radius * e.size_mult
	if fb.fx.is_inside_tree():  # 대장이 화면 위쪽이면 이름이 체력 막대 밑·화면 밖으로 → 윗줄(HUD) 아래로 내려 붙인다 (12-14)
		var xf := fb.fx.get_global_transform_with_canvas()
		var lift := (LABEL_RISE + im.number_rise + fs) * absf(xf.get_scale().y)
		var sp := xf * pos
		sp.y = below_hud(sp.y, fb.fx.get_viewport_rect().size.y, lift)
		pos = xf.affine_inverse() * sp
	fb.fx.add_label(pos, d.move_name, STYLE.color, fs, dur_mult)


## 화면 y (순수, 시험용): 글 윗끝(y - lift)이 윗줄 HUD(화면 높이 × STYLE.top_frac) 아래에 오도록 내린다. 이미 아래면 그대로.
static func below_hud(screen_y: float, vp_h: float, lift: float, st: MoveNameStyle = STYLE) -> float:
	return maxf(screen_y, vp_h * st.top_frac + lift)


## 큰 박자 공격인지 (순수, 시험용): 우두머리 BigBeat.attack이거나, 자원 이름이 beat_* (Beat_* 규칙, 이어치기 포함).
static func is_big_beat(d: EnemyAttackData, data: EnemyData = null) -> bool:
	if d == null:
		return false
	if String(d.resource_name).begins_with("beat_"):
		return true
	var bf := data.boss_feel if data else null
	return bf != null and bf.big_beat != null and bf.big_beat.attack == d


## 판 시작 글자 예열 (TextWarm): 무대 우두머리들의 기술 이름을 띄울 크기(큼·작음)·테두리로 미리 [글꼴, 글, px, 테두리].
## 새 크기·새 글자를 싸우는 중 처음 그리면 폰이 글자판을 다시 올리며 멈칫한다 (끊김 12-05).
static func warm_texts(bosses: Array) -> Array:
	var im := Feedback.feel_data().impact_data()
	var out: Array = []
	var seen := {}
	var todo: Array = []
	todo.append_array(bosses)  # 받은 배열이 Array[EnemyData]일 수 있어 그냥 배열로 (다른 자원을 넣으려면)
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is Mesh or v is AudioStream or seen.has(v):
			continue
		seen[v] = true
		if v is EnemyAttackData and (v as EnemyAttackData).move_name != "" and not is_big_beat(v) \
				and (v as EnemyAttackData).move_rank != EnemyAttackData.MoveRank.NONE:  # 등급 없음 = 화면에 안 뜸 (크기 0, 12-17)
			var d := v as EnemyAttackData
			for n in [0, STYLE.big_count]:
				out.append([UiStyle.TITLE_FONT, Loc.t(d.move_name), size_for(d.move_rank, n), im.number_outline])
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY):
				todo.append((v as Object).get(p["name"]))
	return out
