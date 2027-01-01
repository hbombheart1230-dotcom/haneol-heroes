class_name BossIntroCard
extends Control
## 우두머리 등장 소개 컷 (사용자 12-08 "적장·중간장 나올 때 원화 넣고 소개 대사 한 번 딱 때리자").
## BossBanner의 자식: 띠가 뜨려는 적에게 EnemyData.intro가 있으면 띠 대신 이 카드가 뜬다.
##   화면을 가로지르는 먹 띠 위로 누끼 인물이 화면 폭 가득 밀려 들어오고 이름이 붓글씨로 크게 찍힌다 (그리기: BossIntroDraw, 사용자 12-09).
##   그동안 게임은 느리게 (BossIntroFeel.slow_scale), 영웅은 맞지 않는다. 중간 우두머리 무리는 한 카드에 나란히.
##   만날 때마다 전체 카드 (다시 만나도 줄이지 않음, 사용자 12-08). 시뮬·headless는 건너뜀 (BossIntroPlan.live).
## 글 크기는 BossBanner와 같은 이름 크기·부제 32 (판 시작 예열 그대로). 붓 그림만 (네모·원 그리기 없음), 빨강 없음.

var spawner: EnemySpawner
var feel: BossIntroFeel
## 이번 카드의 적들 [EnemyData] (무리면 나오는 대로 더한다).
var entries: Array[EnemyData] = []
## 이번 카드의 객귀(다른 시대에서 끌려온 적장, 생성 때 meta &"stage_guest") id: 칭호 앞에 '객귀 · ' (사용자 12-08).
var guests := {}
const GUEST_MARK := "객귀"
var _start_ms: int = -1
## 카드가 흐른 실제 초 (멈춤 화면 동안은 안 흐름 — 19.0 Codex medium: 틱 시계로 세면 멈춤 중에도 흐르고 적 멈춤을 다시 채웠다).
var _elapsed: float = 0.0
## 이번 카드의 적들 (다 쓰러지면 카드를 접는다).
var _foes: Array = []
var _len: float = 0.0
## 테스트가 느림·무적 걸기를 끈다.
var apply_effects := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.fill(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if feel == null:
		feel = BossIntroFeel.get_default()


func showing() -> bool:
	return _start_ms >= 0 and progress() < 1.0


## 그림이 위 체력 띠 자리를 덮나: 그동안 띠는 비켰다가 카드 뒤에 들어온다 (BossBarView, 폴드 12-29).
func covers_bar() -> bool:
	return showing() and BossIntroDraw.top_y(entries, feel, size) < BossBarDrawer.TOP_FREE.y + BossBarDrawer.BAR_H


## 띠가 뜨려는 적 e: 소개가 있으면 카드를 열고(joining이면 지금 카드에 더하고) true. 아니면 false (띠가 뜬다).
func offer(e: Enemy, joining: bool = false) -> bool:
	if e == null or not BossIntroPlan.has_intro(e.data) or not (BossIntroPlan.live() or not apply_effects):
		return false
	if joining:  # 같은 무리 (띠가 무리를 모으는 동안만 joining): 카드가 끝난 뒤 늦게 온 이웃은 새 카드 없이 조용히 (느려짐 두 번 없게)
		if showing() and entries.size() < 3 and not entries.has(e.data):
			entries.append(e.data)
			entries.assign(lead_order(entries))  # 우두머리급(이름 난·계급 높은)이 가운데
			_foes.append(e)
			_note_guest(e)
			GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(e.data.id)))
			hold_attacks()  # 늦게 온 이웃도 남은 카드 동안 공격 시작 안 함
		return true
	entries = [e.data]
	_foes = [e]
	guests.clear()
	_note_guest(e)
	_len = feel.total()
	_start_ms = Time.get_ticks_msec()
	_elapsed = 0.0
	if apply_effects:
		GameTime.stop_world(get_tree(), _len, feel.slow_scale, minf(feel.ramp, _len * 0.5), true, feel.slow_in, &"boss_intro")
		var p := MetaRef.valid(spawner.target) as Player if spawner else null  # 담아 둔 값은 살아 있는지 먼저 (test_freed_cast)
		if p:
			p.grant_invulnerability(BossIntroPlan.invuln(_len, feel))
	hold_attacks()
	GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(e.data.id)))
	if Feedback.instance:
		Feedback.instance.add_trauma(0.5)
		HapticPlayer.request(Feedback.instance, 90, 0.8, true)
	return true


## 무리 자리 순서: 가장 높은 것(intro.lead, 같으면 max_hp)을 가운데(셋이면 1번 자리)에, 나머지는 높은 순으로 왼쪽·오른쪽.
static func lead_order(list: Array) -> Array:
	var s := list.duplicate()
	s.sort_custom(func(a: EnemyData, b: EnemyData) -> bool:
		var la := a.intro.lead if a and a.intro else 0
		var lb := b.intro.lead if b and b.intro else 0
		return la > lb if la != lb else a.max_hp > b.max_hp)
	return [s[1], s[0], s[2]] if s.size() == 3 else s


## 카드가 떠 있는 동안 모든 적이 새 공격을 시작하지 않게 (이미 시작한 예고는 느린 시간 그대로 흐름).
## 카드가 뜬 매 틀마다 hold_pad(게임 초)로 다시 채운다 — 끝의 보통 속도 복귀 구간과 카드 동안 새로 나온 적까지 덮고,
## 카드가 접힌 뒤 hold_pad만큼만 남는다 (18.9 Codex medium).
func hold_attacks() -> void:
	if spawner == null:
		return
	var left := feel.hold_pad
	for c in spawner.get_children():
		var en := c as Enemy
		if en and en.attack:
			en.attack.hold(left)


func _note_guest(e: Enemy) -> void:
	if e.has_meta(&"stage_guest"):
		guests[e.data.id] = true


## 칭호 줄: 객귀면 앞에 '객귀 · ' (번역은 둘을 따로: "Wandering Wraith · <칭호>").
## 이름이 이미 "객귀 …"이면 붙이지 않는다 (두 번 찍힘, 이름 세션 12-10).
func title_of(d: EnemyData) -> String:
	var t := Loc.t(d.intro.title)
	if guests.has(d.id) and not d.display_name.begins_with(GUEST_MARK):
		return Loc.t(GUEST_MARK) + (" · " + t if t != "" else "")
	return t


## 무리에 더해진 적도 본 것으로 (카드에 나온 뒤).
func _mark_all() -> void:
	for d in entries:
		GameSettings.mark_tip_seen(StringName(BossIntroPlan.seen_key(d.id)))


func progress() -> float:
	if _start_ms < 0:
		return 1.0
	return clampf(_elapsed / maxf(_len, 0.05), 0.0, 1.0)


func _process(delta: float) -> void:
	if _start_ms < 0:
		return
	if not (is_inside_tree() and get_tree().paused):  # 멈춤 화면 동안은 카드도 적 멈춤도 그대로
		_elapsed += real_delta(delta)  # 틀 시간의 합 (멎거나 뒤로 갔다 온 실제 시간은 안 셈, 19.0 Codex)
	if not _foes.is_empty() and _foes.all(func(f) -> bool: return not is_instance_valid(f) or (f as Enemy).health == null or (f as Enemy).health.is_dead()):
		_elapsed = maxf(_elapsed, _len - feel.fold_time)  # 다 쓰러졌으면 바로 접는다
	if not (is_inside_tree() and get_tree().paused):
		hold_attacks()
	if progress() >= 1.0:
		_mark_all()
		_start_ms = -1  # 여기서 저장하지 않는다: 시간이 막 제 속도로 돌아온 틀에 파일을 쓰던 것. 이 기록을 읽는 곳은 없고(카드는 늘 다 보임), 남은 값은 판 끝·메뉴의 다음 저장 때 쓰인다
	queue_redraw()


## 틀 시간을 실제 초로: 카드가 거는 느린 시간(GameTime → Engine.time_scale)이 delta를 줄이므로 되돌린다.
static func real_delta(delta: float) -> float:
	return delta / maxf(Engine.time_scale, 0.001)


func _draw() -> void:
	if not showing():
		return
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var k := progress() * _len  # 카드가 열린 뒤 실제 초
	var out := clampf((k - (_len - feel.fold_time)) / maxf(feel.fold_time, 0.01), 0.0, 1.0)  # 접힘
	BossIntroDraw.draw(self, vp, k, out)


## 대사 한 글자씩: k(0~1)만큼 앞 글자 (0이면 빈 글).
static func typed_text(s: String, k: float) -> String:
	return s.left(ceili(s.length() * clampf(k, 0.0, 1.0)))


## 판 시작 예열 글자: 칭호·대사 (부제와 같은 BODY 32·테두리 6), 무리 카드 이름 (칸 폭에 맞춘 크기 — view_w 0이면 상한 크기).
## 혼자 나온 이름은 BossIntroDraw.name_px 크기 (BossBanner 이름보다 큼).
static func warm_texts(bosses: Array[EnemyData], view_w: float = 0.0) -> Array:
	var feel := BossIntroFeel.get_default()
	var parts := PackedStringArray([GUEST_MARK + " · "])
	var out: Array = []
	for b in bosses:
		if b.intro:
			var nm := BossIntroDraw.split_name(b.display_name)
			parts.append(b.intro.title)
			parts.append(b.intro.line)
			parts.append(nm[0])  # 칭호 줄 (작은 글)
			out.append([UiStyle.TITLE_FONT, nm[1], BossIntroDraw.name_px(b.display_name, view_w), 12])  # 혼자 나온 큰 이름
			if not b.is_boss:
				for n in [2, 3]:  # 무리 칸 (둘·셋)
					out.append([UiStyle.TITLE_FONT, nm[1], BossIntroDraw.group_px(b.display_name, view_w / n if view_w > 0.0 else 0.0), 10])
				out.append([UiStyle.TITLE_FONT, nm[1], int(BossIntroDraw.group_px(b.display_name, view_w / 3.0 if view_w > 0.0 else 0.0) * feel.front_name_scale), 10])  # 셋 가운데 큰 이름
				out.append([UiStyle.BODY_FONT, nm[1], feel.small_px, 6])  # 셋 양옆 작은 이름
	if parts.size() > 1:
		out.append([UiStyle.BODY_FONT, " ".join(parts), feel.small_px, 6])
	return out
