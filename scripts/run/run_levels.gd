class_name RunLevels
extends RefCounted
## 판 안 레벨 (Main에서 나눔): 점수 수집(ScoreFeed) → 레벨업 순간 능력치·기술 모습 단계 → 카드 1장 적립,
## 숨 고르기에서 적립 카드를 LevelRules.plan대로 고른다 (한 번에 최대 2번, 넘치면 합쳐 여러 단계, 보스 직전엔 전부).
## 싸움은 멈추지 않는다: 레벨업은 HUD 연출만 (Hud.on_level_up). 저장하지 않는다.

var main: Node
var feed: ScoreFeed
## 이번 숨 고르기에 남은 고르기마다 오르는 단계 수 (앞에서부터 쓴다).
var gains: Array[int] = []


func _init(p_main: Node) -> void:
	main = p_main
	var cfg: RunConfig = main.run_config
	feed = ScoreFeed.new(main.progress, cfg.score if cfg else null)
	# 시계·진행 람다는 지역 m만 잡는다: 멤버 main을 읽으면 self(RunLevels)를 잡아
	# RunLevels → feed → clock → RunLevels 고리가 생겨 다시 하기마다 판 하나가 남았다.
	var m := main
	feed.clock = func() -> float: return m.state.elapsed if is_instance_valid(m) and m.state else 0.0
	feed.active = func() -> bool: return is_instance_valid(m) and m.state != null and m.state.is_playing()
	main.progress.leveled_up.connect(_on_level_up)


func rules() -> LevelRules:
	return main.progress.rules()


## 판 시작 (영웅 사본이 생긴 뒤): 행동 신호를 잇는다.
func begin() -> void:
	var p: Player = main.player
	feed.connect_to(p, p.get_node_or_null("SkillCaster") as SkillCaster if p else null)


func on_kill(e: Enemy, stage_mult: float) -> void:
	feed.kill(e, stage_mult)


func _on_level_up(level: int) -> void:
	var r := rules()
	var b: RunBuild = main.build
	if r == null or b == null or b.hero == null:
		return
	if r.grants_stats(level) and b.hero.level_up:
		b.apply(b.hero.level_up)
	b.set_level_vfx(r.vfx_bonus(level))
	if r.top_stage_level > 0 and level >= r.top_stage_level:
		SkillGrowthData.top_open = true  # 판 안 경지 15부터 맨 위 단계 (판 시작에 GrowthApply가 다시 정한다)
	_heal(MetaRef.valid(main.player) as Player, r.level_heal)
	if Feedback.instance:
		Feedback.instance.play(&"magic")
		Feedback.instance.haptic(40, 0.6)


## 숨 고르기 하나의 고르기 계획을 세운다. 반환: 고르기 횟수. last = 보스 직전 숨 고르기.
func plan_break(last: bool) -> int:
	breathe()
	var r := rules()
	if r == null:
		gains = []
		return 1
	gains = r.plan(main.progress.pending, last)
	main.progress.pending = maxi(main.progress.pending - LevelRules.used(gains), 0)
	return gains.size()


## 숨 고르기 때 패와 상관없이 하는 일: 점수 상한을 새로 세고, 막기를 다시 채운다 (대장 단계 넘김은 이것만, BossNoCards).
func breathe() -> void:
	feed.new_wave()
	if rules() == null:
		return
	var hero := MetaRef.valid(main.player) as Node
	var guard := hero.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard if hero else null
	if guard:
		guard.refill()  # 막기: 숨 고르기마다 다시 찬다


## 지금 고르기가 올리는 단계 수 (계획이 없으면 무대 기본값 fallback).
func current_gain(fallback: int) -> int:
	return gains[0] if not gains.is_empty() else fallback


## 고르기 하나를 마쳤다.
func consume() -> void:
	if not gains.is_empty():
		gains.pop_front()


## 경지 오름 회복: 최대 체력의 ratio만큼, 초록 숫자로 보인다.
static func _heal(p: Player, ratio: float) -> void:
	if p == null or p.health == null or ratio <= 0.0 or p.is_dead():
		return
	heal_by(p, maxi(roundi(p.health.max * ratio), 1), true)


## 영웅 회복 공통 (경지 오름·사임당 매화): Health.heal을 거쳐 (회복 신호·셈이 함께) 초록 숫자로 보인다.
## always_show = false면 실제로 채운 것이 있을 때만 숫자 (가득 찬 채 자주 쓰는 회복). 반환: 실제로 채운 양.
static func heal_by(p: Player, n: int, always_show: bool = false) -> int:
	if p == null or p.health == null or n <= 0 or p.is_dead():
		return 0
	var before := p.health.current
	p.health.heal(n)
	var got := p.health.current - before
	if (always_show or got > 0) and Feedback.instance and Feedback.instance.fx:
		Feedback.instance.fx.add_label(p.global_position + Vector2(0, -90), "+%d" % (n if always_show else got), Color(0.45, 0.9, 0.5))
	return got
