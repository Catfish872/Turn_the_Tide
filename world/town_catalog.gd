extends RefCounted
## One distinct settlement and three residents for each adventure region.
const NAMES:=["灰鹭港","叶荫驿","矮人铸城","白松堡","圣烛镇","前线要塞","裂界营地"]
const ART:=["harbor_town.webp","town_forest_v012.webp","forge_town.webp","town_snow_v012.webp","town_abbey_v012.webp","front_town.webp","town_rift_v012.webp"]
const RESIDENTS:=[
 ["港务官  巴伦","商人  米拉","铁匠  杜林"],
 ["巡林官  薇岚","药草商  奥伦","木铁匠  芙蕾"],
 ["工头  哈罗克","行商  奈瑟","铸匠  蕾雅"],
 ["守烽官  伊索尔","行商  卡珊","雪原锻匠  布洛克"],
 ["司灯官  赛琳","香料商  费恩","银匠  赫妲"],
 ["队长  塞芙伦","古物商  奎恩","军械师  托兰"],
 ["界门书记  诺雅","异物商  维兰","封印匠  阿斯塔"]]
const KEYS:=["harbor","forest","forge","snow","abbey","front","rift"]
const LINES:=["潮水正退。货栈与水闸的路都在城门那边。","驿站的火整夜亮着。林里迷路的人会循着它回来。","矿车停在门外。先把该修的修好，再下矿。","风雪封路时，先看烽火，再看脚印。","灯油送到了。等钟楼的信回来，我们再点最后一盏。","前线缺的从来不止刀剑。有人还等着下一封家书。","营地的灯要朝着来路。回来的人才能认出这儿。"]
const POSITIONS:=[Vector2(315,506),Vector2(715,515),Vector2(945,504)]
const GATE_POSITION:=Vector2(1117,522)
static func body_path(region:int,role:int)->String:
 if region==2:return "res://assets/crew/town_npc_%d.webp"%(3+role)
 if region==5:return "res://assets/crew/town_npc_%d.webp"%(6+role)
 return "res://assets/crew/town_%s_%d_v012.webp"%[KEYS[region],role]
static func short_name(region:int,role:int)->String:
 return RESIDENTS[region][role].split("  ")[-1]
