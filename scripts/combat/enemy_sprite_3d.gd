class_name EnemySprite3D
extends EnemySprite
## 실시간 3D 적 그림 (보스부터, docs/research/live3d_spike.md): 구운 칸 대신 3D 모델을 매 프레임 그린 화면(SubViewport)을
## 적의 2D 스프라이트가 쓴다. 상태·자세·번쩍임·판정은 EnemySprite 그대로 (구운 시트의 칸 수·fps·맞닿는 칸·무기 끝).
## data/live3d/<적 id>.tres와 모델이 있고 hh/art/live3d가 켜져 있을 때만. 아니면 구운 그림 그대로 (EnemySprite).
## 공격 동작은 시트의 칸마다 시각(times)을 따라 예고·회복 진행에 맞춰 원본 시각으로 바로 놓는다:
## 예고 끝 = 맞닿는 칸의 시각 = 피해 순간 (구운 그림의 AttackTiming.enemy_frame과 같은 박자, 칸 없이 부드럽게).
## 3D 클래스는 쓰지 않는다 (리그는 경로로만 부른다: 3D를 끈 엔진에서도 이 파일은 불러올 수 있다).

const RIG_SCRIPT := "res://scripts/art/live3d/live3d_rig.gd"
const SHADER := "res://shaders/enemy_live.gdshader"
const META := &"live3d_rig"
## 리그 돌려주기를 이은 적 (한 번만).
const RELEASE := &"live3d_release"
## 고해상 사본의 원래 설정 경로 (동작 묶음·예열 리그 열쇠는 원래 경로로).
const SRC := &"live3d_src"
## 영웅 3D 그림의 공용 계산 (시트 길이, 한 칸 SpriteFrames). class_name이 없어 경로로.
const PV3D := preload("res://scripts/player/player_view_3d.gd")
## 켜기 설정 (자동 로드 이름은 도구 스크립트(-s)에서 안 보여 경로로).
const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
## 첫 등장 예열 노드: 동작 묶음 나눠 만들기 + 첫 그리기 (3D 클래스를 써서 경로로만).
const WARM_RIG := "res://scripts/art/live3d/live3d_warm_rig.gd"


## 3D 모델 미리 읽기 (2026-12-02 우두머리 등장 띠 끊김): 우두머리가 나오는 순간 model.scn을 디스크에서 읽느라
## 한 프레임이 ~110ms 멈췄다 (클라우드 헤드리스, mass_kill_perf BOSSLOAD — 만들기는 0.1ms). 판 시작에 그 무대 적들의
## 모델을 뒤에서 읽어 판 내내 쥐고 있다 (캐시에서 빠지지 않게). 무대가 바뀌면 warm이 비우고 새로 부탁한다.
static var _pre := ZonePreload.new()
## 불려 올 영웅 모델은 따로 (warm의 "같은 무대 다시" 비교에 섞이면 다시 시작할 때 적 모델까지 지우고 다시 읽었다, 검토 12-10).
static var _pre_hero := ZonePreload.new()
## 3D 설정(.tres)과 3D 적 셰이더도 판 내내 쥔다: 캐시는 약한 참조라 놓으면 우두머리가 나오는 순간 다시 디스크에서 읽는다.
static var _keep: Array = []
## 이 판 3D 적 [설정, durations, 미리 만들 리그 수] (warm이 모으고 warm_rigs가 쓴다).
static var _jobs: Array = []
## 고해상 사본: "원래 경로@배율" → 사본 (판을 넘어 같은 것을 쓴다).
static var _hires: Dictionary = {}


## 판 시작 (StageApply): 이 적들 가운데 3D가 준비된 것의 모델을 뒤에서 읽기 시작한다.
static func warm(list: Array) -> void:
	var paths: Array = []
	var jobs: Array = []
	_keep.clear()
	_jobs = jobs
	if Switch.enabled():
		for d in list:
			var l := live_data(d as EnemyData)
			if l:
				_keep.append(l)  # 같은 모델을 쓰는 적도 설정은 따로
				jobs.append([l, durations((d as EnemyData).sprite_sheet, l), warm_count(d as EnemyData)])
				for c in l.clips:  # 동작 파일(.res 등)도: 동작 묶음을 처음 만들 때(첫 3D 적) 읽던 것 (독립 검토 fee5b417)
					var f := String((c as Dictionary).get("file", ""))
					if f != "" and ResourceLoader.exists(f):
						_keep.append(load(f))
				if not paths.has(l.model_path):
					paths.append(l.model_path)
		if not paths.is_empty():
			_keep.append(load(SHADER))
			_keep.append(load(RIG_SCRIPT))  # 리그 스크립트도: attach_data가 첫 3D 적이 생길 때 읽던 것 (Codex 5251b784)
	var have := _pre.pending()
	if have.size() == paths.size() and paths.all(func(p: String) -> bool: return have.has(p)):
		return  # 같은 무대를 다시 (main._ready 뒤 begin_run): 읽어 둔 것을 그대로 (다시 읽지 않게, 독립 검토)
	_pre.clear()
	for p in paths:
		_pre.request(p)


## 판 시작 (main.begin_run, warm 뒤·warm_rigs 전): 3D 영웅 하나도 같은 예열에 (원정 판에 불려 올 영웅, 첫 부르기 멈칫 12-10).
## 모델·동작 파일·영웅 셰이더를 뒤에서 읽고, warm_rigs가 리그를 만들어 숨겨 둔다 → PlayerView3D가 take로 그대로 쓴다.
## null이면 (부를 영웅 없는 판) 지난 판에 쥔 영웅 모델을 놓는다.
static func warm_hero(h: HeroData) -> void:
	var l: Live3DHeroData = PV3D.live_data(h) if h and Switch.enabled() else null
	if l == null:
		_pre_hero.clear()
		return
	_keep.append(l)
	for c in l.clips:
		var f := String((c as Dictionary).get("file", ""))
		if f != "" and ResourceLoader.exists(f):
			_keep.append(load(f))
	_keep.append(load(PV3D.INK_SHADER))
	_keep.append(load(RIG_SCRIPT))
	_jobs.push_front([l, PV3D.durations(h.sprite_sheet)])  # 먼저: 부르기는 무대 띠 뒤 바로 쓸 수 있고 우두머리는 늦게 나온다
	if not _pre_hero.pending().has(l.model_path):
		_pre_hero.clear()
		_pre_hero.request(l.model_path)


## 판 시작 (main.begin_run, warm 뒤): 모델을 다 읽으면 동작 묶음을 프레임마다 나눠 만들고, 보이지 않는 리그를 몇 프레임 그려
## 첫 그리기를 미리 치른다 (우두머리 등장 프레임 S20 72ms → 판 시작에 나눔).
static func warm_rigs(parent: Node) -> void:
	if ClassDB.class_exists(&"Camera3D"):
		load(WARM_RIG).call("clear_current")  # 지난 판의 숨긴 리그 (이번 판에 3D 우두머리가 없어도)
	if parent == null or _jobs.is_empty() or not Switch.enabled():
		return
	var seen := {}
	var node: Node = (load(WARM_RIG) as GDScript).new()
	for j in _jobs:  # 설정마다 하나 (동작 묶음은 설정마다 따로라 같은 모델을 써도 각각). 같은 설정이 거듭 오면 많은 수로
		var path: String = source_path(j[0] as Live3DHeroData) + "@%s" % (j[0] as Live3DHeroData).render_scale
		if not seen.has(path):
			seen[path] = j.duplicate()
			node.jobs.append(seen[path])
		elif (j as Array).size() > 2:
			seen[path][2] = maxi(int(seen[path][2]) if (seen[path] as Array).size() > 2 else 1, int(j[2]))
	parent.add_child(node)


## 판 시작에 미리 만들 리그 수: 일반 정예는 2 (같은 정예가 한 물결에 거듭 나와 둘이 함께 서기도 한다, S20 12-15), 나머지 1.
static func warm_count(d: EnemyData) -> int:
	return 2 if EliteArt.is_plain_elite(d) else 1


## 미리 읽어 쥔 모델 경로들 (시험용).
static func warmed() -> Array:
	return _pre.pending()


static func data_path(id: StringName) -> String:
	return "res://data/live3d/%s.tres" % id


## 그 적의 3D 설정 (없거나 모델이 없으면 null).
static func live_data(d: EnemyData) -> Live3DHeroData:
	if d == null or d.sprite_sheet == null or not ResourceLoader.exists(data_path(d.id)):
		return null
	var l := load(data_path(d.id)) as Live3DHeroData
	if l == null or not ResourceLoader.exists(l.model_path):
		return null
	var hr := CommanderSize.hires(d, l.render_scale)  # 정예·중장 조금 크게면 같은 몫 더 선명하게
	if hr <= 0.0 or is_equal_approx(hr, l.render_scale):
		return l
	# 고해상 (12-13): 캐시된 공유 설정은 고치지 않고 배율마다 사본 하나 (붙은 리그·다른 적과 값이 어긋나지 않게, 클라우드 검토)
	var k := "%s@%s" % [l.resource_path, hr]
	if not _hires.has(k):
		var c := l.duplicate() as Live3DHeroData
		c.render_scale = hr
		c.set_meta(SRC, l.resource_path)
		_hires[k] = c
	return _hires[k]


## 원래 설정 경로 (고해상 사본이면 원본 경로).
static func source_path(l: Live3DHeroData) -> String:
	return String(l.get_meta(SRC, l.resource_path))


## EnemySprite.setup 뒤: 켜져 있고 3D가 준비된 적이면 리그를 붙이고 스프라이트를 3D 화면 한 칸으로 바꾼다.
static func attach(e: Enemy) -> bool:
	if not Switch.enabled() or e.sprite == null:
		return false
	var d := live_data(e.data)
	if d == null:
		return false
	return attach_data(e, d)


## 그 설정으로 리그를 붙인다. 모델을 못 읽으면 아무것도 만들지 않고 false (구운 그림 그대로).
static func attach_data(e: Enemy, d: Live3DHeroData) -> bool:
	var rig: Node = load(WARM_RIG).call("take", d) if Switch.enabled() else null  # 판 시작에 만들어 숨겨 둔 리그 (등장 프레임에 만드는 일 0)
	if rig:
		rig.name = "Live3DRig"
		e.add_child(rig)
		_wire(e, d, rig)
		return true
	var rig_script := load(RIG_SCRIPT) as GDScript
	var _held := _pre.keep(d.model_path)  # 미리 읽은 것이면 기다림 없이 (load_model의 load가 캐시에서 받는다)
	var model: Node3D = rig_script.call("load_model", d.model_path)  # 리그를 만들기 전에 모델부터 (Codex fc6f2286)
	if model == null:  # 깨진 모델: 반쯤 만든 리그 없이 구운 그림 그대로
		push_warning("live3d: 모델을 못 읽음 %s → 구운 그림" % d.model_path)
		return false
	rig = rig_script.new()
	rig.name = "Live3DRig"
	e.add_child(rig)
	rig.setup(d, durations(e.data.sprite_sheet, d), model)
	_wire(e, d, rig)
	return true


## 리그 화면을 적 스프라이트에 잇는다 (새로 만든 리그·숨겨 둔 리그 같음).
static func _wire(e: Enemy, d: Live3DHeroData, rig: Node) -> void:
	e.sprite.sprite_frames = PV3D.single_frames(e.data.sprite_sheet, rig.texture())
	e.sprite.material = material_for(e.data, d, e.affix)
	(e.sprite.material as ShaderMaterial).set_shader_parameter("texel_scale", d.render_scale)
	e.set_meta(EnemySprite.TEX_RATIO, d.render_scale)  # 화면이 render_scale배 크니 스프라이트는 그만큼 작게 (EnemySprite.base_scale)
	e.set_meta(EnemySprite.ROOM, d.room)
	e.sprite.scale = Vector2.ONE * EnemySprite.base_scale(e)
	BossInk.fit_giant(e)  # 초거대 테두리 화면 두께를 사람 대장과 같게 (12-20)
	EmberCracks.attach(e, d, rig)  # 뼈를 따라가는 잉걸 금 (자료가 있을 때만, 12-20 소다)
	FuseArt.attach(e, rig)  # 허리 화약통·광폭 도화선 (자료가 있는 우두머리만, 12-21 소다)
	GiantAura.attach(e, d, rig)  # 거인 기운 (불붙은 배·눈보라, 자료가 있을 때만, 12-20)
	e.set_meta(META, rig)
	Live3DStateLook.reveal(e, GiantForm.progress(e))  # 다시 쓰는 3D 화면: 변신 전이면 원래 몸으로
	if not e.has_meta(RELEASE):
		e.set_meta(RELEASE, true)
		e.tree_exiting.connect(_release.bind(e), CONNECT_ONE_SHOT)


## 쓰러져 지워지는 적의 리그는 지우지 않고 예열 노드에 돌려준다 (다음 같은 적이 바로 꺼내 쓴다, 12-15 S20 등장 멈칫).
## 지워질 때만 (queue_free): 판째로 내릴 때(부모가 지움)는 적과 함께 지워진다.
static func _release(e: Enemy) -> void:
	var rig := rig_of(e)
	if rig == null or not is_instance_valid(rig) or rig.get_parent() != e or not e.is_queued_for_deletion():
		return
	e.remove_meta(META)
	e.remove_child(rig)
	load(WARM_RIG).call("give_back", rig)


static func rig_of(e: Enemy) -> Node:
	return e.get_meta(META) if e.has_meta(META) else null


## 처치 때 날아가는 시체 그림. 3D 적의 화면(ViewportTexture)은 적과 함께 지워져 흰 사각형이 되니 같은 동작의 구운 칸을 준다.
static func corpse_texture(e: Enemy) -> Texture2D:
	if e == null or e.sprite == null or e.sprite.sprite_frames == null:
		return null
	var anim := e.sprite.animation
	if rig_of(e) == null:
		return e.sprite.sprite_frames.get_frame_texture(anim, e.sprite.frame)
	var sheet: SpriteSheetSet = e.data.sprite_sheet if e.data else null
	var cut := String(anim).rfind("_")
	var key := String(anim).substr(0, cut)
	if sheet == null or cut < 0 or not sheet.has_anim(key) or sheet.frame_count(key) == 0:
		return null  # 구운 칸이 없으면 시체 없이 터지는 효과만
	return sheet.frame_texture(key, int(String(anim).substr(cut + 1)), 0)  # 그 동작 그림만 읽는다 (시트 전체는 대장 하나에 50MB)


## 구운 그림을 한 번도 쓰지 않는 3D 적인가 (12-24): 몸은 3D 화면, 죽을 때도 3D 몸이 쓰러진다. 구운 칸을 쓰는 곳은
## 날아가는 시체뿐인데(corpse_texture) 쓰러지는 동작이 있으면 시체가 없다. 이런 적의 시트는 미리 읽지 않는다 (SheetPreload).
static func sheetless(d: EnemyData) -> bool:
	if not Switch.enabled() or EnemyDeathPose.hold_time(d) <= 0.0:
		return false
	var l := live_data(d)
	return l != null and not l.clip(EnemyDeathPose.ANIM).is_empty()


## 동작 키 → 구운 시트의 한 번 길이(초). 칸마다 시각(times)이 있는 공격은 넣지 않는다 (원본 시각 그대로 두고 직접 놓는다).
static func durations(sheet: SpriteSheetSet, d: Live3DHeroData) -> Dictionary:
	var out := PV3D.durations(sheet)
	for c in d.clips:
		if c.has("times") and c["key"] != "hit":
			out.erase(c["key"])
	return out


## 수묵(Live3DHeroData.ink) + 테두리·망령(EnemyData, EnemyLook과 같은 값). 변종이면 변종 색 테두리.
static func material_for(d: EnemyData, l: Live3DHeroData, affix: EliteAffixData) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	for key in l.ink:
		m.set_shader_parameter(key, l.ink[key])
	if d.rim_color.a > 0.0:
		m.set_shader_parameter("rim_color", affix.rim_color if affix else d.rim_color)
		m.set_shader_parameter("rim_width", d.rim_width + (affix.rim_width_add if affix else 0.0))
	else:
		m.set_shader_parameter("rim_color", Color(0, 0, 0, 0))
	m.set_shader_parameter("body_lift", d.body_lift)
	m.set_shader_parameter("body_contrast", d.body_contrast)
	m.set_shader_parameter("army_tint", d.army_tint)
	m.set_shader_parameter("tint_mix", d.tint_mix)
	m.set_shader_parameter("ghost_color", d.ghost_color)
	m.set_shader_parameter("ghost_body_alpha", d.ghost_body_alpha)
	m.set_shader_parameter("ghost_fade", d.ghost_fade)
	m.set_shader_parameter("cell_room", l.room)
	m.set_shader_parameter("halo_alpha", d.rim_halo)
	m.set_shader_parameter("ghost_rim_mix", d.ghost_rim_mix)
	BossInk.apply(m, d)  # 우두머리 먹 테두리 (구운 그림과 같은 값)
	if d.tone:  # 무대 색 맞추기 (먹 테두리 덮어쓰기가 남게 BossInk 뒤에)
		d.tone.apply(m)
	BossInk.ink_only(m, d, affix)
	EnemyLook.apply_flash_style(m)
	return m


## EnemySprite.update가 고른 동작·방향을 3D에 넘긴다. 공격은 예고·회복 진행 → 원본 시각, 나머지는 스프라이트 속도(멈춤 포함).
static func sync(e: Enemy, anim: String, face: Vector2, frame_driven: bool) -> void:
	var rig := rig_of(e)
	if rig == null:
		return
	if BossGrabView.drive(e, rig):  # 갈다합: 영웅을 손에 들고 던짐 (29)
		return
	if PilsalFallBody.drive(e, rig):  # 오이당: 침을 삼키고 뒤로 넘어짐 (27)
		return
	if BossHeldPose.drive(e, rig, face):  # 치켜들고 버팀 (구루시마 31)
		return
	if RiderPose.drive(e, rig, anim, face):  # 말 탄 중장의 돌진 (35)
		return
	var l: Live3DHeroData = rig.data
	var slump := BreakSlump.time(e, l.clip(BreakSlump.KEY))  # 무력화: 주저앉음·버팀·일어남 (12-15 연구 안 A)
	if slump >= 0.0:
		rig.set_facing(face, EnemySpriteFrame.dt_of(e))
		rig.play_body(BreakSlump.KEY, false, slump, 0.0)
		return
	rig.set_facing(face, EnemySpriteFrame.dt_of(e))
	var cut := ChargeCut.key(e, l) if frame_driven or anim in ChargeCut.DASHES else ""  # 돌진: 닿는 때에 내려침 (36)
	if cut != "":
		var c := l.clip(cut)
		var at := ChargeCut.index(e, c)
		if at >= 0.0:
			rig.play_body(cut, false, maxf(LiveAttackMotion.time_at(c["times"], at) - float(c.get("start", 0.0)), 0.0), 0.0)
			return
	var key := live_key(e, anim, l)
	var clip := l.clip(key)
	var a := e.attack
	# 3D만의 공격 동작: 치켜들기·버팀 → 원본 빠르기 휘두름 (LiveAttackMotion). 돌진(시트는 되풀이 동작)도 휘두름 동작을
	# 골랐으면 (key != anim) 같은 길: 예고 = 웅크려 치켜듦, 맞닿음 = 내닫는 순간, 회복 = 미끄러지며 휘두른 자세 (12-13)
	if anim == WindupBeat.ATTACK and WindupBeat.charge_wait(e):  # 돌진 예고: 젖혀 버티다 뛰쳐나감 (36)
		rig.play_body(key, false, maxf(WindupBeat.charge_time(e, clip) - float(clip.get("start", 0.0)), 0.0), 0.0)
	elif (frame_driven or key != anim) and a and clip.has("strike_i"):
		rig.play_body(key, false, maxf(LiveAttackMotion.clip_time(e, clip) - float(clip.get("start", 0.0)), 0.0), 0.0)
	elif frame_driven and a and clip.has("times"):
		var wr := BossMotion.ratios(e)
		var t := attack_time(clip["times"], e.data.sprite_sheet.strike_frame(anim),
			a.state == EnemyAttack.State.RECOVER, wr.x, wr.y)
		rig.play_body(key, false, maxf(t - float(clip.get("start", 0.0)), 0.0), 0.0)
	elif key != anim and bool(clip.get("loop", false)):  # 3D만의 되풀이 동작 (덮치기 달리기 등): 시트 칸이 멈춰 있어도 돈다
		rig.play_body(key, false, -1.0, 0.0 if a and (LateStop.stopped(a) or SlamBeat.still(e)) else 1.0)  # 지옥 늦춤·튀어나가기 직전의 숨: 달리던 다리도 멎는다
	elif key == FlyCell.KEY and clip.has("end"):  # 날아간 만큼 (멈춘 시트를 따라 한 자세로 얼어 있던 것, FlyLand)
		rig.play_body(key, false, FlyLand.share(e, EnemySprite._fly_progress(e)) * (float(clip["end"]) - float(clip.get("start", 0.0))), 0.0)
	elif key == "run":
		var k := move_clip(e, l)
		rig.play_body(k, false, -1.0, run_rate(e, l, l.walk_px_per_sec if k == "walk" else -1.0))
	else:
		rig.play_body(key, false, -1.0, e.sprite.speed_scale)


## 공격 중이면 그 공격의 3D 동작 (EnemyAttackData.live_anim, 설정에 있을 때만), 아니면 시트 동작 그대로.
static func live_key(e: Enemy, anim: String, l: Live3DHeroData) -> String:
	if anim == WindupBeat.ATTACK and WindupBeat.charge_wait(e):
		return String(WindupBeatData.get_default().charge_key)
	var a := e.attack
	if a == null or a.data == null or a.state == EnemyAttack.State.READY or a.data.live_anim == &"":
		return anim
	if anim != String(a.data.anim) and anim != "attack":  # 맞음·넘어짐·외침 자세 등 다른 동작이 앞선다
		return anim
	return String(a.data.live_anim) if not l.clip(String(a.data.live_anim)).is_empty() else anim


## 3D 걷기 재생 범위 (12-14 발 미끄러짐 표: 0.4~1.6이면 빠른 중장(시마즈 2.5배·사진 대장 1.5배)·느린 사마귀(0.8)가 미끄러졌다).
## 아래 0.35 (12-15): 보정값이 다 들어간 뒤 실제 가장 느린 걸음이 0.36배(노량 기함 선장 천천히) → 다 발이 붙고, 거의 멈춘 듯한 재생은 막는다.
## 아래 0.15 (12-21): 초거대(소다 look_size 405)·작게 그린 메뚜기 대장은 천천히가 0.26·0.16배 — 0.35에 묶이면 발이 미끄러진다
## (test_mount_stride 0.74·0.47). 큰 몸은 걸음이 느린 게 맞고, 0.05처럼 거의 멈춘 재생은 여전히 막는다.
## 3D 동작은 칸이 없어 수레바퀴 착시가 없다. 위는 다리가 흐려 보이기 전까지.
const RUN_RATE_MIN := 0.15
## 6 (12-22): 광폭 시마즈가 걷는 시간의 30%를 4.5에 걸려 미끄러졌다.
const RUN_RATE_MAX := 6.0


## 걷기 재생 빠르기를 실제 이동에 맞춘다 (run_px_per_sec가 있을 때만, 우두머리 포함). 없으면 스프라이트 속도 그대로.
## 걷기 동작이 따로 있으면 (walk_px_per_sec, 사마귀처럼 달리기가 질주뿐) 느릴 때는 걷기, 빠를 때는 달리기.
## 두 보정의 기하평균에서 바꾼다: 거기서 두 동작의 재생 배율이 1을 사이에 두고 같은 몫만큼 벗어난다 (12-14).
static func move_clip(e: Enemy, l: Live3DHeroData) -> String:
	if l.walk_px_per_sec <= 0.0 or l.run_px_per_sec <= 0.0 or l.clip("walk").is_empty():
		return "run"
	if e.is_charging() and not e.data.is_boss:
		return "run"
	return "walk" if e.velocity.length() < sqrt(l.walk_px_per_sec * l.run_px_per_sec) * EnemySprite.look(e) else "run"


## px: 이 동작의 1배속 빠르기 (음수 = 달리기 보정 run_px_per_sec).
static func run_rate(e: Enemy, l: Live3DHeroData, px := -1.0) -> float:
	if px > 0.0:
		return clampf(e.velocity.length() / (px * EnemySprite.look(e)), RUN_RATE_MIN, RUN_RATE_MAX)
	if l.run_px_per_sec <= 0.0 and MountStride.is_mount(e):
		return e.sprite.speed_scale  # 기마 (갈로한 말 돌진): 3D run은 시트 길이로 맞춰 구운 동작이라 시트 배율이 그대로 맞다 (durations, 12-14)
	if l.run_px_per_sec <= 0.0:
		return minf(e.sprite.speed_scale, 2.6)  # 구운 시트 보폭 배율을 3D 동작에 그대로 쓰지 않게 상한 (클립 길이가 다를 수 있음, 독립 검토 12-13)
	if e.is_charging() and not e.data.is_boss:
		return minf(WindupBeat.dash_rate(e, l.run_px_per_sec * EnemySprite.look(e)), RUN_RATE_MAX)
	return clampf(e.velocity.length() / (l.run_px_per_sec * EnemySprite.look(e)), RUN_RATE_MIN, RUN_RATE_MAX)  # 보폭은 그려진 크기 따라 (크기 기준표 12-13, 발 미끄러짐 없게)


## 맞는 동작을 처음부터 (EnemySprite.start_hit 뒤).
static func restart_hit(e: Enemy) -> void:
	var rig := rig_of(e)
	if rig:
		rig.play_body("hit", true, 0.0, e.sprite.speed_scale)


## 예고(0→1)는 첫 칸 시각 → 맞닿는 칸 시각, 회복(0→1)은 맞닿는 칸 → 끝 칸. 칸 사이는 곧게 잇는다 (순수 계산).
static func attack_time(times: Array, strike: int, recovering: bool, windup: float, recover: float) -> float:
	if times.is_empty():
		return 0.0
	var last := times.size() - 1
	var s := clampi(strike, 0, last)
	var f := lerpf(s, last, clampf(recover, 0.0, 1.0)) if recovering else s * clampf(windup, 0.0, 1.0)
	var i := mini(int(f), last)
	var j := mini(i + 1, last)
	return lerpf(float(times[i]), float(times[j]), f - i)
