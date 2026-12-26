class_name PilsalResult
extends RefCounted
## 필살 마지막 타의 끝을 한 곳에서 (모든 대장 공통, 12-24 사용자 "뭐에 맞는지도, 맞는 건지 마는 건지 모르겠네"):
##   맞음 = 멈춤과 흰 실루엣 → 크게 날아가 구름 + 화면이 그쪽으로 밀림 → 몸에 원소가 남음 → 가장자리 조임 · 큰 숫자 · 체력 뭉텅이. 낮은 북.
##   막음 = 큰 붓 방패가 앞에서 갈라짐 + "막았다" + 반걸음. 돌 소리.   피함 = "피했다" + 스쳐 가는 바람 한 줄기.
## PilsalAnswerMiss.forced · PilsalLateBlow가 타격 결과로 부른다. 판정·피해는 그대로. 값은 PilsalHitLookData.

const TOOK := &"pilsal_result_took"  # 우두머리 meta: 이 예고의 타는 몸의 제어를 여기서 끝냈다 (windup_serial)
const GUST := preload("res://assets/vfx/enemy/waki/wind/wind_stroke_c.png")  # 스쳐 가는 바람 (있는 그림)
const WORD := Color(0.98, 0.95, 0.86)
const PLAIN := Color(0.86, 0.84, 0.78)


## 친 뒤: hit = 피해가 들어갔나, lost = 줄어든 체력, blocked = 막기가 깨졌나. 쓰러지는 타면 패배 연출이 맡는다.
static func show(e: Enemy, p: Player, hit: bool, lost: int, blocked: bool) -> void:
	if e == null or p == null or p.is_dead() or not (hit or blocked):
		return
	var d := PilsalHitLookData.get_default()
	var away := (p.global_position - e.global_position).normalized()
	if away == Vector2.ZERO:
		away = -p.facing
	if hit:
		_throw(e, p, away, d)
	else:
		p.apply_recoil(away * d.block_push, 0.12)
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.fx == null or not p.is_inside_tree():
		return
	if hit:
		_hit(e, p, lost, away, fb, d)
	else:
		_blocked(p, fb, d)


## 날아가 구른다 (0.6초, 그 뒤 바로 조작). 안 밀리는 영웅은 뒤로 미끄러지며 무릎을 꿇는다.
static func _throw(e: Enemy, p: Player, away: Vector2, d: PilsalHitLookData) -> void:
	if e.attack:
		e.set_meta(TOOK, e.attack.windup_serial)
	p._glide_left = 0.0
	p._walk_vel = Vector2.ZERO
	p.cc_guard.stop_pull()
	p.hinder.blast.stop()
	if p.swing_braced() or (p.hero and p.hero.hurt_poise):
		p.hurt_beat.style = HeroBlow.Style.SLAM
		p.hurt_beat.look_dir = away
		p.hurt_beat.flinch_k = 1.6
		p.hurt_beat.count += 1
		p.apply_recoil(away * d.skid_px, d.skid_time)
		return
	p._recoil_left = 0.0
	var kd := HeroKnockData.get_default().duplicate() as HeroKnockData
	kd.fly_px = d.fly_px
	kd.fly_time = d.fly_time
	kd.down_time = d.down_time
	kd.rise_invuln = d.rise_invuln
	p.knock.start(HeroKnockData.Knock.FLY, away, kd)
	p.knock.hit_ids[e.get_instance_id()] = true


## 피했다: 지금의 글 + 필살이 스쳐 가는 바람 한 줄기.
static func dodged(e: Enemy, p: Player) -> void:
	if PilsalMix.on(e):  # 문제 없는 필살을 제 발로 피했다: '피하라!'를 거둔다
		HintRule.solve(e, HintRule.DODGE)
	BigBeatCueView.dodged(e, PilsalCounterAnswer.dodged_word(e))
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.fx == null or p == null or e == null:
		return
	var along := (p.global_position - e.global_position).normalized().orthogonal()
	if along.x < 0.0:
		along = -along
	var at := p.global_position + Vector2(0, -46)
	var ans := BossPilsalAnswer.data_of(e)
	if ans and ans.hindrance and ans.hindrance.look:  # 바람을 부리는 대장 (구루시마): 곧은 획 대신 그 바람의 붓털 다발 (12-25)
		WindPassFx.add(p.get_parent(), ans.hindrance.look, at + along * 40.0, along)
	else:
		fb.fx.add_brush(GUST, at + along * 40.0, along, 430.0, 74.0, 0.42, Color(WORD, 0.95))
	if not BigMoment.fire(&"pilsal_dodge"):
		fb.play(&"evade", 0.0, 0.75)


## 막기 수를 재 둔다 (치기 앞) → 줄었으면 막은 것.
static func guards(p: Player) -> int:
	var g := p.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard if p else null
	return g.remaining() if g else 0


## 이 타의 제어(밀치기·눌림)는 이미 여기서 했나 (EnemyActions.control이 덮지 않게). 한 번 읽으면 지운다.
static func took(e: Enemy) -> bool:
	if e == null or e.attack == null or not e.has_meta(TOOK):
		return false
	var mine := int(e.get_meta(TOOK)) == e.attack.windup_serial
	e.remove_meta(TOOK)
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


## 그 대장의 조각 (자료 표).
static func bits(e: Enemy, pal: FlowPaletteData, life: float) -> FlowBurstData:
	var l := PilsalHitLookData.get_default().look(e.data.id if e and e.data else &"")
	var b := FlowBurstData.new()
	b.palette = pal
	b.fire = false
	b.shards = int(l.get("n", 10))
	b.sparks = 3 if float(l.get("flame", 0.0)) > 0.0 else 0
	b.shard_px = l.get("px", Vector2(6, 14))
	b.gravity = float(l.get("drop", 900.0))
	b.up = l.get("up", Vector2(180, 340))
	b.reach = l.get("reach", Vector2(0.3, 0.9))
	b.shard_color = pal.body
	b.shard_edge = pal.hot
	b.shard_dark = pal.ink
	b.spread = PI
	b.smoke_time = 0.1
	b.shard_life = life
	return b


static func _hit(e: Enemy, p: Player, lost: int, away: Vector2, fb: Feedback, d: PilsalHitLookData) -> void:
	var pal := palette(e)
	var chest := Vector2(0, -46)
	if SkillCaster.hit_stop_on_for(p.get_tree(), p):  # 1: 세상이 멈추고 영웅만 희다
		GameTime.stop_world(p.get_tree(), d.stop, 0.02, 0.0, true, 0.0, &"pilsal_hit")
	HurtCue.cancel()  # 평소 맞음 신호는 물러난다 (이 연출이 맡음)
	HeroHitFlash.hold_white(d.stop)
	fb.kick(away, d.kick_px)  # 2: 맞은 쪽으로 한 번
	fb.add_trauma(d.trauma, away)
	var out := FlowBurstFx.play(fb.fx, bits(e, pal, 0.8), p.global_position + chest, away, 150.0)
	if out:
		out.z_index = 19  # 몸 위, 맞음 섬광(20) 아래
	var cling := FlowBurstFx.play(p, bits(e, pal, d.cling), p.global_position + chest, -away, 62.0)  # 3: 몸에 남는 원소 (같이 날아간다)
	if cling:
		cling.z_index = 7
	var tall := float(PilsalHitLookData.get_default().look(e.data.id).get("flame", 0.0))
	if tall > 0.0:
		var fire := FlowTongue.make(p, pal, d.cling + d.stop, 0.03)
		fire.lay(Vector2(-58, 8), Vector2(58, 8), tall)
		fire.z_index = 7
	HurtVignette.tint_all(p.get_tree(), Color(pal.body, 0.5), d.edge_mult)  # 먹이 짙게 조이고 원소색은 맨 끝만  # 4
	fb.fx.add_label(p.global_position + Vector2(0, -120), "-%d" % lost, pal.core.lerp(Color.WHITE, 0.4), d.number_px, 1.5)
	HpViewState.hold_chunk(d.chunk_time)
	if not BigMoment.fire(&"pilsal_hit"):
		fb.play(&"thud", 0.0, 0.55)
		fb.play(&"gugak_big", 0.0, 0.7)
	fb._last_haptic = -INF  # 방금 나간 평소 맞음 진동을 이 진동이 대신한다 (간격 규칙에 안 걸리게)
	HapticPlayer.request(fb, d.haptic_ms, d.haptic_amp, true)


static func _blocked(p: Player, fb: Feedback, d: PilsalHitLookData) -> void:
	if SkillCaster.hit_stop_on_for(p.get_tree(), p):
		GameTime.stop_world(p.get_tree(), d.block_stop, 0.05, 0.0, true, 0.0, &"pilsal_block")
	PilsalShieldBreak.play(p, PlayerGuard.hit_side(p))
	fb.fx.add_label(p.global_position + Vector2(0, -120), GuardStrokeData.get_default().word, WORD, d.number_px, 1.4)
	if not BigMoment.fire(&"pilsal_block"):  # 맞음의 낮은 북과 다르게: 돌 소리
		fb.play(&"gugak_pyeon", 0.0, 0.8)
		fb.play(&"confirm_big", 0.0, 0.8)
	fb.add_trauma(d.trauma * 0.5)
