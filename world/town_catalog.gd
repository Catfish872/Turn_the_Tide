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
## Arrival points sit on the walkable side of a painted threshold. The art
## bounds can reach further up/left than the walkable strip.
const GATE_POSITION:=Vector2(588,491)
const EXIT_POINTS:=[
 GATE_POSITION,Vector2(186,476),Vector2(625,476),Vector2(631,476),
 Vector2(535,480),Vector2(411,480),Vector2(695,482)]
const EXIT_ART_RECTS:=[
 Rect2(479,351,175,145),Rect2(83,284,126,191),Rect2(550,339,151,139),
 Rect2(556,340,151,138),Rect2(450,251,163,232),Rect2(315,184,192,299),
 Rect2(602,232,185,257)]
const EXIT_PLAQUES:=[
 Vector2(588,404),Vector2(139,301),Vector2(628,360),Vector2(632,366),
 Vector2(530,317),Vector2(410,227),Vector2(694,366)]
const EXIT_NAMES:=["码头通道","林地入口","矿道入口","雪原通道","修院拱门","要塞城门","裂界阶梯"]
const TRAVEL_POINTS:=[
 Vector2(206,555),Vector2(561,481),Vector2(246,526),Vector2(207,514),
 Vector2(756,487),Vector2(1060,520),Vector2(213,531)]

static func resident_position(region:int,role:int)->Vector2:
 # Leave the actual opening and the approach to it visible and clickable.
 if role==1:
  match region:
   2:return Vector2(808,515)
   3:return Vector2(799,515)
   4:return Vector2(902,515)
   6:return Vector2(858,515)
 if role==2 and region in [4,6]:return Vector2(1090,504)
 if role==0 and region==5:return Vector2(226,515)
 return POSITIONS[role]
static func body_path(region:int,role:int)->String:
 return "res://assets/crew/town_recast_%s_%d.webp"%[KEYS[region],role]
static func short_name(region:int,role:int)->String:
 return RESIDENTS[region][role].split("  ")[-1]
