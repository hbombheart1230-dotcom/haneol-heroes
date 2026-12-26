extends SceneTree
## 제 그림이 있는 변형·짝패가 고르는 화면에서 보이는 모습 (32): 영웅마다 변형 손과 짝패 손을 진짜 main 장면의 패 화면에 띄운다.
## godot --path . --rendering-driver opengl3 --resolution 1080x2400 --fixed-fps 60 -s res://tools/shots/form_choice_shot.gd -- <출력 폴더>
## 폴드 접은 화면 1080x2520, 편 화면 1968x2184. 새 파일의 .import와 .uid도 함께 내준다 (Godot이 지은 것).

const FORMS := [["gwanggaeto", &"conq_spread"], ["gwanggaeto", &"trail_spread"], ["shin_saimdang", &"canvas_unroll"]]
## 가지에 아직 없는 짝패는 이 글로 채운다: [영웅, [id, 이름, 한 줄, 두 칸] 둘].
const PAIRS := [
	["yi_sun_sin", [&"pair_wave", "물결 탄 칼바람", "파도 끝에서 또 벤다", &"dash", &"charge"], [&"pair_dragon", "울돌목의 용", "반격하면 용이 솟는다", &"counter", &"tap"]],
	["gwanggaeto", [&"pair_ground", "무너지는 땅", "갈라진 땅이 솟구친다", &"tap", &"counter"]],
	["sejong", [&"pair_noon", "정오의 별", "그늘 속 적을 별이 친다", &"counter", &"dash"], [&"pair_letters", "별이 된 글자", "글자가 떠올라 별이 된다", &"charge", &"tap"]],
	["shin_saimdang", [&"pair_bloom", "피어난 그림", "가둔 적에 꽃이 터진다", &"charge", &"counter"], [&"pair_ink", "먹에서 난 나비", "먹이 나비가 되어 난다", &"dash", &"tap"]]]
const MADE := ["res://assets/ui/icons/forms", "res://tools/shots"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/form_choice_%d.cfg" % OS.get_process_id()
	for dir: String in MADE:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".import") or f == "form_choice_shot.gd.uid":
				DirAccess.copy_absolute(ProjectSettings.globalize_path(dir.path_join(f)), out.path_join(f))
	var m: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	(m.player as Player).grant_invulnerability(99999.0)
	for i in 120:
		await process_frame
	for f: Array in FORMS:
		var h := _hero(m, f[0])
		var one := _find(h, f[1])
		var hand: Array[UpgradeDef] = []
		hand.assign(h.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return FormPairArt.is_form(u) and u.form_of == one.form_of))
		hand.append(_plain(h)[0])
		await _open(m, "%s/form_%s.png" % [out, f[1]], hand, true)
	for p: Array in PAIRS:
		var h := _hero(m, p[0])
		var hand: Array[UpgradeDef] = [_plain(h)[0]]
		for i in range(1, p.size()):
			var u := _find(h, p[i][0])
			hand.insert(0 if i == 1 else 2, u if u else _pair(p[i]))
		if p.size() == 2:
			hand.append(_plain(h)[1])
		await _open(m, "%s/pair_%s.png" % [out, p[0]], hand, false)
	await _bases(m, out)
	print("FORMCHOICE done")
	quit()


## 제 그림이 없는 변형이 든 손을 모두: 기술 그림 바탕(before) · 어둠을 누른 바탕(after).
func _bases(m: Node, out: String) -> void:
	var d := FormPairUiData.get_default()
	var base := d.base
	var shades := [d.sweep_shade, d.focus_shade]
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var h := _hero(m, id)
		for slot in [&"tap", &"dash", &"charge", &"counter"]:
			var hand: Array[UpgradeDef] = []
			hand.assign(h.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return FormPairArt.is_form(u) and u.form_of == slot))
			hand.append(_plain(h)[0])
			for on in [false, true]:
				d.base = base if on else {}
				d.sweep_shade = shades[0] if on else 0.78  # 고치기 전 값
				d.focus_shade = shades[1] if on else 0.88
				await _open(m, "%s/%s_%s_%s.png" % [out, "after" if on else "before", id, slot], hand, true)
	d.base = base


func _hero(m: Node, id: String) -> HeroData:
	var b := RunBuild.new()
	b.hero = load("res://data/heroes/%s.tres" % id) as HeroData
	m.seal_choice.cards.build = b
	return b.hero


func _find(h: HeroData, id: StringName) -> UpgradeDef:
	for pool in [h.major_pool, h.upgrade_pool]:
		for u: UpgradeDef in pool.upgrades:
			if u.id == id:
				return u
	return null


func _plain(h: HeroData) -> Array:
	return h.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.icon != null and u.row != &"")


func _pair(p: Array) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = p[0]
	u.title = p[1]
	u.line = p[2]
	u.pair = [p[3], p[4]] as Array[StringName]
	u.max_stacks = 1
	return u


func _open(m: Node, path: String, hand: Array[UpgradeDef], major: bool) -> void:
	m.seal_choice.open(hand, m.player.global_position, major, m.progress.stacks)
	m.seal_choice.cards._age = 1.0
	for i in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	m.seal_choice.close()
