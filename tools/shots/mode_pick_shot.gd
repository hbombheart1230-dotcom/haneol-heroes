extends SceneTree
## 전장 고르기의 두 갈래 촬영 (사용자 12-25): 전장 / 무한 (기록 없음·있음) / 무한 잠김을 S20 (720x1600) · 폴드 바깥 · 폴드 안쪽 ·
## 가장 낮은 화면에서, 한국어와 영어로. 촬영은 시험판이라 "대장 바로" 단추가 늘 보인다.
## godot --path . --rendering-driver opengl3 -s res://tools/shots/mode_pick_shot.gd -- <출력 폴더>

const State := preload("res://tools/ui/menu_state.gd")
const Scenes := preload("res://tools/ui/menu_scenes.gd")
const VIEWS := {"s20": Vector2i(720, 1600), "cover": Vector2i(720, 1680), "inner": Vector2i(1153, 1280), "low": Vector2i(720, 1280)}
## 파일 이름 → menu_scenes 이름.
const SHOTS := {"1_stages": "stage_mid", "2_side": "stage_side", "3_side_record": "stage_side_record", "4_side_lock": "stage_side_lock",
	"5_new": "stage_new", "6_expedition": "expedition"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(200, 200)
	await process_frame
	State.begin()
	for en: bool in [false, true]:
		Loc.apply(Loc.EN if en else Loc.KO)
		for view: String in VIEWS:
			for shot: String in SHOTS:
				var sv := SubViewport.new()
				sv.size = VIEWS[view]
				sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				root.add_child(sv)
				Scenes.make(SHOTS[shot], sv)
				for i in 30:
					await process_frame
				await RenderingServer.frame_post_draw
				sv.get_texture().get_image().save_png(dir.path_join("%s_%s%s.png" % [view, shot, "_en" if en else ""]))
				sv.queue_free()
				await process_frame
	Loc.apply(Loc.KO)
	State.end()
	print("[pick-shot] done")
	quit()
