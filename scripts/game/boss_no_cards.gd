class_name BossNoCards
extends RefCounted
## 대장이 살아 있는 동안에는 패 고르는 창을 열지 않는다 (사용자 12-23 "패가 대장이랑 싸울때 나와야 되는거야? 흐름이 끊겨").
## 쌓인 패는 대장이 나오기 전 숨 고르기에서 다 고른다 (LevelRules.boss_extra_cards장을 미리 더). 싸우는 동안 새로 생긴 몫은:
##  - 뒤에 전장이 이어지는 판(적장 사냥): 쌓아 두었다가 대장을 잡은 뒤 고른다 (FoeHuntRun.boss_down).
##  - 거기서 끝나는 판: 창 없이 — 경지 오름은 늘 하던 회복·기술 모습 성장으로, 정예를 잡으면 내닫기 한 칸 (부르기 단추는 시계 규칙일 때만 채움, 12-24).
## 단계가 넘어갈 때 막기가 다시 차는 것은 그대로 (RunLevels.breathe).

const DASH_TEXT := "내닫기 한 칸"
const HELP_TEXT := "부르기 다시 찼다"
## 이어지는 판: 지난 단계 넘김 때 쌓여 있던 패 수 (Main 메타, 전장마다 새 장면이라 저절로 비워진다).
const SEEN := &"boss_cards_seen"


## 지금 대장과 싸우는 중인가 (살아 있는 대장이 있나).
static func fighting(m: Node) -> bool:
	var sp := MetaRef.valid(m.get("spawner") if m else null) as EnemySpawner
	return sp != null and living_boss(sp)


static func living_boss(sp: EnemySpawner) -> bool:
	if not sp.boss_spawned_once:
		return false
	for c in sp.get_children():
		var e := c as Enemy
		if e and e.data and e.data.is_boss and not e.is_queued_for_deletion() and e.health and not e.health.is_dead():
			return true
	return false


## 대장을 잡은 뒤에도 이 판이 이어지나 (고를 자리가 뒤에 있나).
static func goes_on(m: Node) -> bool:
	return FoeHuntRun.of(m) != null and not FoeHunt.next_locked()


## 싸우는 중의 숨 고르기 (대장 단계 넘김): 막기만 다시 채운다. 이어지는 판이면 이번에 고를 수 있던 최소 몫도 쌓아 둔다.
static func on_breather(m: Node) -> void:
	m.levels.breathe()
	if not goes_on(m):
		m.progress.pending = 0  # 고를 자리가 없는 몫 (왼쪽 위 패 수에 남지 않게)
		return
	var r: LevelRules = m.levels.rules()
	if r and int(m.progress.pending) <= int(m.get_meta(SEEN, 0)):  # 지난 단계 뒤로 오른 경지가 없음: 숨 고르기의 최소 한 장
		m.progress.pending += maxi(r.min_cards_per_break, 0)
	m.set_meta(SEEN, int(m.progress.pending))


## 싸우는 중에 정예를 잡음. 이어지는 판이면 true = 부른 쪽이 큰 변형을 쌓는다. 아니면 그 자리에서 작은 보상.
static func keeps_major(m: Node) -> bool:
	if goes_on(m):
		return true
	reward(m)
	return false


## 내닫기 한 칸 + 부르기 단추 채움. 실제로 받은 것만 영웅 위에 한 줄.
static func reward(m: Node) -> String:
	var p := MetaRef.valid(m.player) as Player
	if p == null or p.is_dead():
		return ""
	var got := PackedStringArray()
	if p.dash and p.dash.give():
		got.append(Loc.t(DASH_TEXT))
	var b: HomeSummonButton = m.hud.summon_button if m.hud else null
	if b and b.rules.by_clock() and b.fill_now():  # 아군 지원과 같은 규칙이면 정예로는 안 찬다
		got.append(Loc.t(HELP_TEXT))
	var line := " · ".join(got)
	if line != "" and Feedback.instance and Feedback.instance.fx:
		Feedback.instance.fx.add_label(p.global_position + Vector2(0, -90), line, UiStyle.GOLD)
	return line
