# 북방 대장 원소 — 실속 영상 뽑기 (준비만, 12-21)

메인이 원소 넷이 다 모였을 때 대장당 하나씩 돌린다. 판 PNG는 저장소에 두지 않는다 (노트 폴더 `element_north_12-21/boards/`).
`<SHA>` = 통합 커밋 전체 SHA. mp4 = 실제 속도, gif = ¼ 속도 (gif_slow 4). HH_BOARD_ONLY는 ASCII sub_resource id.

| 대장 | 기술 (id) | 무대 | 적 |
|---|---|---|---|
| 갈다합 (눈) | 도끼 내려찍기 `Ju_slam` | gyeongbokgung_1433 | jurchen_chieftain |
| 이만주 (얼음) | 사냥 도약 → 착지 둥근 베기 `F_hunt_leap` | four_garrisons_1443 | four_garrisons_chief |
| 모용희 (눈보라) | 눈보라 고리 `M_snow` | yodong_402 | yodong_murongxi |

```bash
R=hbombheart1230-dotcom/haneol-heroes
run() {  # $1 이름 $2 무대 $3 적 $4 기술 id
  gh workflow run capture.yml -R $R --ref ci/capture -f ref=<SHA> \
    -f script=res://tools/shots/boss_fx_board.gd \
    -f "args={OUT}/$1 $2 res://data/enemies/$3.tres 0" -f resolution=540x960 \
    -f hh_env="HH_BOARD_READS=1,HH_BOSS_ELEMENT=1,HH_BOARD_CLIP=1,HH_BOARD_TAIL=60,HH_BOARD_ONLY=$4" \
    -f gif_dir="{OUT}/$1/clip0" -f gif_slow=4
}
run galdahap gyeongbokgung_1433 jurchen_chieftain Ju_slam
run limanju four_garrisons_1443 four_garrisons_chief F_hunt_leap
run murongxi yodong_402 yodong_murongxi M_snow
```
보내기 전 그림 검사: 같은 SHA로 `-f check=true -f check_paths=<mp4·gif>` (사용자 규칙: 그림 검사 + Codex 검토).
