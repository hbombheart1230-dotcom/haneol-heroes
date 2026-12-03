"""노량 중간 우두머리·졸개 적 .tres 만들기 (명량 도구를 노량 명단으로 바꿔 씀). 우두머리는 만들지 않는다.

쓰기: python tools/stages/make_noryang_enemies.py [--force] [<id> ...]
"""
import make_myeongnyang_enemies as base

base.STAGE_NAME = "노량"
base.TOOL = "tools/stages/make_noryang_enemies.py"
# 검은 옷 셋은 노량 갑판에서 뭉쳐 보여 몸을 밝힌다 (자객은 한 가지 검정이라 많이 밝히면 회색 덩이가 되어 조금만)
base.BODY_LIFT = {"noryang_assassin": "0.05", "noryang_ironclad": "0.14", "noryang_ninja": "0.14"}
base.ENEMIES = [
    ("noryang_ashigaru", "waegun_soldier", "왜군 망령 갑주 보병", "69"),
    ("noryang_assassin", "waegun_soldier", "왜군 망령 붉은 자객", "40"),
    ("noryang_gunner", "waegun_gunner", "왜군 망령 조총 무사", "58"),
    ("noryang_ironclad", "waegun_elite", "왜군 망령 무쇠 낭인", "52"),
    ("noryang_ninja", "waegun_gunner_captain", "왜군 망령 먹빛 자객", "49"),
    ("noryang_lantern", "waegun_drummer", "왜군 망령 등불 무사", "37"),
]

if __name__ == "__main__":
    base.main()
