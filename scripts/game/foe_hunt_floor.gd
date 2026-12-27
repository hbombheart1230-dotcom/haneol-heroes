class_name FoeHuntFloor
extends RefCounted
## 적장 사냥: 어려움·지옥으로 넘어가는 싸움에서 바닥이 그 난이도 첫 대장의 전장 바닥으로 바뀐다 (메인 12-27).
## 보통은 벌판 그대로, 끝없는 구간은 지옥 바닥이 남는다. 막는 것·걷는 땅은 벌판 것 그대로다 (갇히는 구석이 안 생기게).
## 앞 싸움 동안 뒤에서 읽고 (files) → 패를 고르는 동안 한 번 그려 두고 (warm) → 난이도 글씨와 함께 번진다 (spread).


## 이 싸움에서 바뀔 바닥 (안 바뀌면 null).
static func of(rung: Dictionary) -> HuntFloorData:
	return HuntFloorData.of(rung.get("host", &"")) if bool(rung.get("opens", false)) else null


static func files(rung: Dictionary) -> PackedStringArray:
	return HuntFloorData.files(rung.get("host", &"")) if of(rung) else PackedStringArray()


static func warm(m: Node, rung: Dictionary) -> void:
	var f := of(rung)
	var arena := m.get_node_or_null("Arena") as Arena
	if f and arena:
		var t := f.theme(arena.theme, FoeHunt.data().floor_pool_cell)
		FloorSpread.warm(arena, t)
		InkBleedTex.make(t.vignette_bleed, 192, 7, t.vignette_reach)  # 화면 가장자리 먹: 싸우는 중에 그리면 멈칫한다
		if arena.fringe and arena.fringe.visible:  # 지도 끝 한지 띠는 색마다 한 번 만든다
			for flip in [false, true]:
				MapFringe.strip(Arena.fringe_paper(t), t.floor_stain, flip)


## 예고가 떠 있으면 false (다음 틱에 다시). 바꿀 것이 없거나 번지기 시작했으면 true.
static func spread(m: Node, rung: Dictionary) -> bool:
	var f := of(rung)
	var arena := m.get_node_or_null("Arena") as Arena
	if f == null or arena == null:
		return true
	if EnemyAttack.active_windups > 0 or EnemyAttack.volley_windups > 0:
		return false
	var d := FoeHunt.data()
	var t := f.theme(arena.theme, d.floor_pool_cell)
	EnemyLook.clarity = t.enemy_clarity  # 이 싸움의 적은 번지는 사이에 들어온다: 새 바닥에 맞춰
	FloorSpread.begin(arena, t, m.player.global_position if m.player else Vector2.ZERO, d.floor_time)
	var steps := m.get_node_or_null("PlayerGroundFx") as PlayerGroundFx
	if steps:
		steps.step = t.step_fx
	return true
