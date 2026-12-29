class_name PalisadeArt
extends Node2D
## 경복궁 목책 그림 (gyeongbok_palisade, BossBinds.raise_walls — 사용자 "여진 대장 막는 기구물이 아예 안 보임" → "목책 완전 구려,
## 코덱스한테 그려오라고 해" → 후보 '나' 껍질 통나무, "좀 수묵 처리해서 배경과 어우러지게"): 예전엔 몸 위에 먹 쪽으로 섞은
## 가는 말뚝 셋만 그려 어두운 궁 바닥에 묻혔다. 이제 수묵 처리한 통나무 그림 세 장(솟는 중·서 있음·무너지는 중,
## assets/props/gyeongbok/palisade_*.png)으로:
## 땅에서 솟는 그림으로 올라와(RISE_TIME) 서 있는 그림으로 바뀌고, 수명이 다하기 전 무너지는 그림으로 바뀌어 가라앉으며 사라진다(SINK_TIME).
## 12-29 정면 딱지라 납작하던 것을 위에서 비스듬히 본 두 겹 목책으로 (밑동 흙 + 눕는 그림자, tools/art/pack_palisade.py). 세 장은 같은 칸이다.
## 그림만 움직인다 (몸·충돌은 그대로 — 판 결과에 안 닿음). 처음 그릴 때 EnemyArt가 붙인다. 그림이 바뀔 때만 다시 그린다 (판 동안 세 번).

const NAME := &"PalisadeArt"
const ENEMY_ID := &"gyeongbok_palisade"
const RISE := preload("res://assets/props/gyeongbok/palisade_rise.png")
const STAND := preload("res://assets/props/gyeongbok/palisade_stand.png")
const FALL := preload("res://assets/props/gyeongbok/palisade_fall.png")
## 그림 칸 높이 = 몸 반지름 × 이 배 (목책 몸은 30 → 약 105px, 나머지는 그림자 자리). 칸 아래 끝은 발 아래 FOOT × 반지름.
const HEIGHT := 3.885
const FOOT := 0.797
## 솟기·무너지기(초), 솟는 동안 앞쪽은 솟는 그림, 솟는 끝에 조금 넘쳤다가 자리.
const RISE_TIME := 0.22
const RISE_SWAP := 0.6
## 솟는 그림의 몸 키 ÷ 서 있는 그림의 몸 키 (바뀌는 때 키가 튀지 않게).
const RISE_BODY := 0.68
const SINK_TIME := 0.35
const OVERSHOOT := 1.08

var enemy: Enemy
## 남은 수명을 세는 Lifetime (없으면 무너지기 없음 — 부서질 때까지 선다).
var life: Lifetime
var _age := 0.0
var _tex: Texture2D = RISE


## 목책 몸에 그림을 붙인다 (이미 있으면 그것). 같은 생성기에서 이 몸을 세는 Lifetime을 찾아 둔다.
static func ensure(e: Enemy) -> PalisadeArt:
	if not is_instance_valid(e) or e.is_queued_for_deletion():
		return null
	var got := e.get_node_or_null(NodePath(NAME)) as PalisadeArt
	if got:
		return got
	var a := PalisadeArt.new()
	a.name = NAME
	a.enemy = e
	a.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # 작게 줄여 그려도 매끈하게
	var p := e.get_parent()
	if p:
		for c in p.get_children():
			if c is Lifetime and (c as Lifetime).target == e:
				a.life = c
				break
	a.scale = Vector2(1.0, 0.3)
	e.add_child(a)
	return a


func _process(delta: float) -> void:
	_age += delta
	var k := 1.0
	var tex: Texture2D = STAND
	if _age < RISE_TIME:  # 땅에서 솟는다 (앞쪽은 솟는 그림, 끝에 조금 넘쳤다가 자리)
		var t := _age / RISE_TIME
		tex = RISE if t < RISE_SWAP else STAND
		if t < RISE_SWAP:
			k = lerpf(0.3, 1.0, ease(t / RISE_SWAP, 0.4))
		elif t < 0.8:  # 솟는 그림의 키에서 이어 자란다
			k = lerpf(RISE_BODY, OVERSHOOT, (t - RISE_SWAP) / (0.8 - RISE_SWAP))
		else:
			k = lerpf(OVERSHOOT, 1.0, (t - 0.8) / 0.2)
	var a := 1.0
	if life and is_instance_valid(life) and life.left < SINK_TIME:  # 무너지는 그림으로 가라앉으며 옅어진다
		var s := clampf(life.left / SINK_TIME, 0.0, 1.0)
		tex = FALL
		k = minf(k, lerpf(0.35, 1.0, s))
		a = s
	if tex != _tex:
		_tex = tex
		queue_redraw()
	var sc := Vector2(1.0, k)
	if scale != sc:
		scale = sc
	var hit := enemy != null and is_instance_valid(enemy) and enemy.flash_left() > 0.0
	var want := Color(1.5, 1.5, 1.5, a) if hit else Color(1, 1, 1, a)
	if modulate != want:
		modulate = want


func _draw() -> void:
	var r := enemy.body_radius if enemy else 30.0
	var h := r * HEIGHT * float(_tex.get_height()) / float(STAND.get_height())  # 세 장은 같은 비율로 구웠다: 서 있는 그림 기준
	var w := h * float(_tex.get_width()) / float(_tex.get_height())
	draw_texture_rect(_tex, Rect2(Vector2(-w * 0.5, r * FOOT - h), Vector2(w, h)), false)
