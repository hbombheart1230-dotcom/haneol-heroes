class_name ChargeRelease
extends RefCounted
## 충전 기술을 놓는 순간 공통 연출 (ChargeScaling 값): 모은 만큼 화면 흔들림, 다 모았으면 시전 이펙트를 높은 단계로
## 한 번 더 + 흰 고리 (범위가 뛰었다는 표시). 해일검기·낙뢰·성좌진·화폭이 같이 쓴다.


## def: 충전 기술, c: 모은 비율 0~1, at: 터지는 자리, dir: 바라보는 방향. 다 모았으면 true.
## ring: 흰 고리가 적어도 이만큼은 크게 (화폭의 먹 고리 바깥).
## shake·vfx_gain이 0 이상이면 ChargeScaling 값 대신 (해일검기는 자기 값을 그대로 쓴다).
static func play(ctx: SkillContext, def: SkillDef, c: float, at: Vector2, dir: Vector2,
		shake: float = -1.0, vfx_gain: int = -1, ring: float = 0.0) -> bool:
	var sc := def.charge_scaling if def else null
	if sc == null:
		return false
	var s := sc.release_shake if shake < 0.0 else shake
	if s > 0.0:
		Feedback.shake(s * sc.at(sc.fx, c))
	if not sc.is_full(c):
		return false
	var gain := sc.full_vfx_gain if vfx_gain < 0 else vfx_gain
	if gain > 0 and def.vfx_cast:
		Feedback.vfx_burst(def.vfx_cast, at, dir, def.vfx_level + gain)
	if sc.full_ring > 0.0 and ctx and ctx.fx and def.get("buildup") == null:  # 기 모았다 쾅(낙뢰)은 어두운 하늘과 벼락이 알려 준다 (고리 없이)
		ctx.fx.add_ring(at, maxf(sc.full_ring, ring), 0.35, Color(1, 1, 1))
	_full_release(ctx, sc, dir)
	FormationRout.arm(ctx)  # 이 한 방이 대형을 꿰뚫으면 줄이 무너진다 (C3)
	return true


## 다 모아 놓는 순간만 (짧게 놓기와 갈리게, 0.4.5 C2): 판 시각 멈춤·겨눈 쪽 화면 밀기·저음·진동. 값이 0·빈 값이면 아무것도 안 함.
## 멈춤 끔(ctx.hit_stop_enabled false — 같이 싸우기 도우미 등)이면 넷 다 건너뛴다 (판 전체를 멈추지 않게, 통합 검토 B1).
static func _full_release(ctx: SkillContext, sc: ChargeScaling, dir: Vector2) -> void:
	if ctx == null or not ctx.hit_stop_enabled:
		return
	ctx.hit_stop(sc.full_release_stop)  # 스위치·나무 확인은 SkillContext
	var fb := Feedback.instance
	if fb == null:
		return
	if sc.full_release_sfx != &"":
		fb.play(sc.full_release_sfx, 0.0)
	if sc.full_release_kick > 0.0:
		fb.kick(dir, sc.full_release_kick)
	HapticPlayer.cue(fb, &"charge_release_full", sc.full_release_haptic_ms, sc.full_release_haptic_amp)
