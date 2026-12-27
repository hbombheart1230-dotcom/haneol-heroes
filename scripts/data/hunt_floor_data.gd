class_name HuntFloorData
extends Resource
## 적장 사냥에서 어려움·지옥으로 넘어갈 때 까는 바닥 한 장 (메인 12-27): 그 난이도 첫 대장의 전장 바닥. data/runs/hunt_floors/<전장 id>.tres.
## 전장 자료에서 옮겨 적은 것 (tools/art/hunt_floors.py): 전장을 통째로 읽으면 지도와 적까지 올라와서 따로 둔다. 바닥 그림은 tools/art/floor_tile.py.
## 큰 것 (그림·빛·또렷함)은 길만 적고 쓸 때 읽는다.

const DIR := "res://data/runs/hunt_floors/%s.tres"

@export_file("*.png") var tile: String = ""
## 한 칸 크기 (월드 px): 제 전장 지도와 같은 크기로 보이게.
@export var px: float = 768.0
## 색 보정과 빛 웅덩이 (StageLook, 비면 그림 그대로).
@export_file("*.tres") var look: String = ""
@export var floor_value: float = 1.0
@export var floor_saturation: float = 1.0
@export var floor_base: Color = Color.WHITE
@export var floor_stain: Color = Color.BLACK
@export var floor_kind: StringName = &"earth"
@export var vignette: float = 0.0
@export var vignette_bleed: float = 0.0
@export var vignette_reach: float = 0.0
@export var telegraph_fill_mult: float = 1.0
@export var telegraph_line_mult: float = 1.0
@export_file("*.tres") var clarity: String = ""
@export_file("*.tres") var step_fx: String = ""


static func of(stage: StringName) -> HuntFloorData:
	var p := DIR % stage
	return load(p) as HuntFloorData if stage != &"" and ResourceLoader.exists(p) else null


## 싸우는 동안 뒤에서 미리 읽을 것 (FoeHuntAhead).
static func files(stage: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	var f := of(stage)
	if f:
		for p: String in [f.tile, f.look, f.clarity, f.step_fx]:
			if p != "":
				out.append(p)
	return out


## from(지금 판의 무대)의 바닥만 이것으로 바꾼 사본. 막는 것·걷는 땅·소품 자리는 그대로. 빛은 영웅 둘레가 아니라 땅에, 화면마다 하나쯤 (cell px 칸마다 하나).
## 본편에 영웅 둘레 빛만 있는 밤 전장(노량·요동·4군)은 그 빛을 땅에 놓고, 빛이 없는 낮 전장은 없는 그대로.
func theme(from: StageTheme, cell: float) -> StageTheme:
	var out := from.duplicate() as StageTheme
	out.floor_tile = load(tile) as Texture2D
	out.floor_tile_px = px
	out.floor_tile_tint = Color.WHITE
	for k: StringName in [&"floor_value", &"floor_saturation", &"floor_base", &"floor_stain", &"floor_kind", &"vignette", &"vignette_bleed",
			&"vignette_reach", &"telegraph_fill_mult", &"telegraph_line_mult"]:
		out.set(k, get(k))
	out.enemy_clarity = load(clarity) as EnemyClarity if clarity != "" else null
	out.step_fx = load(step_fx) as StepFxData if step_fx != "" else null
	out.grass_per_mpx = 0.0
	out.rock_per_mpx = 0.0
	out.look = null
	if look != "":
		out.look = (load(look) as StageLook).duplicate() as StageLook
		out.look.overlay_texture = null  # 제 전장 지도에 맞춘 겹침 그림
		out.look.overlay_alpha = 0.0
		out.look.pool_cell = cell
		if out.look.pools_per_mpx <= 0.0 and out.look.hero_light_color.a > 0.0:
			out.look.pools_per_mpx = 1.0
			out.look.pool_color = out.look.hero_light_color
		out.look.hero_light_color.a = 0.0
	return out
