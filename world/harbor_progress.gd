extends RefCounted
## Persistent economy for the adventure. Combat receives a snapshot of equipped stats.
const Supply=preload("res://world/supply_catalog.gd")
const Jobs=preload("res://world/commission_book.gd")
const Journal=preload("res://world/routes_journal.gd")
const Catalog=preload("res://world/adventure_catalog.gd")
const SAVE_PATH := "user://saves/harbor_profile_v2.json"
const PREVIOUS_SAVE_PATH := "user://saves/harbor_profile_v1.json"
const SLOTS := ["weapon","coat","trousers","shoulder","belt","boots","bracelet","necklace","ring"]
const SLOT_NAMES := ["武器","上衣","下装","头肩","腰带","鞋","手镯","项链","戒指"]
const WEAPONS := ["长枪","战戟","太刀","巨剑","拳套","法杖"]
const ARMORS := ["布甲","皮甲","轻甲","重甲","板甲"]
const CLASS_RULE := {"id":"red_plume","weapons":["长枪"],"mastery":"轻甲"}
const ARMOR_SLOTS := ["coat","trousers","shoulder","belt","boots"]
const ARMOR_OVERRIDES := {"leather_coat":"皮甲","dock_boots":"皮甲","warden_clasp":"重甲","bulwark_coat":"板甲","bulwark_belt":"板甲","iron_coat":"重甲","forge_boots":"重甲","frost_coat":"布甲"}
const BASE_ITEMS := {
 "dock_spear":{"name":"船工长枪","slot":"weapon","rarity":0,"price":34,"atk":4},
 "watch_spear":{"name":"港卫长枪","slot":"weapon","rarity":1,"price":88,"atk":7},
 "leather_coat":{"name":"旧皮甲","slot":"coat","rarity":0,"price":26,"hp":16},
 "watch_coat":{"name":"巡港护衣","slot":"coat","rarity":1,"price":52,"hp":24,"guard":2},
 "dock_boots":{"name":"油革短靴","slot":"boots","rarity":0,"price":29,"hp":12},
 "brass_ring":{"name":"铜铆指环","slot":"ring","rarity":1,"price":35,"hp":10},
 "heron_spear":{"name":"灰鹭长枪","slot":"weapon","rarity":2,"price":75,"iron":3,"atk":12},
 "warden_clasp":{"name":"闸卫铜扣","slot":"belt","rarity":2,"price":0,"guard":3,"hp":18}
}
const STOCK := ["dock_spear","watch_spear","leather_coat","watch_coat","dock_boots","brass_ring"]
const BASE_ROUTES := {
 "warehouse":{"name":"走私货栈","level":1,"goal":3,"rooms":[[2,3,1,6,5],[2,1,4,3,5]],"gold":75,"iron":3,"xp":125},
 "watergate":{"name":"铜冠水闸","level":3,"goal":5,"rooms":[[3,4,6,5,7],[3,6,5,4,7]],"gold":120,"iron":3,"xp":165},
 "salvage":{"name":"灰鹭港封仓","level":3,"rooms":[[2,6,3,4,5],[2,5,4,3,6]],"gold":0,"iron":0,"xp":105}
}
const CARGO := {
 "seal":{"name":"旧王印玺","price":112,"size":Vector2i(1,1),"rarity":2},
 "silver":{"name":"藏银匣","price":97,"size":Vector2i(2,1),"rarity":2},
 "relic":{"name":"镀金香炉","price":128,"size":Vector2i(2,2),"rarity":2},
 "stone":{"name":"海关砝码","price":22,"size":Vector2i(1,1),"rarity":1},
 "thread":{"name":"韧皮线轴","price":18,"size":Vector2i(1,1),"rarity":1},
 "plate":{"name":"精铁锭","price":36,"size":Vector2i(2,1),"rarity":1},
 "compass":{"name":"测潮罗盘","price":68,"size":Vector2i(2,1),"rarity":1},
 "mandate":{"name":"西岸通关手令","price":83,"size":Vector2i(1,2),"rarity":2},
 "chalice":{"name":"斐恩礼杯","price":144,"size":Vector2i(1,2),"rarity":2},
 "truce":{"name":"停战契印","price":262,"size":Vector2i(2,1),"rarity":4},
 "opal":{"name":"旧王冠坠饰","price":316,"size":Vector2i(1,1),"rarity":4},
 "astrolabe":{"name":"星渡仪","price":438,"size":Vector2i(2,2),"rarity":5}
}
const OPEN_CACHE:=[["stone",18],["thread",16],["plate",21],["compass",16],["mandate",12],["silver",7],["seal",6],["relic",4]]
const CLOSED_CACHE:=[["plate",9],["compass",10],["mandate",14],["silver",16],["seal",16],["relic",14],["chalice",12],["truce",5],["opal",3],["astrolabe",1]]

static func cache_item(seed_value:int,room_index:int,cache_index:int,risk:bool,difficulty:int=0)->String:
 var bucket:Array=CLOSED_CACHE if risk else OPEN_CACHE
 var rng:=RandomNumberGenerator.new()
 rng.seed=(seed_value*721785249) ^ (room_index*1203312773) ^ ((cache_index+17)*2399846749)
 var item:String=bucket[0][0]
 for attempt in range(clampi(difficulty,0,2)+1):
  var roll:=rng.randi_range(0,99)
  for row in bucket:
   if roll<int(row[1]):
    if attempt==0 or CARGO[row[0]].rarity>CARGO[item].rarity:
     item=row[0]
    break
   roll-=int(row[1])
 return item

const BAG := Vector2i(7,8)
const SKILL_LEVELS := {"attack":1,"jump":1,"dodge":1,"launch":1,"lift":5,"rush":10,"chase":15,"skill":15,"eddy":20,"ult":25,"break":30}
static var ITEMS: Dictionary=Catalog.item_book(BASE_ITEMS)
static var ROUTES: Dictionary=Catalog.route_book(BASE_ROUTES)
var state: Dictionary
var path: String
var blocked:=false

func _init(save_path:=SAVE_PATH,legacy_path: String=PREVIOUS_SAVE_PATH)->void:
 path=save_path
 if path!=SAVE_PATH and legacy_path==PREVIOUS_SAVE_PATH: legacy_path=""
 state={"schema":2,"gold":110,"iron":0,"xp":0,"owned":[],"equipped":{},"clears":{},"cargo":{},"shard":0,"crest":0,"forge":{},"pity":{},"claimed":{},"fragments":{}}
 if path.is_empty():
  return
 var source:=path
 if not FileAccess.file_exists(source):
  if legacy_path.is_empty() or not FileAccess.file_exists(legacy_path):
   return
  source=legacy_path
 var parser:=JSON.new()
 if parser.parse(FileAccess.get_file_as_string(source))!=OK or not valid(parser.data) or (source!=path and int(parser.data.schema)!=1):
  blocked=true
  return
 var restored: Dictionary=parser.data
 for optional in ["shard","crest","forge","pity","claimed","fragments"]:
  if not restored.has(optional):
   restored[optional]=state[optional]
 for k in ["gold","iron","xp","shard","crest"]:
  restored[k]=int(restored[k])
 for k in ["clears","cargo","forge","pity"]:
  for id in restored[k]:
   restored[k][id]=int(restored[k][id])
 if int(restored.schema)==1:
  restored.xp=mini(Catalog.xp_floor(50),int(restored.xp)*Catalog.XP_SCALE)
  restored.schema=2
  if not commit(restored):
   blocked=true
   state=restored # The original file stays intact if migration cannot write.
   return
 restored.schema=2
 state=restored

static func whole(v: Variant)->bool:
 return (v is float or v is int) and v>=0 and v<=10000000 and v==floorf(v)

static func valid(v: Variant)->bool:
 if not v is Dictionary or (v.get("schema",0)!=1 and v.get("schema",0)!=2):
  return false
 if v.has("supplies") and not Supply.valid(v.supplies):return false
 if v.has("lastTown") and (not whole(v.lastTown) or int(v.lastTown)>6):return false
 for key in ["gold","iron","xp","shard","crest"]:
  if not whole(v.get(key,-1 if key in ["gold","iron","xp"] else 0)):
   return false
 if not v.get("owned") is Array or not v.get("equipped") is Dictionary or not v.get("clears") is Dictionary or not v.get("cargo") is Dictionary:
  return false
 var seen: Dictionary={}
 for item in v.owned:
  if not item is String or not ITEMS.has(item) or seen.has(item):
   return false
  seen[item]=true
 for slot in v.equipped:
  var key: Variant=v.equipped[slot]
  if not seen.has(key) or ITEMS[key].slot!=slot:
   return false
 for route in v.clears:
  if not ROUTES.has(route) or not whole(v.clears[route]):
   return false
 for item in v.cargo:
  if not CARGO.has(item) or not whole(v.cargo[item]):
   return false
 var fragments:Variant=v.get("fragments",{})
 if not fragments is Dictionary:return false
 for id in fragments:
  if not Journal.FRAGMENTS.has(id) or not (fragments[id] is bool) or not fragments[id]:
   return false
 var claimed:Variant=v.get("claimed",{})
 if not claimed is Dictionary: return false
 for id in claimed:
  if Jobs.by_id(id).is_empty() or not (claimed[id] is bool) or not claimed[id]:
   return false
 for k in ["forge","pity"]:
  var box: Variant=v.get(k,{})
  if not box is Dictionary:return false
  for slot in box:
   if slot not in ["weapon","coat"] or not whole(box[slot]) or (k=="forge" and box[slot]>10):
    return false
 return true

func commit(next: Dictionary)->bool:
 if blocked or not valid(next) or int(next.schema)!=2:
  return false
 if not path.is_empty():
  var folder:=path.get_base_dir()
  if DirAccess.make_dir_recursive_absolute(folder)!=OK:
   return false
  var temp:=path+".tmp"
  var file:=FileAccess.open(temp,FileAccess.WRITE)
  if file==null:
   return false
  file.store_string(JSON.stringify(next))
  file.flush()
  var err:=file.get_error()
  file.close()
  if err!=OK or DirAccess.rename_absolute(temp,path)!=OK:
   return false
 state=next
 return true

func level()->int:
 return level_for(int(state.xp))

static func level_for(xp:int)->int:
 for lv in range(50,0,-1):
  if xp>=Catalog.xp_floor(lv):
   return lv
 return 1

func cleared(route: String)->bool:
 return int(state.clears.get(route,0))>0

func eligible(route: String)->bool:
 if blocked or not ROUTES.has(route):
  return false
 var spec: Dictionary=ROUTES[route]
 var req: String=spec.get("requires","" if route=="warehouse" else "warehouse")
 return level()>=int(spec.level) and (req.is_empty() or cleared(req))

func job_status(key:String)->String:
 var job:=Jobs.by_id(key)
 if job.is_empty():return "missing"
 if state.get("claimed",{}).has(key):return "claimed"
 return "ready" if cleared(job.route) else "open"

func claim_job(key:String)->String:
 var job:=Jobs.by_id(key)
 if job.is_empty() or job_status(key)!="ready":
  return "这份委托还不能交付"
 var next:=state.duplicate(true)
 if not next.has("claimed"): next.claimed={}
 next.claimed[key]=true
 next.gold+=int(job.gold)
 next.iron+=int(job.iron)
 return "获得 %d 金币、%d 精铁"%[job.gold,job.iron] if commit(next) else "保存失败，委托仍可交付"

func available_stock()->Array:
 var stock: Array=STOCK.duplicate()
 var latest:=0
 for row in Catalog.SHOP_TIERS:
  if row[5]<=level():
   latest=row[5]
 if latest==0:
  return stock
 stock=["dock_spear","watch_coat","dock_boots","brass_ring"]
 for row in Catalog.SHOP_TIERS:
  if row[5]==latest:
   stock.append(row[0])
 return stock

func available_recipes(page: int=-1)->Array:
 var out: Array=["heron_spear"]
 if level()>=50:
  var tab0: Array=["crosswind_spear","rift_cuirass","rift_ring","rift_belt","moon_spear"]
  var tab1: Array=["bulwark_coat","bulwark_ring","bulwark_belt"]
  return tab0+tab1 if page==-1 else (tab0 if page==0 else tab1)
 for key in Catalog.UNLOCK_RECIPE:
  if cleared(Catalog.UNLOCK_RECIPE[key]) and level()>=ITEMS[key].level:
   out.append(key)
 return out

func skill_allowed(key: String)->bool:
 return level()>=int(SKILL_LEVELS.get(key,99))

func buy(key: String)->String:
 if not available_stock().has(key) and not available_recipes().has(key):
  return "这件装备不出售"
 if state.owned.has(key):
  return equip(key)
 var item: Dictionary=ITEMS[key]
 if not can_wear(key): return "职业或等级不符合穿戴条件"
 var needed:=int(item.get("iron",0))
 var shard:=int(item.get("shard",0))
 var crest:=int(item.get("crest",0))
 if int(state.shard)<shard or int(state.crest)<crest:
  return "兑换材料不足"
 if int(state.gold)<int(item.price):
  return "金币不足"
 if int(state.iron)<needed:
  return "精铁不足"
 var next:=state.duplicate(true)
 next.gold=int(next.gold)-int(item.price)
 next.iron=int(next.iron)-needed
 next.shard=int(next.shard)-shard
 next.crest=int(next.crest)-crest
 next.owned.append(key)
 next.equipped[item.slot]=key
 return "已装备：%s"%item.name if commit(next) else "保存失败，交易未完成"

static func item_category(key: String)->String:
 if not ITEMS.has(key):
  return ""
 var slot: String=ITEMS[key].slot
 if slot=="weapon":return str(ITEMS[key].get("weapon_type","长枪"))
 if slot in ARMOR_SLOTS:return str(ITEMS[key].get("armor_type",ARMOR_OVERRIDES.get(key,"轻甲")))
 return SLOT_NAMES[SLOTS.find(slot)]

func can_wear(key:String)->bool:
 if not ITEMS.has(key):return false
 var item:Dictionary=ITEMS[key]
 return level()>=int(item.get("level",1)) and (item.slot!="weapon" or CLASS_RULE.weapons.has(item_category(key)))

func equip(key: String)->String:
 if not state.owned.has(key) or not can_wear(key):
  return "这件装备目前无法穿戴"
 var next:=state.duplicate(true)
 next.equipped[ITEMS[key].slot]=key
 return "已装备：%s"%ITEMS[key].name if commit(next) else "保存失败，装备未更换"

func stat(key: String)->int:
 return stat_for(key,state.equipped)

func stat_for(key:String,loadout:Dictionary)->int:
 var total:=0
 for id in loadout.values():
  total+=int(ITEMS[id].get(key,0))
  if key=="guard" and ITEMS[id].slot=="coat" and item_category(id)==CLASS_RULE.mastery:
   total+=1
 if key=="hp" and int(ITEMS.get(loadout.get("coat"),{}).get("level",1))==50:
  total+=int(state.forge.get("coat",0))*7
 if key=="guard" and sets_for(loadout,"bulwark")>=2:
  total+=3
 if key=="atk" and int(ITEMS.get(loadout.get("weapon"),{}).get("level",1))==50:
  total+=int(state.forge.get("weapon",0))*2
 return total

func set_pieces(group: String="rift")->int:
 return sets_for(state.equipped,group)

static func sets_for(loadout:Dictionary,group:String)->int:
 return loadout.values().filter(func(key):return ITEMS[key].get("set","")==group).size()

func compare_gear(key:String)->Dictionary:
 if not ITEMS.has(key):return {}
 var slot:String=ITEMS[key].slot
 var preview:Dictionary=state.equipped.duplicate()
 preview[slot]=key
 return {"equipped":state.equipped.get(slot,""),"attack":roundi(4.5*float(stat_for("atk",preview))-4.5*float(stat("atk"))),
  "hp":stat_for("hp",preview)-stat("hp"),"guard":stat_for("guard",preview)-stat("guard"),
  "rift_before":set_pieces("rift"),"rift":sets_for(preview,"rift"),
  "bulwark_before":set_pieces("bulwark"),"bulwark":sets_for(preview,"bulwark")}

func improve(slot: String,roll: int=-1)->String:
 if level()<50 or slot not in ["weapon","coat"] or not state.equipped.has(slot) or int(ITEMS[state.equipped[slot]].get("level",1))!=50:
  return "强化需要已装备的 50 级武器或上衣"
 var grade:=int(state.forge.get(slot,0))
 if grade>=10:
  return "已强化至上限"
 var fee:=65+grade*22
 if state.gold<fee or state.iron<1:
  return "需要 %d 金币和 1 精铁"%fee
 var pity:=int(state.pity.get(slot,0))
 var draw:=randi_range(0,99) if roll<0 else roll
 var next:=state.duplicate(true)
 next.gold=int(next.gold)-fee
 next.iron=int(next.iron)-1
 var success:=grade<6 or pity>=2 or draw<55+20*pity
 next.forge[slot]=grade+1 if success else grade
 next.pity[slot]=0 if success else pity+1
 if not commit(next):
  return "保存失败，强化未扣除材料"
 return "强化成功：+%d"%(grade+1) if success else "本次未成功，原等级保留，保底进度增加"

static func encounter(route: String,index: int,_art: int,variant: int=3)->Array:
 return Catalog.encounter(ROUTES[route],index,variant)

static func threat_scale(route: String)->float:
 if route=="salvage":return .36
 return Catalog.scale(ROUTES[route])

static func incoming_scale(route: String)->float:
 if route.is_empty():return 1.0
 var lv:=int(ROUTES[route].level)
 return .66 if lv<=3 else (1.25 if route=="ordeal" else minf(1.10,.75+lv*.007))

func complete(route: String,seed_value: int,bag: Array,detour:=false,captures:=0,difficulty:=0)->Dictionary:
 if not eligible(route):
  return {}
 var spec: Dictionary=ROUTES[route]
 var first:=not cleared(route)
 # XP repeats earn a smaller payout until the main route's level gate is reached.
 var repeat_rate:=.15 if level()<int(spec.get("goal",0)) else .45
 var gold:=int(spec.gold) if first else roundi(float(spec.gold)*repeat_rate)
 var iron:=int(spec.iron) if first else mini(2,int(spec.iron))
 if first and route=="citadel":
  gold+=230 # One-time transition credit for both level-50 blue pieces.
 if detour:
  gold+=35
  iron+=2
 var recovered:=clampi(captures,0,5) if route=="supply" else 0
 gold+=recovered*34
 var tier_index:=clampi(difficulty,0,2)
 var rank:=Catalog.tier(tier_index)
 var xp:=clampi(roundi(float(spec.xp)*float(rank.xp)),0,maxi(0,Catalog.xp_floor(50)-int(state.xp)))
 var before_level:=level()
 var next:=state.duplicate(true)
 var dropped:=""
 if route=="watergate" and first:
  dropped="warden_clasp"
 elif route=="wolf_den" and first:
  dropped="trapper_band"
 elif route=="abyss" and posmod(seed_value,[14,10,7][tier_index])==0 and not next.owned.has("moon_spear"):
  dropped="moon_spear"
 elif route=="rift" and posmod(seed_value,[6,4,3][tier_index])==0 and not next.owned.has("rift_ring"):
  dropped="rift_ring"
 elif route!="salvage" and posmod(seed_value,[8,6,4][tier_index])==0 and not next.owned.has("brass_ring"):
  dropped="brass_ring"
 if dropped!="" and not next.owned.has(dropped):
  next.owned.append(dropped)
 var fragment_recovered:Array[String]=[]
 var cargo_count:=0
 var fragments:Dictionary=next.get("fragments",{})
 for entry in bag:
  var key:String=entry.get("key","")
  if CARGO.has(key):
   next.cargo[key]=int(next.cargo.get(key,0))+1
   cargo_count+=1
  var fragment:String=entry.get("fragment","")
  if fragment==route and Journal.FRAGMENTS.has(fragment) and not fragments.has(fragment):
   fragments[fragment]=true
   fragment_recovered.append(fragment)
 next["fragments"]=fragments
 var shards:=7 if route=="abyss" else (10 if route=="ordeal" else 0)
 var crests:=6 if route=="rift" else (4 if route=="ordeal" else 0)
 next.shard=int(next.shard)+shards
 next.crest=int(next.crest)+crests
 next.gold=int(next.gold)+gold
 next.iron=int(next.iron)+iron
 next.xp=int(next.xp)+xp
 next.clears[route]=int(next.clears.get(route,0))+1
 if not commit(next):
  return {}
 var after_level:=level()
 var skills:Array[String]=[]
 for key in SKILL_LEVELS:
  if before_level<int(SKILL_LEVELS[key]) and after_level>=int(SKILL_LEVELS[key]):
   skills.append(key)
 return {"gold":gold,"iron":iron,"xp":xp,"difficulty":tier_index,"drop":dropped,"cargo":cargo_count,"fragments":fragment_recovered,"shard":shards,"crest":crests,"captures":recovered,"skills":skills}

func sell_cargo()->int:
 var gross:=0
 var next:=state.duplicate(true)
 for key in state.cargo:
  gross+=int(CARGO[key].price)*int(state.cargo[key])
 if gross==0:
  return 0
 next.gold=int(next.gold)+gross
 next.cargo={}
 return gross if commit(next) else -1

func reclaim_iron()->String:
 var n:=int(state.cargo.get("plate",0))
 if n<=0:return "尚未带回精铁锭"
 var next:=state.duplicate(true)
 next.iron+=n*2
 next.cargo.erase("plate")
 return "拆得 %d 份精铁"%(n*2) if commit(next) else "保存失败，精铁锭已保留"

static func bag_place(bag: Array,key: String)->bool:
 if not CARGO.has(key):
  return false
 var dims: Vector2i=CARGO[key].size
 for y in range(BAG.y-dims.y+1):
  for x in range(BAG.x-dims.x+1):
   var box:=Rect2i(Vector2i(x,y),dims)
   if not bag.any(func(e):return e.rect.intersects(box)):
    bag.append({"key":key,"rect":box})
    return true
 return false
