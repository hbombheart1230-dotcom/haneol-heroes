class_name BossBarRows
extends RefCounted
## 대장이 둘 이상 살아 있을 때의 체력 띠 (적장 사냥의 대장 둘 칸, 메인 12-24): 대장마다 얇은 줄 하나씩 — 이름 (왼쪽 위), 무력화 게이지
## (오른쪽 위), 체력.
## 하나만 남으면 보통 띠 (BossBarDrawer: 단계 점·광폭·체력 줄 눈금)로 돌아간다. 같이 나온 중장은 제 머리 위 이름표·체력으로 읽는다.

const BAR_H := 14.0
const PAD := 5.0
const PITCH := 44.0  # 줄 사이 (이름 줄 + 막대): 둘째 줄이 물결 줄 (적장 n) 위에서 끝난다
const NAME_PX := 30
const TOP := 50.0  # 첫 줄 막대 윗변
const GAUGE := Vector2(0.5, 9.0)  # 무력화 게이지: 이름 줄의 오른쪽 절반 (너비 몫, 높이)
const GAUGE_UP := 22.0


## 살아 있는 대장들 (나온 차례). 중간 우두머리는 아님.
static func bosses(tree: SceneTree) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if tree == null:
		return out
	for n in tree.get_nodes_in_group(Enemy.BOSS_GROUP):
		var b := n as Enemy
		if b and b.data and b.data.is_boss and b.health and not b.health.is_dead():
			out.append(b)
	return out


static func row_rect(i: int, width: float, left: float, right: float) -> Rect2:
	return Rect2(left, TOP + PITCH * i, width - left - right, BAR_H)


## 다시 그릴 때를 정하는 값 (BossBarView).
static func key(list: Array[Enemy]) -> Array:
	var k: Array = []
	for b in list:
		k.append_array([b.health.current, b.phase_invuln > 0.0, BossBreakBar.redraw_key(b)])
	return k


static func draw(c: CanvasItem, list: Array[Enemy], width: float, left: float, right: float) -> void:
	var st := InkUiStyle.default()
	for i in list.size():
		var b := list[i]
		var r := row_rect(i, width, left, right)
		var guard := b.phase_invuln > 0.0
		var fill := BossBarDrawer.INVULN if guard else BossBarDrawer.FILL
		InkPaint.bar(c, r, 0.0, fill, Color(1, 1, 1, 1.0), PAD, Color(st.bar_under, 0.5))
		InkPaint.fill_part(c, r, b.health.percent(), fill)
		var k := BossBreak.ratio(b)
		if k >= 0.0:
			BossBreakBar.paint(c, Rect2(r.position.x + r.size.x * (1.0 - GAUGE.x), r.position.y - GAUGE_UP, r.size.x * GAUGE.x, GAUGE.y), b, k, 3.0)
		var name_text := BossIntroDraw.name_only(b.data.display_name) if b.data.display_name != "" else "우두머리"
		var name_w := r.size.x * (1.0 - GAUGE.x) - 12.0
		if BossBreak.broken(b):
			name_text = "%s · %s" % [Loc.t(name_text), Loc.t(BossBreakBar.LABEL)]
		elif BossFrenzy.on(b) and not b.has_meta(BossFrenzy.PENDING):
			name_text = "%s · %s" % [Loc.t(name_text), Loc.t("광폭")]
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y - 8.0), name_text, BossBanner.fit_px(name_text, NAME_PX, name_w),
			EnemyNameTag.BOSS_COLOR, name_w, Color(0, 0, 0, 0.95), 8)
