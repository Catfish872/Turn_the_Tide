extends RefCounted
## Stable route ids, route layouts and difficulty multipliers.
const XP_SCALE:=6 # Legacy save conversion only.
const ENEMY_HP_SCALE:=1.5
const DIFFICULTIES:=[
 {"name":"普通","hp":1,"damage":1.0,"xp":1.0,"gold":1.0,"drop":1.0,"recovery":1.0,"pace":1.0},
 {"name":"冒险级","hp":2,"damage":1.18,"xp":1.8,"gold":1.8,"drop":1.8,"recovery":.86,"pace":1.08},
 {"name":"王者级","hp":3,"damage":1.38,"xp":3.0,"gold":3.0,"drop":2.8,"recovery":.73,"pace":1.16}]
const BOSSES:={
 "warehouse":"走私头目","sluice_channel":"沉闸监工","watergate":"铜冠","salvage":"封仓巡卫","hunt":"棘牙哨长","marsh":"沼泽铁颚",
 "altar":"白鹿守灵","wolf_den":"荆棘猎王","rail":"断轨监工","forge":"赤炉巨匠","furnace":"封炉守卫",
 "bridge":"冻桥看守","beacon":"烽火督军","aerie":"霜牙","avalanche":"白崖石怪","priory":"执灯大祭司",
 "cathedral":"无钟主祭","citadel":"王旗守将","supply":"辎重指挥官","tomb":"古王残影","rift":"裂界守将",
 "abyss":"深渊看门人","ordeal":"破界审判官"}

# Promote only routes which had no warden encounter in 0.1.12.
const BOSS_ARCHETYPES:={
 "warehouse":"raider","sluice_channel":"crusher","salvage":"guard","hunt":"raider",
 "marsh":"crusher","altar":"guard","rail":"crusher","forge":"crusher",
 "bridge":"guard","beacon":"sentry","avalanche":"crusher","priory":"sentry",
 "supply":"crusher"
}

static func tier(difficulty:int)->Dictionary:
 return DIFFICULTIES[clampi(difficulty,0,DIFFICULTIES.size()-1)]
static func rank_extra_enemies(normal_count:int,difficulty:int)->int:
 if difficulty==1:return ceili(float(normal_count)*.5)
 return normal_count if difficulty==2 else 0

const REGION_NAMES := ["灰鹭港","荆棘林地","赤铁山脉","苍白山口","圣烛领","断旗平原","终局"]
const REGION_LEVELS := [1,5,15,25,35,45,50]
# id, visible name, entry level, required clear, first-clear level, visual/room ids, encounter pattern.
const ROUTE_ROWS := [
 ["hunt","猎道",5,"watergate",8,8,"wolves"],
 ["marsh","黑根沼地",8,"hunt",11,8,"poison"],
 ["altar","白鹿遗坛",11,"marsh",15,8,"roots"],
 ["wolf_den","猎王洞",8,"hunt",0,8,"hunt"],
 ["rail","断轨矿坑",15,"altar",20,9,"rail"],
 ["forge","熔炉堡",20,"rail",25,9,"smith"],
 ["furnace","封炉",20,"rail",0,9,"forge"],
 ["bridge","冻桥",25,"forge",28,10,"bridge"],
 ["beacon","守烽营",28,"bridge",31,10,"beacon"],
 ["aerie","霜牙巢",31,"beacon",35,10,"aerie"],
 ["avalanche","雪崩旧道",28,"bridge",0,10,"chase"],
 ["priory","百灯修院",35,"aerie",40,11,"clergy"],
 ["cathedral","无钟大教堂",40,"priory",45,11,"bell"],
 ["citadel","王旗城塞",45,"cathedral",50,12,"siege"],
 ["supply","辎重路",45,"cathedral",0,12,"supply"],
 ["tomb","古王墓",45,"cathedral",0,12,"tomb"],
 ["rift","异界回廊",50,"citadel",0,13,"rift"],
 ["abyss","深渊之门",50,"citadel",0,13,"abyss"],
 ["ordeal","破界试炼",50,"rift",0,13,"ordeal"]
]
const SHOP_TIERS := [
 ["ranger_spear","猎手长枪","weapon",1,95,5,10],
 ["trail_coat","行旅轻甲","coat",1,78,5,33],
 ["iron_spear","赤铁长枪","weapon",1,164,15,17],
 ["iron_coat","赤铁护衣","coat",1,137,15,43],
 ["frost_spear","寒纹长枪","weapon",1,214,25,24],
 ["frost_coat","雪原厚袄","coat",1,174,25,55],
 ["vow_spear","守誓长枪","weapon",1,268,35,32],
 ["vow_coat","圣烛轻甲","coat",1,213,35,70],
 ["front_spear","先锋长枪","weapon",1,320,45,40],
 ["front_coat","先锋护衣","coat",1,247,45,85],
 ["veteran_spear","银纹长枪","weapon",1,410,50,47],
 ["veteran_coat","银纹护衣","coat",1,300,50,103],
]
const REWARDS:= {
 "moon_spear":{"name":"长夜之誓","slot":"weapon","rarity":5,"level":50,"atk":61,"price":0,"shard":42},
 "crosswind_spear":{"name":"穿阵长枪","slot":"weapon","rarity":4,"level":50,"atk":50,"price":0,"crest":18},
 "rift_cuirass":{"name":"裂界护衣","slot":"coat","rarity":4,"level":50,"hp":131,"guard":5,"price":0,"crest":18,"set":"rift"},
 "rift_ring":{"name":"裂界指环","slot":"ring","rarity":4,"level":50,"hp":29,"guard":2,"price":0,"crest":10,"set":"rift"},
 "rift_belt":{"name":"裂界腰带","slot":"belt","rarity":4,"level":50,"hp":32,"guard":2,"price":0,"crest":10,"set":"rift"},
 "bulwark_coat":{"name":"磐石护衣","slot":"coat","rarity":4,"level":50,"hp":150,"guard":5,"price":60,"crest":18,"set":"bulwark"},
 "bulwark_ring":{"name":"磐石指环","slot":"ring","rarity":4,"level":50,"hp":32,"guard":2,"price":35,"crest":10,"set":"bulwark"},
 "bulwark_belt":{"name":"磐石腰带","slot":"belt","rarity":4,"level":50,"hp":36,"guard":2,"price":45,"crest":10,"set":"bulwark"},
 "oath_shoulder":{"name":"守誓头肩","slot":"shoulder","rarity":2,"level":40,"hp":28,"guard":2,"price":92,"iron":4},
 "forge_boots":{"name":"封炉短靴","slot":"boots","rarity":2,"level":20,"hp":27,"guard":2,"price":68,"iron":3},
 "trapper_band":{"name":"猎王手镯","slot":"bracelet","rarity":2,"level":8,"hp":22,"price":52,"iron":3},
 "monk_chain":{"name":"百灯项链","slot":"necklace","rarity":2,"level":35,"hp":24,"guard":2,"price":70,"iron":3},
 "front_legs":{"name":"前线护腿","slot":"trousers","rarity":2,"level":45,"hp":35,"guard":2,"price":124,"iron":4}
}
const EXTRA_RECIPES:={
 "dock_tunic":{"name":"防潮皮衣","slot":"coat","rarity":2,"level":4,"hp":28,"guard":3,"price":47,"iron":3},
 "trail_ring":{"name":"石纹指环","slot":"ring","rarity":2,"level":8,"hp":15,"guard":1,"price":48,"iron":3},
 "rail_belt":{"name":"矿监铆带","slot":"belt","rarity":2,"level":20,"hp":24,"guard":2,"price":72,"iron":4},
 "beacon_bracelet":{"name":"烽台腕扣","slot":"bracelet","rarity":2,"level":28,"hp":25,"guard":2,"price":82,"iron":4}
}
const REGIONAL_DROPS:=[
 "abyss_dock_belt","abyss_forest_ring","abyss_iron_shoulder",
 "abyss_frost_boots","abyss_abbey_chain","abyss_banner_greaves"
]
const REGIONAL_REWARDS:={
 "abyss_dock_belt":{"name":"沉锚束带","slot":"belt","rarity":3,"level":1,"hp":14,"guard":2,"price":0},
 "abyss_forest_ring":{"name":"空枝誓环","slot":"ring","rarity":3,"level":5,"hp":23,"guard":2,"price":0},
 "abyss_iron_shoulder":{"name":"暗炉肩铠","slot":"shoulder","rarity":3,"level":15,"hp":26,"guard":3,"price":0},
 "abyss_frost_boots":{"name":"冻影铁靴","slot":"boots","rarity":3,"level":25,"hp":32,"guard":2,"price":0},
 "abyss_abbey_chain":{"name":"失辉念珠","slot":"necklace","rarity":3,"level":35,"hp":34,"guard":3,"price":0},
 "abyss_banner_greaves":{"name":"折旗护腿","slot":"trousers","rarity":3,"level":45,"hp":41,"guard":3,"price":0}
}
const REGIONAL_ODDS:=[28,46,68]
const ABYSS_EPIC_ONE_IN:=[14,8,5]
const UNLOCK_RECIPE:={"dock_tunic":"watergate","trail_ring":"hunt","rail_belt":"rail","beacon_bracelet":"bridge","oath_shoulder":"priory","forge_boots":"rail","trapper_band":"hunt","monk_chain":"aerie","front_legs":"cathedral"}
const ELITES:=["hunt","forge","aerie","bell","siege","tomb","rift","abyss","ordeal"]

static func route_book(base: Dictionary)->Dictionary:
 var out:=base.duplicate(true)
 out["sluice_channel"]={"name":"旧闸暗渠","level":5,"requires":"","requiresJob":"sluice_repair","goal":0,
  "rooms":[[2,6,3,7],[3,2,6,7]],"iron":4,"region":0,"pattern":"sluice_channel","optional":true}
 for row in ROUTE_ROWS:
  var zone: int=row[5]-7
  var art_id: int=row[5]
  var first: int=row[4]
  var optional:=first==0
  var count: int=(5 if row[2]<15 else (6 if row[2]<35 else 7)) if not optional else (5 if row[2]>=45 else 4)
  var direct: Array=[]
  direct.resize(count)
  direct.fill(art_id)
  var alternate:=direct.duplicate()
  if optional and row[2]<45:
   alternate.append(art_id)
  out[row[0]]={"name":row[1],"level":row[2],"requires":row[3],"goal":first,
    "rooms":[direct,alternate],
    "iron":3+zone/2,"region":zone,"pattern":row[6],
    "optional":optional}
 for id in out:
  var spec:Dictionary=out[id]
  var lv:int=spec.level
  var goal:int=spec.get("goal",0)
  var clears:=6 if lv<5 else (7 if lv<25 else (8 if lv<40 else 9))
  spec.xp=ceili(float(xp_floor(goal)-xp_floor(lv))/clears) if goal>lv else (roundi(xp_to_next(lv)*.42) if lv<50 else 0)
  if lv>=5:spec.gold=110+lv*7+int(spec.get("region",0))*12
 return out

static func item_book(base: Dictionary)->Dictionary:
 var out:=base.duplicate(true)
 for row in SHOP_TIERS:
  out[row[0]]={"name":row[1],"slot":row[2],"rarity":row[3],"price":row[4],"level":row[5]}
  out[row[0]]["atk" if row[2]=="weapon" else "hp"]=row[6]
  if row[2]=="coat":
   out[row[0]].guard=roundi(row[5]/8.0)+1
 out.merge(REWARDS,true)
 out.merge(EXTRA_RECIPES,true)
 out.merge(REGIONAL_REWARDS,true)
 return out

static func xp_floor(lv: int)->int:
 var total:=0
 for l in range(1,clampi(lv,1,50)):
  total+=xp_to_next(l)
 return total

static func xp_to_next(lv:int)->int:
 return 540+lv*48+lv*lv*8

static func upgrade_legacy_xp(xp:int)->int:
 for lv in range(50,0,-1):
  var low:=legacy_xp_floor(lv)*XP_SCALE
  if xp<low:continue
  if lv==50:return xp_floor(50)
  var high:=legacy_xp_floor(lv+1)*XP_SCALE
  return xp_floor(lv)+mini(xp_to_next(lv)-1,floori(float(xp-low)/(high-low)*xp_to_next(lv)))
 return 0

static func legacy_xp_floor(lv: int)->int:
 if lv<=1:return 0
 if lv==2:return 55
 if lv==3:return 125
 if lv==4:return 205
 return 290+(lv-5)*46

static func scale(route: Dictionary)->float:
 var lv:=float(route.get("level",1))
 if lv<=3:return .25
 if lv<35:return .31+lv*.013
 return .83+(lv-35.0)*.021

static func encounter(spec: Dictionary,index: int,variant: int)->Array:
 var pattern: String=spec.pattern
 var n: int=spec.level
 var base:=221+n*3
 var last:=index==variant
 var row: Array
 match pattern:
  "sluice_channel":
   if last:return [["warden",892,518,base*3],["guard",1037,457,base]]
   if index==1:return [["guard",740,490,base],["sentry",964,557,base]]
   if index==2:return [["crusher",816,493,base+86],["raider",1024,537,base]]
   return [["raider",711,547,base],["guard",858,465,base],["sentry",1072,542,base]]
  "hunt":
   row=[["raider",703,459,base],["raider",922,559,base+38]] if not last else [["warden",891,509,1050],["raider",1046,552,base-37]]
  "wolves","chase":
   row=[["raider",675,468,base],["raider",900,548,base],["raider",1076,493,base]] if not last else [["crusher",848,503,base+115],["raider",1021,536,base]]
  "poison","roots","clergy":
   row=[["guard",711,462,base+25],["sentry",978,539,base],["guard" if index==2 else "raider",1030,458,base]] if not last else [["crusher",842,512,base+180],["sentry",1070,463,base]]
  "rail","smith","forge":
   row=[["guard",728,513,base],["crusher",872,461,base+95],["sentry",1060,555,base-25]] if not last else [["warden" if pattern=="forge" else "crusher",874,501,base*3],["sentry",1075,468,base]]
  "bridge","beacon","aerie":
   row=[["raider",747,462,base],["sentry",920,551,base],["raider",1054,499,base]] if not last else [["warden" if pattern=="aerie" else "crusher",870,509,base*3],["raider",1042,459,base]]
  "rift":
   row=[["guard",730,478,base+45],["crusher",894,554,base+105],["guard",1060,456,base+22]] if not last else [["warden",869,504,base*5],["crusher",1030,478,base+149]]
  "abyss":
   row=[["raider",667,479,base],["sentry",907,552,base+28],["sentry",1042,449,base+28]] if not last else [["warden",872,516,base*5],["sentry",1023,454,base]]
  "supply":
   row=[["raider",815,518,base],["guard",758,564,base+35],["sentry",1015,452,base-20]] if not last else [["raider",865,515,base+65],["crusher",715,503,base+118],["sentry",1057,456,base-20]]
  "bell","siege","tomb","ordeal":
   row=[["guard",730,480,base],["crusher",892,552,base+90],["sentry",1055,455,base]] if not last else [["warden",866,508,base*(7 if pattern=="ordeal" else 5)],["sentry",1070,465,base+24]]
  _:
   row=[["raider",735,510,base],["guard",878,466,base],["sentry",1029,557,base]]
 if last and not row.any(func(enemy):return enemy[0]=="warden"):
  # The supply runner remains a separate objective, never the boss.
  var slot: Array=row[1] if pattern=="supply" else row[0]
  slot[0]="warden"
  slot[3]=maxi(slot[3],base*3)
 if not last and index>1:
  if index%2==0:
   var slot: Array=row[0]
   slot[0]="guard" if pattern in ["smith","rift","bell","siege","ordeal"] else "raider"
   slot[2]=560
   row[1][2]=445
  else:
   var slot: Array=row[-1]
   slot[0]="sentry" if pattern not in ["wolves","hunt","chase"] else "crusher"
   slot[1]=1005
   slot[2]=523
 return row
