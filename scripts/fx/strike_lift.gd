class_name StrikeLift
extends Node
## 영웅을 맞힌 공격의 그림만 어두운 막 위로 (39, 메인 12-31): 막(HurtCue)이 몸 아래의 그림을 다 덮어, 정작 무엇에 맞았는지가 가장 어두웠다.
## 막이 떠 있는 동안만 막 위·영웅 몸 아래 (HurtCueData.hero_z, 영웅은 나무에서 뒤라 늘 위)로 올렸다가 제 층으로 되돌린다. 막의 세기·길이, 판정·때는 그대로.
## 여럿이 나눠 쓰는 층(VfxDecals)은 올리지 않는다: 그 공격이 놓은 조각만 제 층(LIFT)으로 옮겨 거기서 마저 마른다. 새 그림은 없다.
##   before(치는 그림을 그리기 전) → after(새로 생긴 것) → up(맞았고 막이 떠 있으면)

const LIFT := &"strike_lift_%d"
## 적의 메타에 걸어 두고 _serial로 예고를 세는 그림: 정예·중장 쇠사슬, 와키 사슬 끝 베기, 올가미(소다·갈로한), 긴 혀(오이당, 이름으로만 찾는다).
const OWN: Array[StringName] = [ChainSnareFx.META, ChainLashFx.META, LassoSnareFx.META, &"tongue_lash"]

## 조각에 붙이는 표: 그때까지 있던 것에 센 번호(SEEN), 맞기 전부터 그어 둔 것에 이번 번호(LEAD). 목록을 베끼거나 서로 견주지 않는다.
const SEEN := &"lift_seen"
const LEAD := &"lift_lead"

static var _live: StrikeLift
static var _count := 0

var _was: Array = []  # [노드, 제 층, 상대 층인가]
var _from := 0


## 치는 그림을 그리기 전의 모습. {} = 볼 것 없음 (시뮬·화면 없는 판).
static func before(e: Enemy) -> Dictionary:
	var f := Feedback.instance
	if f == null or f.fx == null or not f.fx.is_inside_tree() or GameTime.clock.is_valid():
		return {}
	var kids := {}
	for c in _strokes(e):
		kids[c] = true
	mark()
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead  # 맞기 전부터 그어 둔 것
	for a: Array in (lead._arts if lead else []):
		a[1][LEAD] = _count
	return {"kids": kids, "count": _count, "hits": _hits(e), "strokes": lead._strokes.map(func(s: Array) -> Variant: return s[0]) if lead else []}


## 획이 놓이는 두 곳의 것: 효과 층, 그리고 거인의 그늘 위에 긋는 칸(UnderBody, 오이당 앞발).
static func _strokes(e: Enemy) -> Array:
	var out: Array = Feedback.instance.fx.get_children()
	var under := e.get_node_or_null(^"UnderBody") if e else null
	if under:
		out.append_array(under.get_children())
	return out.filter(func(c: Node) -> bool: return c is CanvasItem and (c as CanvasItem).visible)


## 지금 층마다 놓여 있는 조각에 표를 하고 그 번호를 준다 (미리 긋기 StrikeLead도 쓴다).
static func mark() -> int:
	_count += 1
	for l in StrikeLead.layers():
		for list: Array in _lists(l) + [l.ground._items]:
			for it: Dictionary in list:
				if not it.has(SEEN):
					it[SEEN] = _count
	return _count


## count번 표를 한 뒤에 놓인 조각인가.
static func fresh(it: Dictionary, count: int) -> bool:
	return int(it.get(SEEN, count + 1)) > count


## 그 뒤 이 공격이 놓은 것: {nodes, items: [층, 목록 차례, 조각]}.
static func after(e: Enemy, was: Dictionary) -> Dictionary:
	var out := {"nodes": [], "items": []}
	if was.is_empty() or Feedback.instance == null or Feedback.instance.fx == null:
		return out
	for s in was["strokes"]:
		if is_instance_valid(s):
			out["nodes"].append(s)
	for c in _strokes(e):
		if not (was["kids"] as Dictionary).has(c) and not c is VfxDecals:
			out["nodes"].append(c)
	out["nodes"].append_array(_own(e))
	var hits := _hits(e)
	for n: BossHitFx in hits:
		if hits[n] != (was["hits"] as Dictionary).get(n, 0):
			out["nodes"].append(n)
	for l in StrikeLead.layers():
		var lists := _lists(l)
		for k in lists.size():
			for it: Dictionary in lists[k]:  # 층이 꽉 차면 묵은 조각이 밀려나 수가 그대로라, 수가 아니라 표로 가린다
				if fresh(it, was["count"]) or it.get(LEAD, 0) == was["count"]:
					out["items"].append([l, k, it])
	return out


## 맞았으면 올린다 (막이 떠 있고 영웅이 큰 적에 가리지 않았을 때만). 올렸으면 그 마디.
static func up(arts: Array) -> StrikeLift:
	if HurtCue.lift_z <= 0 or HeroOcclusion.hero_covered or Feedback.instance == null or Feedback.instance.fx == null:
		return null
	if is_instance_valid(_live):  # 앞 타의 그림은 제 층으로: 지금 때린 것만
		_live.down()
	var n := StrikeLift.new()
	n._from = GameTime.now_ms()
	n.process_priority = 91  # 막(HurtCue 90)이 걷힌 그 틀에 같이
	for a: Dictionary in arts:
		for x in a.get("nodes", []):
			if is_instance_valid(x) and not (x as Node).is_queued_for_deletion() and _lifts(x):
				n._raise(x)
		for it: Array in a.get("items", []):
			if is_instance_valid(it[0]):
				n._take(it[0], it[1], it[2])
	if n._was.is_empty():
		n.free()
		return null
	Feedback.instance.fx.add_child(n)
	_live = n
	return n


## 따로 그리는 그림 (예고 때부터 떠 있어 '새로 생긴 것'이 아니다): 디버프 제 그림(BossDebuff.VIEW)과 던지는 줄(OWN).
## 그 안의 바닥 그림은 제 층을 스스로 고르므로 남는다. 새 그림도 BossDebuff.VIEW에 걸면 같이 올라온다.
## 방패 우리는 뺀다: 앞 방패가 제 층을 따로 써서 뒤 방패와 바닥 그늘만 올라온다.
static func _own(e: Enemy) -> Array:
	var d := e.attack.data if e.attack else null
	if d == null:
		return []
	var out: Array = []
	var view := MetaRef.live(e, BossDebuff.VIEW) as CanvasItem
	if view and BossDebuff.own_art(d) and not view is BossCageView:
		out.append(view)
	for key in OWN:
		var n := MetaRef.live(e, key) as CanvasItem
		if n and int(n.get(&"_serial")) == e.attack.windup_serial:  # 이번 예고에 걸어 둔 것만
			out.append(n)
	return out


## 올릴 그림인가: 제 층을 스스로 고르는 것(FireScar)·함께 쓰는 땅과 붓 조각 층(PaintFlashLayer)·이미 막 위인 것(접점 섬광)은 아니다.
static func _lifts(x: CanvasItem) -> bool:
	if x is FireScar or x is GroundHitFx or x is PaintFlashLayer or x is SkillVfx or x is HurtCue:
		return false
	return z_of(x) < HurtCueData.get_default().veil_z


## 화면에서의 층.
static func z_of(x: CanvasItem) -> int:
	var z := x.z_index
	var p := x.get_parent() as CanvasItem
	return z + z_of(p) if x.z_as_relative and p else z


static func _lists(l: VfxDecals) -> Array:
	return [l._items, l._strips, l.pieces._sets]


## 이 적 둘레의 맞는 순간 그림(BossHitFx)과 거기 놓인 것의 표시: 한 번 만들어 다시 쓰는 노드라 '새로 생긴 것'에 안 잡힌다. 터진 수가 는 것만 이번에 터진 것이다.
static func _hits(e: Enemy) -> Dictionary:
	var out := {}
	for host: Node in [e, e.get_parent()]:
		for c in (host.get_children() if host else []):
			if c is BossHitFx and c.is_processing():
				var live: int = c._puffs.size()
				for l: GwStormLayer in (c as BossHitFx).layers():
					live += l.live()
				if live > 0:
					out[c] = (c as BossHitFx).bursts
	return out


func _raise(x: CanvasItem) -> void:
	if _was.any(func(w: Array) -> bool: return is_same(w[0], x)):
		return
	_was.append([x, x.z_index, x.z_as_relative])
	x.z_as_relative = false
	x.z_index = HurtCue.lift_z


## 나눠 쓰는 층의 조각 하나를 제 층으로. 판정을 아는 손질 층(ArtTrim)은 그 공격 혼자 쓰니 층째.
func _take(l: VfxDecals, kind: int, it: Dictionary) -> void:
	if l != EnemyAttackFx.floor_layer() and l != EnemyAttackFx.layer():
		_raise(l)
		return
	var from: Array = _lists(l)[kind]
	for i in range(from.size() - 1, -1, -1):  # 새 조각은 끝에 있다
		if is_same(from[i], it):
			from.remove_at(i)
			var to := layer(l)
			_lists(to)[kind].append(it)
			_raise(to)
			return


## l의 조각을 받아 두는 층 (층마다 하나, 처음 맞을 때 만들어 계속 쓴다): 내린 뒤에도 l과 같은 높이에서 마저 마른다.
static func layer(l: VfxDecals) -> VfxDecals:
	var f := Feedback.instance
	var key := StringName(LIFT % int(l == EnemyAttackFx.floor_layer()))
	var kept := MetaRef.live(f, key) as VfxDecals
	if kept:
		return kept
	var n := VfxDecals.new(f.feel)
	n.name = "StrikeLift%d" % int(l == EnemyAttackFx.floor_layer())
	n.paint_rank = l.paint_rank
	n.z_as_relative = false
	n.z_index = z_of(l)
	f.fx.add_child(n)
	f.set_meta(key, n)
	return n


func _process(_delta: float) -> void:
	if HurtCue.lift_z <= 0 or HeroOcclusion.hero_covered or GameTime.now_ms() - _from >= int(HurtCueData.get_default().art_up * 1000.0):
		down()


func _exit_tree() -> void:
	_back()


func down() -> void:
	_back()
	set_process(false)
	queue_free()


func _back() -> void:
	for w: Array in _was:
		if is_instance_valid(w[0]):
			w[0].z_index = w[1]
			w[0].z_as_relative = w[2]
	_was.clear()
