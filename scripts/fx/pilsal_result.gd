class_name PilsalResult
extends RefCounted
## 필살 마지막 타의 끝을 한 곳에서 (모든 대장 공통, 12-24 사용자 "뭐에 맞는지도, 맞는 건지 마는 건지 모르겠네"):
##   맞음 = 그 대장 원소에 휩싸여 튕겨 나감 + 짧은 멈칫 + 화면 가장자리 원소 빛 + 큰 피해 숫자 + 묵직한 소리.
##   막음 = 큰 붓 방패가 앞에 서서 갈라짐 + 큰 "막았다" + 멈칫. (피함은 BigBeatCueView.dodged의 "피했다")
## BossPilsalAnswer.forced · PilsalLateBlow가 타격 결과로 부른다. 판정·피해는 그대로, 넘어지는 꼴만 (눌려 누움 → 날아감, 못 움직이는 시간은 비슷: 1.35 → 1.25초).

const FLING := &"pilsal_result_fling"  # 우두머리 meta: 이 예고의 타는 날린다 (windup_serial)
const STOP := 0.16
const STOP_BLOCK := 0.1
const NUMBER_PX := 104
const BURN := 0.8
const WORD := Color(0.98, 0.95, 0.86)
const PLAIN := Color(0.86, 0.84, 0.78)


## 친 뒤: hit = 피해가 들어갔나, lost = 줄어든 체력, blocked = 막기가 깨졌나.
static func show(e: Enemy, p: Player, hit: bool, lost: int, blocked: bool) -> void:
	if e == null or p == null:
		return
	if hit and e.attack:
		e.set_meta(FLING, e.attack.windup_serial)
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.fx == null or not p.is_inside_tree():
		return
	if hit:
		_hit(e, p, lost, fb)
	elif blocked:
		_blocked(p, fb)


## 막기 수를 재 둔다 (치기 앞) → 줄었으면 막은 것.
static func guards(p: Player) -> int:
	var g := p.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard if p else null
	return g.remaining() if g else 0


## 이 타는 눌려 눕는 대신 날아간다 (HeroKnockRun.try_start). 한 번 읽으면 지운다.
static func take_fling(e: Enemy) -> bool:
	if e == null or e.attack == null or not e.has_meta(FLING):
		return false
	var mine := int(e.get_meta(FLING)) == e.attack.windup_serial
	e.remove_meta(FLING)
	return mine


## 그 대장의 원소색 벌 (광폭 기운과 같은 색, 없으면 한지빛).
static func palette(e: Enemy) -> FlowPaletteData:
	var out := FlowPaletteData.new()
	var el := BossFrenzyAura.element_of(e)
	var a := el.aura if el else null
	if a:
		out.hot = a.light.lerp(Color.WHITE, 0.5)
		out.core = a.light
		out.body = a.main
		out.deep = a.deep
		out.ink = Color(a.ink, 1.0)
	else:
		out.hot = Color.WHITE
		out.core = WORD
		out.body = PLAIN
		out.deep = Color(0.45, 0.43, 0.4)
	return out


static func _hit(e: Enemy, p: Player, lost: int, fb: Feedback) -> void:
	var pal := palette(e)
	var up := Vector2(0, -44)
	var b := FlowBurstData.new()
	b.palette = pal
	b.shards = 5
	b.sparks = 3
	b.shard_px = Vector2(6, 12)
	b.shard_color = pal.body
	b.shard_edge = pal.core
	b.shard_dark = pal.ink
	b.smoke_a = 0.35
	b.smoke_time = 0.4
	var out := (p.global_position - e.global_position).normalized()
	var fx := FlowBurstFx.play(fb.fx, b, p.global_position + up, out if out != Vector2.ZERO else Vector2.DOWN, 92.0)
	if fx:
		fx.z_index = 19  # 몸 위, 맞음 섬광(20) 아래
	var fire := FlowTongue.make(p, pal, BURN, 0.05)  # 날아가는 몸에 붙어 간다
	fire.lay(Vector2(-46, 6), Vector2(46, 6), 118.0)
	fire.z_index = 7
	fb.fx.add_label(p.global_position + Vector2(0, -120), "-%d" % lost, pal.core.lerp(Color.WHITE, 0.35), NUMBER_PX, 1.4)
	HurtVignette.tint_all(p.get_tree(), Color(pal.body, 1.0), 2.0)
	fb.play(&"thud", 0.0, 0.6)
	fb.play(&"gugak_big", 0.0, 0.75)
	fb.add_trauma(fb.feel.poise_trauma * 1.6)
	if SkillCaster.hit_stop_on_for(p.get_tree(), p):
		GameTime.stop_world(p.get_tree(), STOP, 0.05, 0.0, true, 0.0, &"pilsal_hit")


static func _blocked(p: Player, fb: Feedback) -> void:
	PilsalShieldBreak.play(p, PlayerGuard.hit_side(p))
	fb.fx.add_label(p.global_position + Vector2(0, -120), GuardStrokeData.get_default().word, WORD, NUMBER_PX, 1.4)
	fb.play(&"gugak_big", 0.0, 1.15)
	fb.add_trauma(fb.feel.poise_trauma)
	if SkillCaster.hit_stop_on_for(p.get_tree(), p):
		GameTime.stop_world(p.get_tree(), STOP_BLOCK, 0.05, 0.0, true, 0.0, &"pilsal_block")
