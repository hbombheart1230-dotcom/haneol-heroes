class_name PlayerView
extends Node2D
## 플레이어 임시 그래픽: 수묵풍 실루엣 (부모 Player를 읽어서 그린다). 정식 그래픽 교체 시 이 노드만 바꾼다.
## 쪽빛 두루마기 + 갓 + 푸른 검. 대시 잔상은 물빛 먹 번짐.
## hero.sprite_sheet가 있으면 구워진 8방향 스프라이트(AnimatedSprite2D)로 그린다 (하데스식 3D→2D).

@export var player: Player

## 대시 잔상용 최근 위치 (월드 좌표).
var _trail: PackedVector2Array = PackedVector2Array()
var _t: float = 0.0
var _sprite: AnimatedSprite2D
var _sheet: SpriteSheetSet
var _oneshot: String = ""  ## 일회성 동작(공격·피격)이 끝날 때까지 남은 시간은 _oneshot_left.
var rig_alias := false  ## 3D 몸이 attack·attack2·attack3 대신 storm1·2·3 (BodyMotion, 칼바람)
var _oneshot_left: float = 0.0
## 지금 보여 주는 방향 번호 (-1 = 아직 없음). 경계에서 떨리지 않게 붙잡아 둔다.
var _dir: int = -1
## 그림이 보는 쪽 (player.facing을 face_turn_speed로 따라감, FaceTarget.turn).
var _shown_facing: Vector2 = Vector2.ZERO
## 몸 그림만 보는 쪽 (BodyMotion 돌기·번쩍, 남은 초) — player.look_dir은 적이 읽으므로(ReadMoves 등 뒤 찌르기) 건드리지 않는다.
var body_look: Vector2 = Vector2.ZERO
var body_look_left: float = 0.0
## 뒤로 훌쩍 뛰며 띄운 높이 (BackHop, 우리가 올린 만큼만 되돌린다).
var _hop_y: float = 0.0
## 문턱·재생 속도 범위는 CombatFeelData("영웅 동작")에 있다.
var _running: bool = false
## 칼이 닿은 순간 영웅 동작도 멈춘다 (역경직, B3): 남은 시간.
var _hitstop_left: float = 0.0
## 연타 흐름: 공격 동작이 끝난 뒤 마지막 자세를 붙잡는 남은 시간, 같은 동작을 처음부터 다시 틀지.
var _hold_left: float = 0.0
var _restart: bool = false
## 무게감 (그림만): 대시 착지 눌림·멈칫 남은 시간, 멈출 때 앞쏠림 남은 시간·방향, 지난 프레임 걷기 입력.
var _land_left: float = 0.0
var _land_hold_left: float = 0.0
var _slide_left: float = 0.0
var _slide_dir: Vector2 = Vector2.ZERO
## 내딛는 그림: 방향 × px, 지난 시간(음수 = 모으는 중), 나가는·돌아오는 시간.
var _lunge := Vector2.ZERO
var _lunge_t := 0.0
var _lunge_out := 0.07
var _lunge_back := 0.2
## 지금 그림 내딛기 위치와 이번 타가 시작한 위치 (연타 동안 유지, lunge_hold_combo).
var _lunge_now := Vector2.ZERO
var _lunge_from := Vector2.ZERO
var _blend: AnimBlend
var _had_input: bool = false
var _attack: AutoAttack
## 기술 시전 동작: 시작 칸·재생 속도 (CastAnim), 충전 중 모으는 자세를 붙잡는지.
var _oneshot_from: int = 0
var _oneshot_speed: float = 1.0
## 평타 재생 곡선 (SwingFollow): 휘두른 지 _follow_at초부터 _follow_speed로 (-1 = 안 씀). _oneshot_total = 이번 한 번 동작 길이.
var _follow_at: float = -1.0
var _follow_speed: float = 1.0
var _oneshot_total: float = 0.0
var _caster: SkillCaster
var _posing: bool = false
var _over_hurt: bool = false
## 지금 시전 동작이 기술 그림 위에 그려지는지 (SkillDef.hero_over_fx).
var _over_fx: bool = false


func _ready() -> void:
	if player == null:
		player = get_parent() as Player
	if player and player.hero and player.hero.sprite_sheet and not player.hero.sprite_sheet.anim_names.is_empty():
		_setup_sprite(player.hero)


## 영웅이 바뀌면 스프라이트를 다시 만든다 (신호 연결은 처음 한 번만).
func refresh() -> void:
	if player == null or player.hero == null:
		return
	var h := player.hero
	if _sheet and _sheet != h.sprite_sheet:  # 영웅이 바뀌었다: 앞 영웅 시트 그림을 놓는다 (한 판에 영웅을 여러 번 바꿔도 쌓이지 않게, Codex 15.1 ③)
		_sheet.release()
	if h.sprite_sheet == null or h.sprite_sheet.anim_names.is_empty():
		if _sprite:
			_sprite.queue_free()
			_sprite = null
		if _blend:  # 겹침 그림도 같이 (반쯤 흐린 채 남지 않게, 다시 만들 때 둘이 되지 않게)
			_blend.queue_free()
			_blend = null
		_sheet = null
		return
	if _sprite == null:
		_setup_sprite(h)
		return
	_sheet = h.sprite_sheet
	_sprite.sprite_frames = _frames_for(h)
	_sprite.scale = Vector2.ONE * h.sprite_scale
	_sprite.position = h.sprite_offset
	_install_contact(h)


## 영웅 몸 그림 칸들. 3D 영웅(PlayerView3D)은 구운 그림을 읽지 않는 칸으로 덮어쓴다 (2D 시트 그림이 GPU에 오르지 않게).
func _frames_for(h: HeroData) -> SpriteFrames:
	return h.sprite_sheet.build_sprite_frames()


## 2D 구운 그림의 접점 시각 (HeroContact): 시트 맞닿는 칸 ÷ fps, 데이터 덮어쓰기.
func _install_contact(h: HeroData) -> void:
	player.contact = SheetContact.new(h.sprite_sheet, h.blade_bite.clip_contact if h.blade_bite else {})


func _setup_sprite(h: HeroData) -> void:
	_sheet = h.sprite_sheet
	_install_contact(h)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _frames_for(h)
	_sprite.scale = Vector2.ONE * h.sprite_scale
	_sprite.position = h.sprite_offset
	_blend = AnimBlend.new()
	add_child(_blend)  # 스프라이트 뒤: 앞 자세가 새 자세 밖으로만 잠깐 남는다
	add_child(EvadeRim.new(player, _sprite))  # 몸 테두리: 내닫기 금테·단단해짐·늘 테두리 (스프라이트 뒤)
	add_child(DashLookFx.new(player, _sprite))  # 피하는 내닫기 잔상·치는 내닫기 칼 궤적 (DashLookData)
	add_child(_sprite)
	var attack := player.get_node_or_null("AutoAttack") as AutoAttack
	_attack = attack
	if attack:
		attack.melee_windup.connect(_on_auto_swing.bind(0))  # 휘두르기 시작에 동작, 피해는 칼이 닿을 때
		attack.melee_swung.connect(_on_melee_contact)  # 칼이 닿은 순간 멈춤
		attack.ranged_windup.connect(_on_ranged_windup)  # 던지는 동작
	if not player.dash_ended.is_connected(on_land):
		player.dash_ended.connect(on_land)
	if not player.light_hurt.is_connected(_on_light_hurt):
		player.light_hurt.connect(_on_light_hurt)
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	_caster = caster
	if caster:
		caster.skill_started.connect(_on_skill_started)


## 기술 시전: 기술별 동작을 맞닿는 칸 바로 앞부터 (연타 자세 유지·3타 멈춤보다 우선).
func _on_skill_started(_slot: SkillCaster.Slot, def: SkillDef) -> void:
	var c := CastAnim.of(def, _sheet)
	play_oneshot(c.anim, c.seconds)
	_oneshot_from = c.from
	_oneshot_speed = c.speed
	_hitstop_left = 0.0
	_over_fx = def != null and def.hero_over_fx
	BodyMotion.on_cast(self, def)  # 몸 돌려 베기 (그림만, 사용자 2026-12-08)


## 자동 공격 동작은 서 있을 때만. 달리는 중엔 다리를 멈추지 않고 검기 이펙트만 보인다
## (0.55초마다 달리기가 끊겨 끊겨 보이던 원인).
func _on_auto_swing(_d: Vector2, _h: int) -> void:
	if not is_moving() or (_attack and _attack.last_manual):  # 손으로 친 타는 움직이는 중에도 보인다 (M1)
		var anim := _attack.chain_anim() if _attack else "attack"  # 연계 2·3타 동작 (B4)
		var speed := swing_speed()
		var follow := player.hero.blade_bite.follow_speed if player.hero and player.hero.blade_bite and player.hero.blade_bite.enabled else -1.0
		var strike := _sheet.strike_frame(anim) if _sheet and follow > 0.0 and _sheet.has_anim(anim) else -1
		var secs := anim_seconds(anim, 0.35) / speed
		var at := -1.0
		if strike >= 0 and strike < _sheet.frame_count(anim):  # 닿을 때까지 빠르게, 뒤는 다음 탭까지 흐르게 (SwingFollow, 그림만)
			var fps := maxf(_sheet.fps[_sheet.anim_names.find(anim)], 1.0)
			var hit := float(strike) / fps
			var ct := player.contact.contact_time(StringName(anim)) if player.contact else -1.0
			if ct > 0.0:
				hit = ct  # 칼이 몸에 닿는 진짜 때 (3D·구운 그림 같게)
			var rest := maxf(float(_sheet.frame_count(anim)) / fps - hit, 1.0 / fps)
			at = hit / speed
			follow = SwingFollow.fit(at, rest, speed, _caster.tap_gap() if _caster else -1.0, follow)
			secs = SwingFollow.seconds(at, rest, follow)
		play_oneshot(anim, secs)
		_oneshot_speed = speed
		_follow_at = at
		_follow_speed = follow
		var pause := _attack.step_pause() if _attack else 0.0
		if pause > 0.0:  # 3타 앞 모으기: 첫 칸에서 잠깐 멈춤
			_hitstop_left = maxf(_hitstop_left, pause)
		var st := _attack.stats() if _attack else null
		if st and _d.length_squared() > 0.0001:  # 내딛는 그림: 모으기가 끝난 뒤 치는 쪽으로
			_lunge_from = _lunge_now
			_lunge = _d.normalized() * ComboSteps.at(st.lunge_px, _attack.chain_step, 0.0)
			_lunge_t = -pause
			_lunge_out = st.lunge_out
			_lunge_back = st.lunge_back


## 평타 동작 재생 배율 (BladeBiteData.swing_speed, 없으면 1): 칼 닿는 시각(AutoAttack.melee_delay)과 같은 배율.
func swing_speed() -> float:
	var bite := player.hero.blade_bite if player and player.hero else null
	return maxf(bite.swing_speed, 0.05) if bite and bite.enabled else 1.0


## 칼이 닿은 순간: 맞았으면 지금 보여 주는 공격 동작을 잠깐 멈춘다 (달리는 중엔 다리를 멈추지 않는다).
func _on_melee_contact(_d: Vector2, hits: int) -> void:
	if player.bite.active():  # 칼이 박힌 멈춤 (BladeBite): 타마다 정해진 길이, 맞은 수와 상관없이
		_hitstop_left = player.bite.left()
	elif player.hero and player.hero.blade_bite and player.hero.blade_bite.enabled:
		_hitstop_left = 0.0  # 칼 박힘 영웅은 그 데이터만 (쾌검 1·2타 0 = 멈추지 않고 지나감, 일반 역경직으로 돌아가지 않게)
	elif _oneshot_left > 0.0 and _oneshot.begins_with("attack") and not GameTime.is_stopped():  # 기술 멈춤·마무리 슬로우와 겹치지 않게
		_hitstop_left = Feedback.feel_data().impact_data().hero_hitstop(hits, _attack != null and _attack.last_heavy)


## 동작 한 번 길이(초) = 칸 수 ÷ fps (시트에 없으면 fallback).
func anim_seconds(anim: String, fallback: float) -> float:
	if _sheet == null or not _sheet.has_anim(anim):
		return fallback
	var i := _sheet.anim_names.find(anim)
	return _sheet.frame_count(anim) / maxf(_sheet.fps[i], 1.0)


## 실제 걷기 속도 기준으로 달리는 중인지 (문턱 두 개로 깜빡임 방지).
## 원거리: 영웅 데이터가 고른 던지는 동작 (비면 동작 없음), 서 있을 때만.
func _on_ranged_windup(_d: Vector2) -> void:
	var atk := player.hero.attack if player.hero else null
	var anim := String(atk.ranged_anim) if atk else "attack"
	if _attack and anim != "":
		anim = _attack.ranged_anim_now()  # 연타 2·3번은 throw2·throw3
	if anim != "" and (not is_moving() or (atk and atk.throw_while_moving)):  # 걸으며 던지기 (세종, 시험판 6)
		play_oneshot(anim, anim_seconds(anim, atk.ranged_anim_time if atk else 0.35))


func is_moving() -> bool:
	if player.walk_locked:  # 모으는 중: 끌기는 조준만이라 걷는 그림이 아니다 (모으는 자세 유지, 사용자 6d0635c "순신이 일어남")
		_running = false
		return false
	var top := maxf(player.move_speed, 1.0)
	var ratio := player.walk_velocity().length() / top
	if player.move_input.length() > 0.1:
		ratio = maxf(ratio, player.move_input.length())
	var feel := Feedback.feel_data()
	_running = ratio > (feel.run_exit if _running else feel.run_enter)
	return _running


func play_oneshot(anim: String, seconds: float, from_frame: int = 0, speed: float = 1.0) -> void:
	_oneshot = anim
	rig_alias = false
	_oneshot_left = seconds
	_hold_left = 0.0
	_oneshot_from = from_frame
	_oneshot_speed = speed
	_follow_at = -1.0
	_oneshot_total = seconds
	_over_hurt = player != null and player.hurt_time_left() > 0.0
	_over_fx = false
	_restart = true  # 같은 이름 동작이 연달아 와도 처음부터
	if player and player.bite:
		player.bite.end_release()


## 지금 보여줄 애니메이션 이름 (상태 우선순위: 사망 > 대시 > 피격 > 공격 > 달리기 > 대기).
func current_anim() -> String:
	_posing = false
	if player.is_dead():
		return "death"
	if player.is_dashing():
		return DashDirection.anim(player, _sheet)  # 돌진 베기·뒤로 뛰기 (시트에 없으면 dash)
	if player.knock.active():  # 날아감·쓰러짐: 맞은 자세 그대로 (HeroKnockFx가 눕힘)
		return "hit"
	if player.hurt_time_left() > 0.0 and player.hurt_elapsed() < Feedback.feel_data().reaction_data().hero_hit_anim_time 			and not (_oneshot_left > 0.0 and (_over_hurt or _guard_pose())):  # 맞는 중에 친 타·버티며 휘두르는 타는 보인다
		return "hit"
	if _oneshot_left > 0.0:
		return _oneshot
	if _caster and _caster.is_charging() and not is_moving():  # 충전: 시전 동작 첫 칸(모으는 자세)
		var pose := CastAnim.charge_pose(_caster.def_of(SkillCaster.Slot.CHARGE), _sheet)
		_posing = pose != ""
		if _posing:
			return pose
	if _hold_left > 0.0 and not is_moving():  # 연타 사이: 대기 자세로 튀지 않고 마지막 자세 유지
		return _oneshot
	if is_moving():
		return "run"
	return "idle"


func has_anim(anim: String) -> bool:
	return _sheet != null and _sheet.has_anim(anim)


## 시트에 없는 동작은 비슷한 것으로 대신한다 (AI 3D 모델은 동작이 일부 빠질 수 있다).
func available_anim(anim: String) -> String:
	if _sheet == null or _sheet.anim_names.is_empty() or _sheet.has_anim(anim):
		return anim
	if anim == "dash" and _sheet.has_anim("run"):
		return "run"
	return "idle" if _sheet.has_anim("idle") else _sheet.anim_names[0]


func _update_sprite(delta: float) -> void:
	if _hitstop_left > 0.0:  # 멈춘 동안은 공격 동작 시간도 흐르지 않는다
		_hitstop_left = maxf(_hitstop_left - delta, 0.0)
	elif _oneshot_left > 0.0:  # 풀리며 빨라지는 동안은 그림만큼 빨리 (멈춘 만큼 되찾아 한 번 휘두르는 길이는 그대로)
		_oneshot_left = maxf(_oneshot_left - delta * (player.bite.anim_speed() if player.bite.releasing() else 1.0), 0.0)
		if _oneshot_left <= 0.0 and (_oneshot.begins_with("attack") or _oneshot.begins_with("throw") 				or _oneshot.begins_with("cast")):
			_hold_left = Feedback.feel_data().combo_hold_time
	else:
		_hold_left = maxf(_hold_left - delta, 0.0)
	var ad := player.hero.attack if player.hero else null  # 몸 돌리는 빠르기 (FaceTarget.turn, 0이면 바로)
	body_look_left = maxf(body_look_left - delta, 0.0)
	var want := body_look if body_look_left > 0.0 and not player.is_dashing() else FaceTarget.shown_dir(player)
	_shown_facing = FaceTarget.turn(_shown_facing, want, ad.face_turn_speed if ad else 0.0, delta, player.is_dashing())
	_dir = _sheet.dir_index_sticky(_shown_facing, _dir, Feedback.feel_data().dir_margin_deg)
	var dir := _dir
	var anim_name := StringName("%s_%d" % [available_anim(current_anim()), dir])
	var feel := Feedback.feel_data()
	_blend.tick(delta)
	if _restart and current_anim() == _oneshot:
		_restart = false
		_blend.snapshot(_sprite, feel.anim_blend_time, feel.anim_blend_alpha)
		_sprite.play(anim_name)
		_sprite.frame = mini(_oneshot_from, _sprite.sprite_frames.get_frame_count(anim_name) - 1)
	elif _sprite.animation != anim_name:
		var frame := _sprite.frame
		var same_anim := _base(_sprite.animation) == _base(anim_name)
		if not same_anim:
			_blend.snapshot(_sprite, feel.anim_blend_time, feel.anim_blend_alpha)
		_sprite.play(anim_name)
		if same_anim:  # 방향만 바뀌면 프레임 이어서
			_sprite.frame = mini(frame, _sprite.sprite_frames.get_frame_count(anim_name) - 1)
	PlayerSpriteLook.apply(self, delta, feel)  # 색·z·동작 빠르기·자세 붙잡기 (PlayerSpriteLook)


## 대시 착지 (무게감): 발 기준 눌림, 그림 잠깐 멈칫, 발밑 먹 튐, 무거운 영웅은 흔들림·화면 밀림.
func on_land() -> void:
	PlayerPose.land(self)


## 방향 번호를 뗀 동작 이름 ("cast_tap_3" → "cast_tap").
static func _base(n: StringName) -> String:
	var s := String(n)
	return s.substr(0, s.rfind("_"))


## 내딛기 곡선 (순수 계산): 0 → out초에 1(빠르게 나감) → back초에 걸쳐 0. 음수 시간(모으는 중)은 0.
static func lunge_curve(t: float, out: float, back: float) -> float:
	if t <= 0.0:
		return 0.0
	if t < out:
		return 1.0 - pow(1.0 - t / maxf(out, 0.001), 2.0)
	return clampf(1.0 - (t - out) / maxf(back, 0.001), 0.0, 1.0)


## 피격 표시 (R3): 맞은 순간 흰 번쩍임, 무적 동안 깜빡임 (대시 중에는 대시 색 그대로).
## 가벼운 맞음 번쩍이 끝나는 실제 시각(ms) (PlayerHurt.light, DeathBeatData.light_flash_time).
var _light_until_ms: int = 0


func _on_light_hurt(_amount: int) -> void:
	_light_until_ms = Time.get_ticks_msec() + int(DeathBeatData.get_default().light_flash_time * 1000.0)


func hurt_tint(tint: Color) -> Color:
	if Time.get_ticks_msec() < _light_until_ms and not player.is_dashing() and not player.is_dead():
		return DeathBeatData.get_default().light_flash_color
	if player.hurt_time_left() <= 0.0 or player.is_dashing() or player.is_dead():
		return tint
	var d := Feedback.feel_data().reaction_data()
	var t := player.hurt_elapsed()
	var drives := HeroHitFlash.drives(_sprite)  # 3D 영웅은 셰이더가 번쩍 (HeroHitFlash): 곱셈 번쩍·번쩍 구간 깜빡임을 쉰다
	var c := d.hero_flash_color if t < d.hero_flash_time and not drives else tint
	if t >= d.hero_flash_time and int(t * d.blink_hz) % 2 == 1 and not (drives and HeroHitFlash.in_window(t)):
		c.a = tint.a * HeroHitFlash.blink_alpha(d, GroundHitFx.stage)
	return c


## 달리기 동작 속도: 실제로 빨리 갈수록 빨리 (가속 중엔 천천히 → 발이 땅에 붙어 보인다).
func run_anim_speed() -> float:
	var ratio := player.walk_velocity().length() / maxf(player.move_speed, 1.0)
	var feel := Feedback.feel_data()
	var k := player.hero.run_anim_scale if player.hero else 1.0  # 영웅마다 보폭 맞춤 (발이 땅에 붙게, F3)
	return clampf(ratio, feel.run_anim_min, feel.run_anim_max) * k


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_t += delta
	_hop_y = BackHop.lift(self, player, _hop_y)  # 뒤로 훌쩍 (그림만 띄움)
	if _sprite:
		_update_sprite(delta)
	if player.is_dashing():
		_trail.append(player.global_position)
		if _trail.size() > 8:
			_trail.remove_at(0)
	elif _trail.size() > 0:
		_trail.remove_at(0)
	queue_redraw()


func _trail_color() -> Color:
	return PlayerViewDraw.trail_color(self)


func _draw() -> void:
	PlayerViewDraw.draw(self)


## 휘두르는 동안 버팀이면 맞아도 휘두르는 그림 그대로 (SwingGuardData.keep_pose).
func _guard_pose() -> bool:
	var g := player.hero.swing_guard if player and player.hero else null
	return g != null and g.keep_pose and player.swing_guarded()


## 지금 그려진 몸이 보는 쪽 (부드럽게 도는 중·기술 몸짓 포함). 아직 없으면 ZERO (BehindTell '등 뒤' 기준).
func shown_facing() -> Vector2:
	return _shown_facing
