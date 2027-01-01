class_name EnemySprite
extends RefCounted
## 적 스프라이트 만들기·고르기·색 (enemy.gd가 400줄을 넘지 않게 나눔).


## modulate 알파에 번쩍임 양을 싣는 밑값 (셰이더 enemy_rim·enemy_live의 vertex가 1.5 이상이면 번쩍임으로 푼다).
const FLASH_BASE := 2.0
const STRIKE_BASE := 4.0  ## 치기 직전 호박빛의 양도 알파에 (셰이더 strike_v)
## 예고 중인 적은 맞음 번쩍임을 이만큼만, 치기 직전엔 곧 친다는 번쩍임이 맞음 번쩍임을 이긴다 (사용자 12-14 '마':
## 순신 기술에 맞으며 예고하는 대장이 흰 실루엣이 되어 예고가 묻히던 것). 보이는 것만, 판정·시간 그대로.
const TELL_HIT_FLASH := 0.3
## 그림 텍스처가 구운 칸보다 몇 배 큰가 (3D 화면 render_scale, EnemySprite3D가 넣는다). 없으면 1.
const TEX_RATIO := &"tex_ratio"
## 3D 칸을 늘 넓힌 배 (Live3DHeroData.room): 그림 칸 높이로 키를 재는 곳은 이만큼 나눈다 (체력 막대·방패가 뜨지 않게).
const ROOM := &"cell_room"


## 그림 크기 배율 = 몸 크기 배율 × 그림만의 배율 (크기 기준표, Enemy.art_mult). 그림을 따라가는 것(그림자·고리·체력띠·이름·효과)은 이것을,
## 판정(몸·닿는 거리·밀침)은 size_mult를 쓴다.
static func look(e: Enemy) -> float:
	return e.size_mult * e.art_mult


## 쉬는 자리 스프라이트 배율: 데이터 배율 × 그림 크기 배율 ÷ 텍스처 배율.
static func base_scale(e: Enemy) -> float:
	return e.data.sprite_scale * look(e) / float(e.get_meta(TEX_RATIO, 1.0))


static func setup(e: Enemy) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	var no_bake := EnemySprite3D.sheetless(e.data)  # 구운 그림을 안 쓰는 3D 적: 이름만 있는 빈 칸 (시트를 읽지 않는다)
	s.sprite_frames = EnemySprite3D.PV3D.single_frames(e.data.sprite_sheet, null) if no_bake else e.data.sprite_sheet.shared_sprite_frames()
	s.scale = Vector2.ONE * e.data.sprite_scale * look(e)
	s.position = e.data.sprite_offset
	s.modulate = e.data.sprite_tint
	s.material = EnemyLook.material_for(e.data, e.affix)  # 군대별 테두리·밝기 (잘 보이게)
	e.add_child(s)
	e.sprite = s
	GuardIcon.attach(e)  # 머리 위 막힘 방패 (우두머리·정예 이상 막는 적만, 12-17)
	if not EnemySprite3D.attach(e) and no_bake:  # 3D가 준비된 적(보스부터)은 3D 화면 한 칸으로 (끄면·없으면 구운 그림 그대로)
		s.sprite_frames = e.data.sprite_sheet.shared_sprite_frames()  # 모델이 깨졌다: 구운 그림으로
	return s


## 물리 걸음마다 Enemy가 부른다. 잡몹은 두 걸음에 한 번만 동작·방향을 고른다 (S20 몰릴 때 적 물리의 약 3할이 여기,
## 2026-12-03). 그림 재생은 AnimatedSprite2D가 스스로 하므로 그대로 흐른다. 공격 상태가 바뀐 걸음(예고 시작·침·되돌림)과
## 맞음 반응·날아감·맞기 직전은 바로.
const SNAP_WINDUP := 0.25  ## 예고가 이만큼(초) 남으면 매 걸음. 난이도의 번쩍임·떨림이 더 일찍이면 그때부터


## 시뮬 걸음 번호 (결정적 시뮬이 넣음, 12-20): 시뮬은 한 물리 프레임 안에서 여러 걸음을 돌아 Engine 걸음 번호가 판마다 다르다.
static var step_clock: Callable


static func tick(e: Enemy, busy: bool, frame: int = -1) -> void:
	if frame < 0:
		frame = int(step_clock.call()) if step_clock.is_valid() else Engine.get_physics_frames()
	var now := lively(e)
	var state := e.attack.state if e.attack else EnemyAttack.State.READY
	var due := now or e.sprite_lively or state != e.sprite_state  # 반응이 끝난 걸음도 한 번 더 (자세가 남지 않게)
	e.sprite_lively = now
	if due or (frame + e._seed_id()) % 2 == 0:  # 버릇 씨앗 (시뮬은 나온 차례 — 인스턴스 id면 실행마다 짝·홀이 바뀌어 판이 갈렸다, 12-20). frame: 물리 걸음 번호, 그리기 프레임당 한 번이면 그 프레임 번호 (EnemySpriteFrame)
		e.sprite_state = state
		update(e, busy)


## 몸 자체가 매 걸음 골라야 하는 적: 정예·중간·우두머리·변종·3D 몸 (EnemySpriteFrame도 이들은 걸음마다).
static func every_step(e: Enemy) -> bool:
	return e.data.is_elite or e.affix != null or CritterSwat.is_boss_tier(e) or EnemySprite3D.rig_of(e) != null


## 매 걸음 골라야 하는 때: 정예·중간·우두머리·변종·3D 몸, 그리고 잡몹이라도 맞음 반응·날아감·뛰기·정해진 자세·맞기 직전.
static func lively(e: Enemy) -> bool:
	if every_step(e):
		return true
	if e.flash_left() > 0.0 or (e.launch != null and (e.launch.active() or e.launch.lift() > 0.0)) or AirJuggle.height(e) > 0.0 \
			or (e.reaction != null and e.reaction.is_moving()):  # 뜬 몸(띄우기·살짝 뜸·떨어지는 중)도 매 걸음
		return true
	if e.attack != null and e.attack.state == EnemyAttack.State.WINDUP:
		var tell := TellShowData.get_default().flash_time_for(e.difficulty_mode, Enemy.ai_data().strike_flash_time)
		if e.attack.data.leap:  # 크게 뛰는 몸: 오르내림이 매끄럽게
			return true
		if e.attack.windup_left() <= maxf(SNAP_WINDUP, tell + e.get_physics_process_delta_time()):
			return true
	return (e.brain != null and e.brain.is_hopping()) or e.has_meta(&"pose") or e.has_meta(RisingRockFx.RAISED) or e.has_meta(GwSlabRide.RAISED) or e.has_meta(FlyLand.DOWN)


## 걷기 재생 배율: 제 이동 속도면 1, 느리면 느리게 (너무 느리거나 빠르지 않게 0.4~1.3).
static func walk_rate(speed: float, full: float) -> float:
	return clampf(speed / maxf(full, 1.0), 0.4, 1.3)


## 상태 → 애니메이션 (맞는 동작 > 공격 중 > 이동 > 대기), 방향은 대상 쪽.
static func update(e: Enemy, busy: bool) -> void:
	var sheet := e.data.sprite_sheet
	var a := e.attack
	var anim := "idle"
	var down := e.reaction != null and e.reaction.is_down()
	var fell := FallPose.of(e) if down else []  # 넘어짐 동작이 없는 졸병: 죽는 동작의 칸으로 (방패병은 무릎)
	var posed := pose_anim(e)
	var wall := ShieldPose.cell(e, busy) if not down else -1  # 방패 벽: 방패가 몸 앞에 선 칸
	if wall >= 0 and sheet.has_anim("attack"):
		anim = "attack"
	elif posed != "" and not down:  # 정해진 시간 동안 보이는 동작 (보스 단계 전환 외침 등, BossStaging)
		anim = posed
		busy = false
	elif not fell.is_empty():
		anim = fell[0]
	elif down:  # 넘어짐 (B8): 넘어짐 동작이 있으면 그것, 없으면 맞는 동작 마지막 칸을 눕힌다 (pose)
		anim = "down" if sheet.has_anim("down") else ("hit" if sheet.has_anim("hit") else "idle")
	elif ((e.launch and e.launch.active()) or AirJuggle.flying(e)) and sheet.has_anim("fly"):  # 크게 날아가는·띄워진 동안 (가벼운 적, HitWeightData)
		anim = "fly"
	elif e.reaction and e.reaction.shows_hit_anim() and sheet.has_anim("hit") 			and not (busy and e.reaction.tier != HitReaction.Tier.TRASH):  # 정예·우두머리는 공격 중이면 공격 자세 (맞음은 번쩍임·흔들림만)
		anim = "hit"
	elif busy and WindupBeat.charge_wait(e):  # 돌진 예고: 달리던 자세로 멈춰 있지 않고 젖혀 버팀 (36)
		anim = WindupBeat.ATTACK
	elif busy and a and sheet.has_anim(String(a.data.anim)):
		anim = String(a.data.anim)
	elif busy and sheet.has_anim("attack"):
		anim = "attack"
	elif e.velocity.length() > EnemyMotionData.get_default().idle_below:
		anim = "run"
	var face := Vector2.DOWN
	var ride := RiderStance.face(e, busy)
	if ride != Vector2.ZERO:
		face = ride  # 기마: 머리가 가는 쪽 (두세 걸음으로 돌아선다, 37)
	elif busy and a:
		face = a.aim_dir
	elif e.has_meta(BossDebuff.META) and BossDragRun.riding(e):
		face = BossDragRun.riding(e).way  # 올가미로 끌고 달림: 달리는 쪽을 본다 (29)
	elif e.has_meta(ShieldBlock.FACE) and ShieldGrunt.active(e):
		face = ShieldMarch.look(e, e.get_meta(ShieldBlock.FACE))  # 방패병: 그림도 막는 앞면 쪽 (천천히 도는 것이 보여야 돌아가 칠 수 있다)
	elif e.target and is_instance_valid(e.target):
		face = e.target.global_position - e.global_position
	face = EnemyMotion.face(e, FallPose.look(e, face) if not fell.is_empty() else face, busy)  # 몸 돌림 무게 (8방향 바로 휙 대신, 그림만)
	var dir := EnemyMotion.dir_of(e, face)
	var same_anim := anim == e.sprite_anim
	if anim != e.sprite_anim or dir != e.sprite_dir:  # 이름은 동작·방향이 바뀔 때만 새로 만든다 (걸음마다 글자 만들기, 2026-12-03)
		e.sprite_anim = anim
		e.sprite_dir = dir
		e.sprite_name = StringName("%s_%d" % [anim, posmod(dir + int(fell[2]), sheet.directions) if not fell.is_empty() else dir])
	if e.sprite.animation != e.sprite_name:
		var f := e.sprite.frame
		var fp := e.sprite.frame_progress
		e.sprite.play(e.sprite_name)
		if same_anim and sheet.is_loop(anim):
			e.sprite.set_frame_and_progress(f, fp)  # 방향만 바뀜: 걸음 박자를 이어 간다 (처음 칸으로 튀지 않게)
		elif not same_anim:
			EnemyMotion.start_frame(e, anim)  # 무리 박자 흩기
	e.sprite.speed_scale = 1.0
	# 걸음 속도를 실제 이동에 맞춘다 (느려지거나 대형으로 천천히 갈 때 발이 미끄러지지 않게 + 적마다 구운 걸음 폭 고침, EnemyMotion)
	if anim == "run" and not busy:  # 돌진 공격의 run은 몸을 트윈이 옮겨 빠르기가 0으로 읽힌다 → 제 빠르기 (독립 검토 12-13)
		e.sprite.speed_scale = EnemyMotion.run_rate(e, MountStride.moved_speed(e) if MountStride.tracks(e) else e.velocity.length())
	elif anim == "run" and MountStride.tracks(e):  # 기마·잰 적 돌진·예고 달림: 트윈이 옮긴 몸도 실제 간 빠르기로 매 갱신, 서 있으면 달리던 자세로 멈춤 (제자리 뜀 없게)
		MountStride.busy_apply(e)
	var gait_dt := EnemyGait.elapsed(e)
	var hopping := e.brain != null and e.brain.is_hopping()
	StepHop.tick(e, gait_dt, anim == "run" and not busy and not hopping, down or (e.launch != null and e.launch.active()))  # 메뚜기: 걷는 동안 그림만 통통
	EnemyGait.tick(e, gait_dt, anim == "run" and not busy and not down)  # 출발 숙임·멈춤 젖힘·디딤 (영웅과 같은 셈)
	if anim == "fly":  # 날아간 만큼 칸을 고른다
		var nf := sheet.frame_count(anim)
		e.sprite.speed_scale = 0.0
		e.sprite.frame = mini(int(FlyLand.share(e, FlyLand.phase(e)) * nf), nf - 1)  # 내려오며 되감아 발부터 (FlyLand)
	elif not fell.is_empty():
		e.sprite.speed_scale = 0.0
		e.sprite.frame = fell[1]
	elif down:
		var n := sheet.frame_count(anim)
		e.sprite.speed_scale = 0.0
		e.sprite.frame = mini(int(e.reaction.down_progress() * n), n - 1) if anim == "down" else n - 1
	elif wall >= 0:
		e.sprite.speed_scale = 0.0
		e.sprite.frame = mini(wall, sheet.frame_count(anim) - 1)
	elif busy and a and anim != "hit" and not sheet.is_loop(anim):  # 무기와 피해 시점 맞추기 (W2): 예고·회복에 맞춰 칸을 직접 고른다 (돌진처럼 되풀이 동작은 그냥 돈다)
		e.sprite.speed_scale = 0.0
		var wr := BossMotion.ratios(e)  # 우두머리급: 빨리 치켜들고 버팀, 친 자세 버팀 (BossMotion, 그림만)
		var cells := GruntSwing.cells(e)  # 졸병: 가장 젖힌 칸·맞는 순간 칸
		var hit_at := cells.y if cells.y >= 0 else sheet.strike_frame(anim)
		var beat := WindupBeat.frame(e, anim)  # 중장: 가장 크게 젖힌 칸에서 머물고, 맞는 순간 무기가 내려온 칸 (36)
		if beat >= 0:
			e.sprite.frame = beat
		elif cells.x >= 0 and a.state == EnemyAttack.State.WINDUP:
			e.sprite.frame = GruntSwing.cell(a, cells.x, mini(hit_at, sheet.frame_count(anim) - 1))
		else:
			e.sprite.frame = AttackTiming.enemy_frame(a.state == EnemyAttack.State.RECOVER, wr.x, wr.y, hit_at, sheet.frame_count(anim))
	EnemySprite3D.sync(e, anim, face, busy and a != null and anim != "hit" and not sheet.is_loop(anim) and not down)
	FlyLand.track(e, anim)
	FlyCell.tick(e)  # 솟는 몸이 3D 칸 위에서 잘리지 않게 (37)
	pose(e, EnemyHalt.shake_px(e))  # 우두머리 예고 중 맞음: 멈춤 없이 떨림만


## 정해진 시간(초, 시뮬 시계도 따르는 EnemyAttack.now_sec) 동안 anim을 보인다 (시트에 있을 때만). 처음부터 튼다.
static func show_pose(e: Enemy, anim: StringName, seconds: float) -> void:
	if e == null or e.data == null or e.data.sprite_sheet == null or not e.data.sprite_sheet.has_anim(String(anim)):
		return
	e.set_meta(&"pose", [String(anim), EnemyAttack.now_sec() + seconds])
	if e.sprite:
		e.sprite.stop()


static func pose_anim(e: Enemy) -> String:
	if not e.has_meta(&"pose"):
		return ""
	var p: Array = e.get_meta(&"pose")
	if EnemyAttack.now_sec() >= float(p[1]):
		e.remove_meta(&"pose")
		return ""
	return p[0]


## 공격 동작의 맞닿는 프레임에서 무기 끝 (월드 좌표). 기록이 없으면 몸 가운데 + 겨눈 방향 × 몸 반경.
static func weapon_tip(e: Enemy, anim: String, dir: Vector2) -> Vector2:
	var fallback := dir.normalized() * e.body_radius * e.size_mult  # 기록 없을 때는 몸 판정 가장자리 (판정 쪽이라 size_mult 그대로, 크기 기준표 12-13)
	if e.sprite == null or e.data == null or e.data.sprite_sheet == null:
		return e.global_position + fallback
	var sheet := e.data.sprite_sheet
	var px := sheet.tip(anim, sheet.dir_index(dir), sheet.strike_frame(anim))
	# 그림 자세(떨림·눌림·젖힘)는 빼고 쉬는 자리에서 (판정은 그대로, pose 머리말): 예고 끝 떨림은 실제 시계라
	# 같은 씨앗 시뮬에서도 탄이 나가는 자리가 달라졌다.
	var rest := Vector2.ONE * e.data.sprite_scale * look(e)
	return e.global_position + AttackTiming.tip_offset(px, e.data.sprite_offset * look(e), rest, fallback)


## 맞는 동작을 첫 프레임부터 (개별 멈춤 동안은 이 프레임에 멈춘 채 떤다).
static func start_hit(e: Enemy) -> void:
	var sheet := e.data.sprite_sheet
	if not sheet.has_anim("hit") or not FallPose.of(e).is_empty():  # 누운 몸은 맞아도 벌떡 서지 않는다
		return
	var face := Vector2.DOWN
	if e.target and is_instance_valid(e.target):
		face = e.target.global_position - e.global_position
	e.sprite.play(StringName("hit_%d" % sheet.dir_index(face)))
	e.sprite.frame = 0
	EnemySprite3D.restart_hit(e)


## 그림 자세: 발 기준 눌림·젖힘·기울기 (판정은 그대로) + 멈춤 떨림(shake_px) + 뛰기 높이 + 색.
## 예고 끝 몸 떨림 (px, 번쩍이는 동안만): 맞기 직전임을 몸으로도 알린다.
static func windup_shake(e: Enemy) -> float:
	var ai := Enemy.ai_data()
	var ts := TellShowData.get_default()  # ③ 가: 더 일찍·세게 (아니면 그대로)
	var px := ts.shake_px_for(e.difficulty_mode, ai.windup_shake_px)
	if px <= 0.0 or e.attack == null or BossCounter.covers_flash(e) or not e.attack.is_flashing(ts.flash_time_for(e.difficulty_mode, ai.strike_flash_time)):
		return 0.0
	return sin(Time.get_ticks_msec() * 0.001 * TAU * ai.windup_shake_hz) * px


static func pose(e: Enemy, shake_px: float) -> void:
	if e.launch and e.is_stunned():
		e.launch.drop_lift()  # 끌려 뜬 채 기절하지 않게 (Codex b61bcce3)
	var r := e.reaction
	var fallen := r != null and r.is_down()  # 선 몸은 넘어짐 칸을 묻지 않는다 (FallPose·ShieldPose는 넘어졌을 때만 값이 있다)
	var belly := BossFlingView.body(e) if e.has_meta(BossFlingView.BODY) else []  # 오이당 배 튕기기: 꾹꾹 눌렸다 들이받음 (27) — 제 웅크림·내딛기 대신
	var bm: Array = [belly[0], belly[1], 0.0] if not belly.is_empty() else BossMotion.pose(e)  # 우두머리급 예고 웅크림·침 내딛기 (그림만)
	var sq: Vector2 = (r.squash_mult() if r else Vector2.ONE) * (bm[0] as Vector2) * CommanderMoves.tell_squash(e) * JumpLook.squash(e) * FlyLand.squash(e) * (FallPose.squash(e) if fallen else Vector2.ONE)  # 적장 행동 티 (몸 낮춤)
	var size := Vector2.ONE * base_scale(e) * sq
	var gp := GallopRun.lift(e)  # 졸병 기마: 다리 박자에 뜸
	var rp := EnemyMotion.recover_pose(e)  # 밀린 뒤 다시 서기
	var gt := EnemyGait.pose(e)  # 달리기 몸무게 — 밀림(gt[2])은 영웅 키 기준 세계 px라 그려진 크기(look)만 곱한다 (TEX_RATIO는 배율만 바꾸고 자리는 세계 px, 3D 대장도 같음)
	sq *= (rp[0] as Vector2) * (gt[0] as Vector2)
	var four := MountSteady.on(e)  # 네 발 몸: 그림째 기울기·눌림에 상한 (35)
	if four:
		sq = MountSteady.squash(sq, EnemyMotionData.get_default())
	size = Vector2.ONE * base_scale(e) * sq
	var turn: float = (r.tilt() if r else 0.0) + EnemyHitLean.apply(e) + float(bm[2]) + float(rp[1]) + float(gt[1])
	if r and ((e.launch and e.launch.active()) or AirJuggle.flying(e)) and not e.data.sprite_sheet.has_anim("fly"):  # 날아가는 동작이 없으면 그림을 돌린다 (launch_spin_deg)
		turn += r.launch_spin(_fly_progress(e), e.launch.dir().x if e.launch.active() else e.last_hit_dir().x)
	var kneels := fallen and not ShieldPose.fall(e).is_empty()  # 무릎 꿇는 방패병: 띄우지 않는다
	if fallen and not FallPose.of(e).is_empty():  # 제 칸으로 넘어진다: 돌리지 않는다
		turn = 0.0
	elif r and r.is_down() and not e.data.sprite_sheet.has_anim("down"):
		turn = r.down_tilt(Feedback.feel_data().impact_data().down_tilt_deg)
	var roar := FrenzyRoarMotion.offset(e)  # 광폭 포효 몸짓: 젖힘·커짐·떨림 (없으면 [0, 1, 0])
	turn += float(roar[0])
	size *= float(roar[1])
	size *= AirLook.body_scale(e)  # 띄워진 몸: 높이 따라 살짝 크게 (20.9 '위로 띄워야지')
	var up := JumpLook.height(e)
	var air := JumpLook.rise(up) if not AirJuggle.flying(e) else 0.0  # 뛰어 뜬 몸: 조금 크게, 땅 그림자는 작고 옅게 (사용자 12-29)
	JumpLook.track(e, air, up)
	size *= JumpLook.body_scale(air)
	var presence := BossDuelPresence.step(e, e.get_physics_process_delta_time())  # 맞서는 장수: 간판 쓸기 예고·체크 동안 그림만 크게
	size *= presence
	if e.has_meta(PilsalLobAnswer.BODY):  # 오이당: 침을 삼켜 부풀고 뒤집힘 (12-22)
		var gulp := PilsalLobAnswer.body(e)
		turn += gulp.x
		size *= Vector2(gulp.y, gulp.z)
	if e.has_meta(BossSwallow.BODY):  # 영웅을 삼킨 동안 불룩, 두드리면 들썩 (12-23)
		var full := BossSwallow.body(e)
		turn += full.x
		size *= full.y
	var tied := PilsalLassoBody.pose(e)  # 갈로한: 올가미에 휘청·넘어짐 (12-23)
	turn += tied.x
	size.x *= tied.y
	if four and not (r and r.is_down() and not e.data.sprite_sheet.has_anim("down")):  # 눕히는 그림만 빼고
		turn = MountSteady.turn(turn, EnemyMotionData.get_default())
	var off := e.data.sprite_offset * look(e) * presence * JumpLook.body_scale(air)
	off.y *= sq.y * float(roar[1])  # 발(원점)은 제자리에 두고 몸만 눌린다 (커질 때도 발은 그대로)
	var lift := up + (r.down_lift() if r and not kneels else 0.0) + AirLook.height(e) - FixedGiant.sink(e) - PilsalIceSink.depth(e) - DeepSealFx.depth(e) + maxf(RisingRockFx.raised(e), GwSlabRide.raised(e)) + gp
	var at := off + (r.lean_offset() if r and not (four and r.lean == null) else Vector2.ZERO) + (bm[1] as Vector2) + (gt[2] as Vector2) * (0.0 if four else look(e)) + Vector2(shake_px + windup_shake(e) + float(roar[2]), -lift)
	at += off.rotated(float(roar[0]) + tied.x) - off + PilsalLassoBody.foot_shift(e, absf(off.y))  # 젖힘은 발을 축으로 (몸 가운데를 축으로 돌리면 발이 미끄러진다)
	var col := flash_color(e)
	if CanvasHold.stiff(e):  # 화폭 긴 가둠: 동작이 멎고 먹빛이 든다
		e.sprite.speed_scale = 0.0
		col = col.lerp(Color(Ink.INK, col.a), CanvasHold.INK_K)
	# 같은 값은 다시 쓰지 않는다 (쓸 때마다 변환·그리기 알림)
	if e.sprite.scale != size:
		e.sprite.scale = size
	if e.sprite.rotation != turn:
		e.sprite.rotation = turn
	if e.sprite.position != at:
		e.sprite.position = at
	if e.sprite.modulate != col:
		e.sprite.modulate = col


## 피격 번쩍임 > 곧 친다는 번쩍임 > 원래 색. 매복 중이면 흐릿하게.
static func flash_color(e: Enemy) -> Color:
	var base := e.data.sprite_tint if e.data else Color.WHITE
	var feel := Feedback.feel_data()
	var f := e.flash_left()
	var c := base
	var tell_on := e.attack != null and e.attack.state == EnemyAttack.State.WINDUP
	var striking := tell_on and not BossCounter.covers_flash(e) and e.attack.is_flashing(TellShowData.get_default().flash_time_for(e.difficulty_mode, Enemy.ai_data().strike_flash_time))
	if striking:
		f = 0.0  # 치기 직전: 곧 친다는 번쩍임이 이긴다
	var total := BossFlash.total(e, feel.flash_time)  # 대장급은 BossFlashData.flash_time (실제 시간)
	if f > 0.0 and e.sprite and e.sprite.material:
		# 셰이더가 번쩍임 색을 섞는다. 양은 modulate 알파에 (FLASH_BASE + 양) — 적마다 다른 값을 재질·instance uniform 없이 넘긴다.
		# 곱하기 밝기는 어두운 그림을 하얗게 못 만든다
		var r := e.reaction
		var amount := r.flash_amount(f, total, minf(feel.flash_peak_time, total)) if r else 0.0
		var fr := BossFrame.of(e)
		if fr and BossBreak.broken(e):  # 보스 틀 그로기: 번쩍임을 짧고 옅게 (흰 실루엣이 필살처럼 보이지 않게, 메인 12-10 — 맞음 반응은 남김)
			amount = amount * fr.groggy_flash if f > total * 0.5 else 0.0
		if tell_on:
			amount *= TELL_HIT_FLASH
		if r and r.data:
			amount *= r.data.giant_flash if GiantForm.grown(e) else r.data.flash_mult(e.data)  # 초거대: 번쩍 약하게 (12-14)
		if amount > 0.0:
			c.a = FLASH_BASE + amount
			return c
	elif f > 0.0:
		var v := 2.6 if f > total - minf(feel.flash_peak_time, total) else 1.8
		c = Color(v, v, v)
	elif striking:  # 공통 규칙: 맞기 직전 번쩍 (③ 가: 더 일찍)
		if e.sprite and e.sprite.material and BossCounter.glow(e) == Color.WHITE and e.modulate.a >= 0.99:  # 호박빛: 양을 알파에 실어 셰이더로 (맞은 번쩍과 같은 길). 비치는 가짜 분신은 부모 알파가 곱해져 양이 깨지니 예전 길
			var ts := TellShowData.get_default()
			var since := ts.flash_time_for(e.difficulty_mode, Enemy.ai_data().strike_flash_time) - (e.attack.strike_left() if ts.no_floor(e.difficulty_mode) else e.attack.windup_left())
			return Color(base, STRIKE_BASE + ts.strike_body(since))
		c = base * Enemy.ai_data().strike_flash
	c *= BossCounter.glow(e)  # 카운터 신호 금빛 번쩍 (창 동안)
	c.a = e.brain.alpha() if e.brain else 1.0
	return c


## 나는 동작 칸·돌기 진행 (0~1): 띄워진 공중이면 그 진행, 아니면 크게 날아간 진행.
static func _fly_progress(e: Enemy) -> float:
	var a := AirJuggle.of(e)
	return a.progress() if a and a.active() and a.disabled else e.launch.progress()
