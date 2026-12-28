class_name SkillArtLayer
extends RefCounted
## 기술 그림을 적·영웅 아래 층에 그린다 (시험판 12 사용자: "스킬 효과 때문에 적이 안 보여").
## 캔버스는 z가 같으면 나무 순서대로 그린다. main에서 FxLayer는 무대(Arena) 뒤, EnemySpawner·Player 앞이라
## 큰 그림을 절대 z = CombatFeelData.skill_art_z(0)로 내리면 무대 바닥 위·적과 영웅 아래에 놓인다.
## 내리는 것: VfxDecals(그림·빛 번짐·그림 조각·바닥 자국), SkillVfx(물보라·불똥 입자), 그림 탄(Projectile.art),
## 바닥 웅덩이(DamageZone). 부른 동물·도는 글자(OrbitGlyphs) 같은 '몸 있는 것'은 그대로.
## 그대로 위(FxLayer z): 판정 고리·바늘·베인 자국(VfxPieces 먹 층), 피해 숫자·불꽃(FxLayer), 접점 섬광(HitImpactLayer).
## 그리기 호출: 층만 바꾸므로 그리는 것은 같다 (묶음 경계만 바뀔 수 있어 전후 숫자를 잰다).


static func under(f: Feedback) -> bool:
	return f != null and f.feel != null and f.feel.skill_art_under


## Feedback._ready에서 효과 노드를 만든 뒤 한 번.
static func setup(f: Feedback) -> void:
	if not under(f) or f.decals == null:
		return
	var z := f.feel.skill_art_z
	for n: CanvasItem in [f.decals, f.skill_vfx]:
		n.z_as_relative = false
		n.z_index = z
	var ink := f.decals.pieces.ink_node()  # 판정 고리·바늘·베인 자국: 적 위에 남긴다 (FxLayer와 같은 z)
	ink.z_as_relative = false
	ink.z_index = f.fx.z_index if f.fx else 5


## 내릴 것인지: 그림 탄·바닥 웅덩이.
static func lowers(n: Node) -> bool:
	if n is Projectile:
		return (n as Projectile).art != null or (n as Projectile).art_sheet != null
	return n is DamageZone or n is FanWaveFx or n is InkDragonFx or n is YiBiteSplash or n is YiWaterPath or n is QuakeEarthFx or n is RisingRockFx or n is DeepSealFx or n is ConquerorSealFx or n is CanvasHold or n is PlumTree  # 순신 부채 파도 마루·먹 용도 적 아래 (사용자 '스킬 효과 때문에 적이 안 보여')


## 트리에 붙은 n을 FxLayer 바로 뒤로 옮긴다 (같은 부모일 때만; 부모는 그대로라 탄 찾기·지우기는 같다).
static func place(n: Node2D, fx: Node) -> void:
	if n == null or fx == null or not lowers(n) or not under(Feedback.instance):
		return
	var parent := n.get_parent()
	if parent == null or fx.get_parent() != parent:
		return
	var below := n is Projectile and (n as Projectile).art_below_strips  # 칼선(그림 띠)이 물결 위에 (해일검기 HaeilCut)
	if below:
		if n.get_index() > fx.get_index():
			parent.move_child(n, fx.get_index())
	else:
		parent.move_child(n, fx.get_index() + 1)
	n.z_as_relative = false
	n.z_index = Feedback.instance.feel.skill_art_z
