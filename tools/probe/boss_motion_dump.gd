extends SceneTree
## 우두머리·중간 우두머리 움직임 재기 (손맛 연구 12-08): 공격마다 예고·회복 길이와 구운 동작 칸·맞닿는 칸·fps,
## 걷기 칸·fps·한 바퀴에 가는 거리, 맞음 반응 값, 3D 몸 돌리는 빠르기를 한 줄씩 찍는다. 영웅 넷도 같은 잣대로.
## 줄 머리 [bm] → gdunit.yml scripts의 tag_lines.txt에 모인다. 판정·데이터는 바꾸지 않는다.

const KINDS := ["SLAM", "SHOOT", "SHOCKWAVE", "CONE", "CHARGE", "PULL", "THRUST"]
const BOSSES := ["boss_general", "jurchen_chieftain", "waegun_commander", "cc_frog", "myeongnyang_kurushima",
	"yodong_murongxi", "tsushima_pirate_chief", "chochungdo2_mantis", "noryang_shimazu", "silla_relief_chief",
	"four_garrisons_chief", "mukpodo_squirrel"]
const MIDS := ["waegun_elite", "elite_warrior", "jurchen_elite", "cc_mantis", "myeong_ronin", "yodong_rider",
	"tsushima_ronin", "noryang_ironclad", "silla_spear", "fg_rider", "mk_beast", "cc2_toad"]
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _init() -> void:
	for id in BOSSES:
		_enemy(id, "boss")
	for id in MIDS:
		_enemy(id, "mid")
	for id in HEROES:
		_hero(id)
	quit()


func _anim(sh: SpriteSheetSet, a: String) -> Array:
	if sh == null or not sh.has_anim(a):
		return [0, 0, 0.0]
	var i := sh.anim_names.find(a)
	var f := float(sh.fps[i]) if i >= 0 and i < sh.fps.size() else 0.0
	return [sh.frame_count(a), sh.strike_frame(a), f]


func _live(id: String) -> String:
	var p := "res://data/live3d/%s.tres" % id
	if not ResourceLoader.exists(p):
		return "-"
	var l = load(p)
	return "turn=%.1f" % float(l.get("turn_speed")) if l else "-"


func _enemy(id: String, tier: String) -> void:
	var d := load("res://data/enemies/%s.tres" % id) as EnemyData
	if d == null:
		print("[bm] missing ", id)
		return
	var sh := d.sprite_sheet
	var run := _anim(sh, "run")
	var cycle := float(run[0]) / float(run[2]) if float(run[2]) > 0.0 else 0.0
	var chase := d.boss_feel.chase_speed if d.boss_feel and d.boss_feel.chase_speed > 0.0 else d.move_speed
	var body := (sh.frame_size if sh else 0) * d.sprite_scale
	var w := d.hit_weight
	print("[bm] E %s %s anims=%s move=%.0f chase=%.0f run=%d@%.0f cycle=%.2fs travel=%.0fpx body=%.0fpx idle=%s hit=%s down=%s weight=%s flinch=%.2f sq=%.2f armor=%s stagger=%.2f live=%s" % [
		tier, id, ",".join(sh.anim_names) if sh else "-", d.move_speed, chase, run[0], run[2], cycle, chase * cycle, body,
		str(_anim(sh, "idle")), str(sh.has_anim("hit")) if sh else "-", str(sh.has_anim("down")) if sh else "-",
		w.resource_path.get_file() if w else "-", w.flinch_mult if w else 1.0, w.squash_mult if w else 1.0,
		str(d.super_armor), d.stagger_time, _live(id)])
	var seen := {}
	var list: Array = []
	if d.attack:
		list.append(d.attack)
	list.append_array(d.patterns)
	for ph in d.phases:
		list.append_array((ph as BossPhaseData).patterns)
	if d.behaviour:
		if d.behaviour.attack:
			list.append(d.behaviour.attack)
		list.append_array(d.behaviour.patterns)
	if d.boss_feel and d.boss_feel.draw_pool:
		list.append_array(d.boss_feel.draw_pool.skills)
	var i := 0
	while i < list.size():
		var a := list[i] as EnemyAttackData
		i += 1
		if a == null or seen.has(a):
			continue
		seen[a] = true
		if a.follow_up:
			list.append(a.follow_up)
		var an := String(a.anim) if sh and sh.has_anim(String(a.anim)) else "attack"
		var m := _anim(sh, an)
		var fps := float(m[2])
		var native_wind := float(m[1]) / fps if fps > 0.0 else 0.0
		var native_rec := float(int(m[0]) - int(m[1])) / fps if fps > 0.0 else 0.0
		print("[bm] A %s %s %s kind=%s anim=%s frames=%d strike=%d fps=%.0f windup=%.2f native_wind=%.2f stretch=%.1f recovery=%.2f native_rec=%.2f slide=%.0f charge_time=%.2f leap=%s" % [
			tier, id, a.resource_scene_unique_id if a.resource_scene_unique_id != "" else a.resource_path.get_file().get_basename(), KINDS[a.kind], an,
			m[0], m[1], fps, a.windup, native_wind, a.windup / native_wind if native_wind > 0.0 else 0.0,
			a.recovery, native_rec, a.slide_px, a.charge_time, str(a.leap)])


func _hero(id: String) -> void:
	var h := load("res://data/heroes/%s.tres" % id) as HeroData
	if h == null:
		print("[bm] missing hero ", id)
		return
	var sh := h.sprite_sheet
	var at := h.attack
	var run := _anim(sh, "run")
	var cycle := float(run[0]) / float(run[2]) if float(run[2]) > 0.0 else 0.0
	print("[bm] H %s anims=%s run=%d@%.0f cycle=%.2fs move=%.0f turn=%.1f interval=%.2f gaps=%s pause=%s step_in=%s live=%s" % [
		id, ",".join(sh.anim_names) if sh else "-", run[0], run[2], cycle, float(h.get("move_speed")) if h.get("move_speed") != null else 0.0,
		at.face_turn_speed if at else 0.0, at.melee_interval if at else 0.0, str(at.step_gap_mults) if at else "-",
		str(at.step_windup_pause) if at else "-", str(at.step_in_px) if at else "-", _live(id)])
	for an in ["attack", "attack2", "attack3"]:
		var m := _anim(sh, an)
		if int(m[0]) > 0:
			print("[bm] HA %s %s frames=%d strike=%d fps=%.0f native_wind=%.2f" % [id, an, m[0], m[1], m[2], float(m[1]) / float(m[2]) if float(m[2]) > 0.0 else 0.0])
