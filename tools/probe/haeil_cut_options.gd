class_name HaeilCutOptions
extends RefCounted
## 해일검기 '칼로 해일을 베어 낸다' 방안 (사용자 18.3 피드백 12-07): 찍기 도구(skill_gif HH_HAEIL_AB=now-a-b-c)가 같은 장면에서
## 방안만 바꿔 차례로 찍는다 (데이터 파일은 그대로, 판 안 HaeilSkill.cut만). 피해·범위·판정 그대로.
## 가 = 칼에서 솟는 해일: 놓는 순간 내딛어 베기 + 앞에 큰 붓 초승달 칼선 + 물결이 칼선에서 늘어나며 솟음.
## 나 = 검기 물마루: 물마루 겹 많이(3~8)·잔상 5·뒤 큰 물결 흐리게(덩어리 덜) + 물결 길을 지나가는 흰 칼빛 줄 셋.
## 다 = 가 + 나 + 놓는 순간 0.1초 슬로(물이 멈칫했다 쏟아짐) + 끝에서 해일이 부서지는 포말. 칼선·멈칫·부서짐은 가득만.

const CRESCENT := preload("res://assets/vfx/brush_crescent.png")
const STREAK := preload("res://assets/vfx/ink_streak.png")
const BLADE := preload("res://assets/vfx/tidal_blade.png")
const LUNGE := preload("res://data/heroes/body_motion/yi_sun_sin_lunge.tres")
const BREAK := preload("res://data/vfx/skill/yi_sun_sin_haeil_break.tres")


static func apply(h: HeroData, opt: String) -> void:
	var s := h.kit.charge as HaeilSkill if h and h.kit else null
	if s == null:
		return
	if opt == "now" or opt == "":
		s.cut = null
		s.body_motion = null
		return
	var c := HaeilCutData.new()
	var a := opt == "a" or opt == "c"
	var b := opt == "b" or opt == "c"
	if a:
		c.slash_tex = CRESCENT
		c.slash_len_k = 0.9
		c.slash_width_k = 1.5
		c.lunge = true
		c.launch = 0.3
		s.body_motion = LUNGE
	else:
		s.body_motion = null
	if b:
		c.wave_art = BLADE  # 앞이 칼날 초승달인 물결 (덩어리 대신)
		var r := float(BLADE.get_height()) / BLADE.get_width()  # 판정 px는 그대로: 높이 비율만 맞춤
		c.art_size = Vector2(s.wave_art_size.x, s.wave_art_size.x * r)
		var hb := s.hit_body
		var k := s.wave_art_size.y / c.art_size.y
		c.hit_body = Rect2(hb.position.x, 0.5 - (0.5 - hb.position.y) * k, hb.size.x, hb.size.y * k)
		c.blades = Vector2i(3, 8)
		c.ghosts = 5
		c.back_alpha = 0.35
		c.streak_tex = STREAK
		c.streaks = 3
	if opt == "c":
		c.hold_time = 0.1
		c.break_vfx = BREAK
		c.break_at = 0.22
		c.break_sfx = &"gugak_buk"
	s.cut = c
