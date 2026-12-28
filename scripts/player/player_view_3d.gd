extends PlayerView
## 실시간 3D 영웅 그림 (시험, docs/research/live3d_spike.md). PlayerView의 상태·연출은 그대로 쓰고
## (먹 그림자, 대시 색·투명, 피격 번쩍임·깜빡임, 착지 눌림, 내딛기, 역경직 멈춤, 연타 자세 유지)
## 몸 그림만 구운 칸 대신 3D 모델을 매 프레임 그린 화면(SubViewport)으로 바꾼다.
## data/live3d/<영웅 id>.tres가 없거나 모델 파일이 없으면 구운 그림 그대로 (부모와 같다).
## 켜기: 프로젝트 설정 hh/art/live3d = true (Live3DSwitch가 PlayerView를 이 스크립트로 바꾼다).

const RIG_SCRIPT := "res://scripts/art/live3d/live3d_rig.gd"
const INK_SHADER := "res://shaders/ink_live.gdshader"
## 카메라가 내려다보는 각 (Live3DHeroData.cam_pos): 땅의 앞뒤 거리가 화면 세로에서 줄어 보이는 배율.
const DEPTH_SQUASH := 0.59
const WARM_RIG := "res://scripts/art/live3d/live3d_warm_rig.gd"

var live: Live3DHeroData
var rig: Node
## 달리며 공격 (윗몸만): 남은 시간, 동작, 처음부터 다시, 칼이 닿아 멈춘 남은 시간.
var _upper_left: float = 0.0
var _upper_anim: String = ""
var _upper_restart: bool = false
var _upper_stop: float = 0.0
var _upper_from: float = 0.0
var _stepping := false  # 시전 동작을 윗몸으로 잇는 중 (walk_casts)
var _hop_up := 0.0  # 지난 틱의 솟은 높이 (hop)
## 큰 한 방의 몸 (HeroKnockPose)과 누운 몸이 안 잘리게 넓힌 화면.
var _knock_pose := HeroKnockPose.new()
var _wide := false
var blade_face := Vector2.ZERO  ## 0이 아니면 몸이 바로 이쪽 (YiBladeTurn)
var _flew := false   # 지난 틀에 누운·재주넘는 몸이었다 (knock)
var _wide_left := 0.0  # 넓은 채로 둘 남은 초 (Live3DHeroData.wide_hold)
var _bowed := false  # 맞아서 굽히는 중 (pose_body): 내려앉은 치마가 화면 아래 끝에 잘리지 않게 넓혀 둔다
var _hit_flash := HeroHitFlash.new()


static func data_path(hero_id: StringName) -> String:
	return "res://data/live3d/%s.tres" % hero_id


func _setup_sprite(h: HeroData) -> void:
	super(h)
	_attach_live(h)


func refresh() -> void:
	super()
	if player and player.hero and _sprite:
		_attach_live(player.hero)


## 3D 모델이 있는 영웅이면 그 자료 (없으면 null: 구운 그림 그대로).
static func live_data(h: HeroData) -> Live3DHeroData:
	var path := data_path(h.id)
	if not ResourceLoader.exists(path):
		return null
	var d := load(path) as Live3DHeroData
	return d if d and ResourceLoader.exists(d.model_path) else null  # 모델이 없는 PC·APK: 구운 그림 그대로


## 3D 영웅은 구운 칸을 쓰지 않는다 (_attach_live가 3D 화면 칸으로 바꾼다): 구운 그림을 읽지 않는 같은 이름 칸만.
func _frames_for(h: HeroData) -> SpriteFrames:
	if live_data(h) != null:
		return single_frames(h.sprite_sheet, null)
	return super(h)


func _attach_live(h: HeroData) -> void:
	var old := get_node_or_null(^"BladeTrailFx")
	if old:  # 영웅이 바뀌면 옛 리그를 보던 칼끝 띠도 뗀다
		old.free()
	StrokeReveal.register(h)  # 붓 획 그어짐 (heroes 영웅의 그림 조각, 12-16 '가')
	ImpactExtras.attach(player)  # 기술 쓸 때 앞쪽 먹 물보라 (12-16 '라')
	_wide = false
	_bowed = false
	_flew = false
	_wide_left = 0.0
	if rig:
		rig.queue_free()
		rig = null
		_sprite.material = null  # 3D가 없는 영웅으로 바뀌면 구운 그림에 수묵 셰이더가 남지 않게
	live = null
	var d := live_data(h)
	if d == null:
		return
	live = d
	rig = (load(WARM_RIG) as GDScript).call("take", d)  # 판 시작에 만들어 숨겨 둔 리그 (불려 올 영웅, EnemySprite3D.warm_hero)
	var fresh := rig == null
	if fresh:
		rig = (load(RIG_SCRIPT) as GDScript).new()
	rig.name = "Live3DRig"
	add_child(rig)
	if fresh:
		rig.setup(d, durations(_sheet))
	_sprite.sprite_frames = single_frames(_sheet, rig.texture())
	var mat := ShaderMaterial.new()
	mat.shader = load(INK_SHADER)
	for key in d.ink:
		mat.set_shader_parameter(key, d.ink[key])
	_sprite.material = mat
	BladeTrailFx.attach(self, rig, _sprite, h.id)  # 칼끝 먹 띠 (heroes 영웅만, 12-16 '나')


## 동작 키 → 구운 시트의 한 번 길이(초). 같은 길이로 잘라야 피해·멈춤 시점이 그대로다.
static func durations(sheet: SpriteSheetSet) -> Dictionary:
	var out := {}
	if sheet == null:
		return out
	for i in sheet.anim_names.size():
		out[sheet.anim_names[i]] = sheet.frame_counts[i] / maxf(sheet.fps[i], 1.0)
	return out


## 부모 로직이 고르는 "<동작>_<방향>" 이름마다 칸 하나 = 3D 화면 텍스처 (부모 코드를 바꾸지 않으려고).
static func single_frames(sheet: SpriteSheetSet, tex: Texture2D) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for anim in sheet.anim_names:
		for d in sheet.directions:
			var n := StringName("%s_%d" % [anim, d])
			sf.add_animation(n)
			sf.set_animation_loop(n, true)
			sf.add_frame(n, tex)
	return sf


## 구운 칸 번호 → 잘린 동작 시각 (시트 길이 = 칸 수 ÷ fps 로 맞췄으므로 칸 ÷ fps).
func frame_time(anim: String, frame: int) -> float:
	var i := _sheet.anim_names.find(anim) if _sheet else -1
	return frame / maxf(_sheet.fps[i], 1.0) if i >= 0 else 0.0


func _update_sprite(delta: float) -> void:
	if rig == null:
		super(delta)
		return
	var restart := _restart and current_anim() == _oneshot
	var from := _oneshot_from
	super(delta)  # 타이머·색·눌림·내딛기·speed_scale(멈춤 포함)는 부모가 계산한다
	_hit_flash.tick(player, _sprite)  # 맞음 번쩍 시안 (HeroHitFlashData)
	var cur := available_anim(current_anim())
	var seek := frame_time(cur, from) if restart else -1.0
	var back := BackHop.anim_3d(player, rig)  # 뒤로 빠지기: 구운 시트에 없어도 3D 동작이 있으면 그것 (순신 동작을 나눠 씀)
	var speed := _sprite.speed_scale
	if live.walk_casts:
		var step := cur == _oneshot and cur.begins_with("cast") and _oneshot_left > 0.0 and back == "" and hold_free() and is_moving()
		if step:
			if restart or not _stepping:
				_upper_anim = cur
				_upper_restart = true
				_upper_from = oneshot_time()
			_upper_left = _oneshot_left
			cur = "run"
			seek = -1.0
			restart = false
			speed = run_anim_speed()
		elif _stepping and cur == _oneshot and not restart:
			seek = oneshot_time()  # 멈춰 섰다: 온몸이 같은 순간부터 잇는다 (처음부터 다시 틀지 않게)
		_stepping = step
	if cur == "run":
		speed *= stride_fit(player.walk_velocity(), live.run_side_mult)
	if _posing:
		seek = 0.0  # 충전: 모으는 자세(첫 칸)에 멈춤
	var hold := DashLook.pose_frame(player, _sheet)
	if back != "":  # 뛰는 진행에 맞춰 동작을 훑는다 (피하기 자세에 멈추지 않음)
		cur = back
		seek = BackHop.clip_time(player)
		speed = 0.0
	elif hold >= 0:
		seek = frame_time(cur, hold)  # 내닫기 자세: 구운 칸과 같은 시각에 멈춤 (speed_scale 0)
	var kd := HeroKnockPoseData.get_default()
	var flying := knock_posed() and _knock_pose.update(player.knock, kd)
	_wide_left = live.wide_hold if flying or _bowed else maxf(_wide_left - delta, 0.0)
	if _flew and not flying and not _bowed:  # 화면은 아직 넓어도 누운 자세는 바로 푼다
		rig.set_flip(0.0, 0.0)
		rig.set_body(Vector2.ZERO, 0.0, 0.0, 0.0)
	_flew = flying
	_widen(flying or _bowed or _wide_left > 0.0)
	if flying:
		rig.set_flip(_knock_pose.flip, kd.waist)
		rig.set_body(Vector2.ZERO, 0.0, _knock_pose.bend, 0.0, _knock_pose.spread)
		rig.set_facing(_knock_pose.face, 10.0)  # 바로 그쪽
		rig.play_body(String(_knock_pose.anim), false, _knock_pose.time, 0.0)
		_update_upper(delta, String(_knock_pose.anim))
		if _blend:
			_blend.visible = false  # 2D 겹침 그림은 끈다 (아래와 같은 까닭)
		return
	if blade_face != Vector2.ZERO:
		rig.set_facing(blade_face, 10.0)  # 칼바람 막타: 칼과 획이 함께 도는 각 (YiBladeTurn)
	else:
		rig.set_facing(_shown_facing if _shown_facing.length_squared() > 0.0001 else player.facing, delta)  # 칠 때 적 보기 (FaceTarget, 부모가 돌린 그림 방향)
	var key := cur
	if rig_alias and cur == _oneshot and cur.begins_with("attack") and rig.has_anim("storm1"):
		key = "storm" + ("1" if cur == "attack" else cur.trim_prefix("attack"))
		var own := String(get_meta(BodyMotion.META_RIG, ""))
		if own != "" and rig.has_anim(own):
			key = own
	rig.play_body(key, restart, seek, speed)
	_update_upper(delta, cur)
	_hop(cur, key)
	if _blend:  # 2D 겹침 그림(AnimBlend)은 끈다: 3D가 진짜로 섞고, 찍어 둔 칸이 살아 있는 화면이라 겹쳐 보인다
		_blend.visible = false


## 큰 한 방 동안 3D 몸이 스스로 눕나 (HeroKnockFx가 그림을 돌려 눕히지 않게).
func knock_posed() -> bool:
	return rig != null and rig.has_anim(String(HeroKnockPoseData.get_default().fly_anim))


## 누운·재주넘는 몸은 3D 화면을 넓혀 그린다 (크기·자리는 그대로). 끝나면 되돌린다.
func _widen(on: bool) -> void:
	if on == _wide:
		return
	_wide = on
	rig.widen(live.wide_view if on else 1.0)
	if not on:
		rig.set_flip(0.0, 0.0)
		rig.set_body(Vector2.ZERO, 0.0, 0.0, 0.0)
	for c in get_children():  # 그림 크기를 재어 그리는 것(본체·테두리)은 새 칸 크기로 다시
		if c is CanvasItem:
			(c as CanvasItem).queue_redraw()


## 맞는 순간의 작은 몸짓 (HeroCcReact): 온몸 기울기(화면 쪽 × 라디안) + 윗몸을 look 쪽으로 돌리기·허리 접기·무릎 꺾기 (라디안).
func pose_body(tilt: Vector2, look: Vector2, twist: float, bend: float, knee: float) -> void:
	if rig:
		_bowed = tilt != Vector2.ZERO or twist != 0.0 or bend != 0.0 or knee != 0.0
		if _bowed:  # 굽힌 바로 그 틀부터 (되돌리는 것은 _update_sprite)
			_widen(true)
			rig.set_flip(0.0, 0.0)  # 재주넘다 바로 맞으면 넓힌 채라 _widen이 지우지 않는다
		rig.set_body(tilt, twist * (rig.turn_toward(look) if look != Vector2.ZERO else 0.0), bend, knee)


## 달리며 공격: 다리는 달리기, 윗몸은 공격 동작 (구운 그림은 달릴 때 공격 동작을 못 튼다).
func _update_upper(delta: float, cur: String) -> void:
	_upper_left = maxf(_upper_left - delta, 0.0)
	_upper_stop = maxf(_upper_stop - delta, 0.0)
	var on := _upper_left > 0.0 and cur == "run"
	rig.set_upper(_upper_anim, _upper_restart, on, 0.0 if _upper_stop > 0.0 else swing_speed(), delta, _upper_from)
	_upper_restart = false
	_upper_from = 0.0


## 모으는·내닫는 자세로 멈춰 있지 않은가.
func hold_free() -> bool:
	return not _posing and not player.is_dashing()


## 지금 한 번 동작의 동작 시각 (시트 초): 시작 칸 + 지난 시간 × 재생 배율.
func oneshot_time() -> float:
	return frame_time(_oneshot, _oneshot_from) + maxf(_oneshot_total - _oneshot_left, 0.0) * _oneshot_speed


## 솟았다 내려찍기 (clip "hop", 순신 3타 12-24): 그림만 위로, 그림자는 땅에. 땅에 닿는 순간 = 맞는 순간, 몸이 한 번 눌린다 (착지 눌림).
func _hop(cur: String, key: String) -> void:
	var up := 0.0
	var pts: Array = live.clip(key if key == String(get_meta(BodyMotion.META_RIG, "")) else cur).get("hop", []) if cur == _oneshot and _oneshot_left > 0.0 else []
	if pts.size() >= 2:
		var from := frame_time(_oneshot, _oneshot_from)
		var t := oneshot_time()
		up = ClipSlicer.beat_source(t, pts) * clampf((t - from) / 0.05, 0.0, 1.0)  # 중간 칸부터 틀어도 뚝 뜨지 않게
		_sprite.position.y -= up
		if up <= 0.0 and _hop_up > 0.0 and player.hero:
			_land_left = player.hero.land_time
	_hop_up = up


## 달리기 발놀림을 실제로 가는 땅 거리에 맞추는 배율 (12-24 "빨리감기 느낌": 옆으로 달릴 때 발이 25~30% 빨리 돌아 종종거렸다).
## side = 옆으로 달릴 때 배율 (Live3DHeroData.run_side_mult). 위아래는 카메라가 눕혀 보여 같은 화면 px가 더 먼 땅이라 그만큼 크게,
## 1을 넘지는 않는다 (다 맞추면 발이 1.5배로 돌아 도리어 빨리감기).
static func stride_fit(v: Vector2, side: float) -> float:
	if v.length_squared() < 0.0001:
		return 1.0
	var d := v.normalized()
	return minf(side * Vector2(d.x, d.y / DEPTH_SQUASH).length(), 1.0)


## 걸으며 던지기 (세종): 다리는 달리기 그대로, 윗몸만 붓질 (서서 던지는 자세로 미끄러지지 않게). 서 있으면 몸 전체.
func _on_ranged_windup(d: Vector2) -> void:
	var atk := player.hero.attack if player.hero else null
	if not (rig and atk and atk.throw_while_moving and _attack and is_moving() and not live.upper_bones.is_empty()
			and player.hurt_time_left() <= 0.0):
		super(d)
		return
	_upper_anim = _attack.ranged_anim_now()
	_upper_left = anim_seconds(_upper_anim, 0.35) + Feedback.feel_data().combo_hold_time * 0.5
	_upper_restart = true


## 움직이는 중 공격은 윗몸만 (다리는 달리기 그대로). 부모는 손 평타를 움직이는 중에도 몸 전체로 틀지만(M1),
## 3D는 윗몸 겹치기로 같은 칼질을 보이면서 다리를 멈추지 않는다.
func _on_auto_swing(d: Vector2, h: int) -> void:
	if not (rig and is_moving() and not live.upper_bones.is_empty() and player.hurt_time_left() <= 0.0):  # 맞는 중엔 몸 전체 (M1)
		super(d, h)
	else:
		_upper_anim = _attack.chain_anim() if _attack else "attack"
		_upper_left = anim_seconds(_upper_anim, 0.35) / swing_speed() + Feedback.feel_data().combo_hold_time * 0.5
		_upper_restart = true


func _on_melee_contact(d: Vector2, hits: int) -> void:
	super(d, hits)
	if rig and _upper_left > 0.0 and hits > 0 and not GameTime.is_stopped():
		_upper_stop = Feedback.feel_data().impact_data().hero_hitstop(hits, _attack != null and _attack.last_heavy)
