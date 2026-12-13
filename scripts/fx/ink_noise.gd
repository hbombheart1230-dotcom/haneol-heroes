class_name InkNoise
extends RefCounted
## 수묵 셰이더(ink_decal·ink_vfx)가 번짐에 쓰는 잡음 그림 하나를 모두가 같이 쓴다 (끊김 12-13).
## 예전엔 쓰는 곳마다(VfxDecals 층마다, 물결 투사체, SkillVfx) 같은 설정의 이어지는 512² 잡음을 새로 만들었다.
## 이어지는(seamless) 잡음 만들기는 무겁다: 지휘관 공격 효과 층(EnemyAttackFx.layer)이 첫 공격 때 만들어지며
## S20 한산 3물결(중간 우두머리들이 소개 카드 뒤 첫 공격)에 169ms 멈칫, PC에서도 그 프레임 300~500ms. 엔진 기본 NoiseTexture2D 그대로.
## 설정이 같으면 그림도 같다 (FastNoiseLite 기본값·씨앗 0). 판 시작에 영웅 효과 층이 처음 부르며 만든다.

static var _tex: NoiseTexture2D


static func texture() -> NoiseTexture2D:
	if _tex == null:
		_tex = NoiseTexture2D.new()
		_tex.noise = FastNoiseLite.new()
		_tex.seamless = true
	return _tex
