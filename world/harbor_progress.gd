extends RefCounted
## Persistent economy for the adventure. Combat receives a snapshot of equipped stats.
const Supply=preload("res://world/supply_catalog.gd")
const Jobs=preload("res://world/commission_book.gd")
const Journal=preload("res://world/routes_journal.gd")
const Catalog=preload("res://world/adventure_catalog.gd")
const Armory=preload("res://world/gear_catalog.gd")
const CharacterStats=preload("res://world/character_stats.gd")
const SAVE_PATH := "user://saves/harbor_profile_v2.json"
const PREVIOUS_SAVE_PATH := "user://saves/harbor_profile_v1.json"
const SLOTS := ["weapon","coat","trousers","shoulder","belt","boots","bracelet","necklace","ring"]
const SLOT_NAMES := ["武器","上衣","下装","头肩","腰带","鞋","手镯","项链","戒指"]
const WEAPONS := ["长枪","战戟","太刀","巨剑","拳套","法杖"]
const ARMORS := ["布甲","皮甲","轻甲","重甲","板甲"]
const Enhance=preload("res://world/enhancement.gd")
# Stable class IDs are also used by save filenames. Equipment policy lives here;
# labels are derived from the gear catalog rather than maintained separately.
const CLASS_EQUIPMENT := {
 0:{"id":"red_plume","weapon":"spear","armor":"light"},
 1:{"id":"iron_ridge","weapon":"greatsword","armor":"heavy"}
}
var class_id:=0

static func equipment_rule(career:int)->Dictionary:
 return CLASS_EQUIPMENT.get(career,CLASS_EQUIPMENT[0])

func class_rule()->Dictionary:
 var rule:=equipment_rule(class_id)
 return {"id":rule.id,"weapons":[Armory.weapon_label(rule.weapon)],"mastery":Armory.armor_label(rule.armor)}

func weapon_key()->String:
 return equipment_rule(class_id).weapon

static func class_gear_key(career:int,band:int,rank:int,slot:String,variant:int=0)->String:
 var rule:=equipment_rule(career)
 var kind:String=rule.weapon if slot=="weapon" else (rule.armor if slot in ARMOR_SLOTS else "accessory")
 var candidate:=Armory.key(band,rank,slot,kind,variant)
 return candidate if ITEMS.has(candidate) else Armory.key(band,rank,slot,kind)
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
const CollectibleCatalog=preload("res://world/collectible_catalog.gd")
const BASE_CARGO := {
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
 "astrolabe":{"name":"星渡仪","price":438,"size":Vector2i(2,2),"rarity":5},
 "copper_token":{"name":"旧铸铜牌","price":22,"size":Vector2i(1,1),"rarity":1},
 "tinned_cup":{"name":"锡皮行杯","price":22,"size":Vector2i(1,1),"rarity":1},
 "dock_rope":{"name":"浸蜡缆绳","price":18,"size":Vector2i(1,1),"rarity":1},
 "canvas_roll":{"name":"粗麻布卷","price":18,"size":Vector2i(1,1),"rarity":1},
 "trade_compass":{"name":"商路罗针","price":68,"size":Vector2i(2,1),"rarity":1},
 "oracle_slate":{"name":"残纹石板","price":83,"size":Vector2i(1,2),"rarity":2},
 "porcelain_vase":{"name":"蓝釉高瓶","price":144,"size":Vector2i(1,2),"rarity":2},
 "ivory_idol":{"name":"象牙小圣像","price":144,"size":Vector2i(1,2),"rarity":2},
 "jade_pendant":{"name":"盘龙玉坠","price":316,"size":Vector2i(1,1),"rarity":4},
 "silver_moon":{"name":"银月坠","price":316,"size":Vector2i(1,1),"rarity":4},
 "ruby_necklace":{"name":"绯红金链","price":316,"size":Vector2i(1,1),"rarity":4},
 "sunken_diadem":{"name":"沉湾银冕","price":316,"size":Vector2i(1,1),"rarity":4}
}
const BASE_CARGO_NOTES := {
 "seal":"印面上还能看出旧王的徽记。",
 "silver":"藏在夹层里的银币已经发黑。",
 "relic":"炉沿的金箔剥落了一角。",
 "stone":"底部刻着港务所的验讫号。",
 "thread":"粗线蜡封，是修补帆布的旧料。",
 "plate":"商栈用来交割的整块精铁。",
 "compass":"外壳已经磨花，里面的针还能转。",
 "mandate":"背面留着西岸关口的旧火漆。",
 "chalice":"杯底刻着斐恩家族的名字。",
 "truce":"铸印上仍能辨认两方的纹章。",
 "opal":"从旧王冠上脱落的坠饰。",
 "astrolabe":"刻度仍然清晰，黄铜盘转动顺畅。",
 "copper_token":"铜面还留着渡船行的字号。",
 "tinned_cup":"杯柄被磨得发亮，还带着一处旧补痕。",
 "dock_rope":"缆芯还没泡烂，剪掉磨损的一截就能再用。",
 "canvas_roll":"卷心还干着，够补两处破帆。",
 "trade_compass":"商人用它校对沿岸旧图，盒盖上留着几道刻痕。",
 "oracle_slate":"断口露出一道浅纹，像是窑匠用来对模的记号。",
 "porcelain_vase":"瓶底粘着旧船单的一角，釉面却没有裂。",
 "ivory_idol":"有人用布把它裹了两层，底座仍沾着蜡。",
 "jade_pendant":"玉坠背面的细孔还穿着一小截断绳。",
 "silver_moon":"月牙内侧镶着一圈小石，只有扣环换过。",
 "ruby_necklace":"颈链上的红石颜色深浅不一，最中间那颗最干净。",
 "sunken_diadem":"冕缘留着盐斑，底下还能看见原来的锤纹。"
}
const RESOURCE_NOTES := {
 "coin":"港口与各地商人通用的钱币。",
 "material":"铁匠打造和强化装备时用的材料。",
 "ticket":"在当地入口开启深渊挑战。",
 "shard":"可在终局锻造处兑换长夜之誓。",
 "crest":"可在终局锻造处兑换异界装备。"
}
const OPEN_CACHE:=[["stone",18],["thread",16],["plate",21],["compass",16],["mandate",12],["silver",7],["seal",6],["relic",4]]
const CLOSED_CACHE:=[["plate",9],["compass",10],["mandate",14],["silver",16],["seal",16],["relic",14],["chalice",12],["truce",5],["opal",3],["astrolabe",1]]

# Existing alternate art remains recognizable in saves and in rollover.
const LEGACY_CARGO_FAMILIES:={
 "stone":["copper_token","tinned_cup"],
 "thread":["dock_rope","canvas_roll"],
 "compass":["trade_compass"],
 "mandate":["oracle_slate"],
 "chalice":["porcelain_vase","ivory_idol"],
 "opal":["jade_pendant","silver_moon","ruby_necklace","sunken_diadem"]
}

static var cargo_registry:Dictionary=CollectibleCatalog.indexed(BASE_CARGO,BASE_CARGO_NOTES,LEGACY_CARGO_FAMILIES)
static var CARGO:Dictionary=cargo_registry.items
static var CARGO_NOTES:Dictionary=cargo_registry.notes
static var CARGO_FAMILIES:Dictionary=cargo_registry.families

static func cargo_variant(base:String,seed_value:int,room_index:int,chest_index:int,region:=0)->String:
 return CollectibleCatalog.variant(base,seed_value,room_index,chest_index,region,cargo_registry,LEGACY_CARGO_FAMILIES)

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

const Materials = preload("res://world/forge_materials.gd")

const BAG := Vector2i(7,8)
const SKILL_LEVELS := {"attack":1,"jump":1,"dodge":1,"launch":1,"lift":5,"rush":10,"chase":15,"skill":15,"eddy":20,"ult":25,"break":30}
static var LEGACY_ITEMS:Dictionary=Catalog.item_book(BASE_ITEMS)
static var ITEMS: Dictionary=build_items()
static func build_items()->Dictionary:
 var out:=LEGACY_ITEMS.duplicate(true)
 out.merge(Armory.build())
 for id in out:
  var item:Dictionary=out[id]
  Armory.apply_slot_stats(item,str(item.get("armor_type",ARMOR_OVERRIDES.get(id,"轻甲"))))
 return out
static var ROUTES: Dictionary=Catalog.route_book(BASE_ROUTES)
var state: Dictionary
const VAULT_CAPACITY:=120
var path: String
var blocked:=false

func _init(save_path:=SAVE_PATH,legacy_path: String=PREVIOUS_SAVE_PATH,chosen_class:int=0)->void:
 class_id=chosen_class
 path=save_path
 if path!=SAVE_PATH and legacy_path==PREVIOUS_SAVE_PATH: legacy_path=""
 state={"schema":2,"xpCurve":2,"gold":110,"iron":0,"xp":0,"owned":[],"gearCopies":{},"materials":{},"equipped":{},"clears":{},"bestRank":{},"commissionKills":{},"cargo":{},"shard":0,"crest":0,"forge":{},"pity":{},"claimed":{},"fragments":{},"vault":{"gear":[],"cargo":{}}}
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
 for optional in ["shard","crest","forge","pity","claimed","fragments","vault","gearCopies","materials","bestRank","commissionKills"]:
  if not restored.has(optional):
   restored[optional]=state[optional]
 for k in ["gold","iron","xp","shard","crest"]:
  restored[k]=int(restored[k])
 for k in ["clears","cargo","forge","pity","gearCopies","materials","bestRank","commissionKills"]:
  for id in restored[k]:
   restored[k][id]=int(restored[k][id])
 for id in restored.vault.cargo:
  restored.vault.cargo[id]=int(restored.vault.cargo[id])
 if int(restored.get("xpCurve",0))!=2:
  var legacy_xp:=int(restored.xp)*(Catalog.XP_SCALE if int(restored.schema)==1 else 1)
  restored.xp=Catalog.upgrade_legacy_xp(legacy_xp)
  restored.schema=2
  restored["xpCurve"]=2
  if not commit(restored):
   blocked=true
   state=restored # The original file stays intact if migration cannot write.
   return
 restored.schema=2
 restored["xpCurve"]=2
 state=restored

static func whole(v: Variant)->bool:
 return (v is float or v is int) and v>=0 and v<=10000000 and v==floorf(v)

static func valid(v: Variant)->bool:
 if not v is Dictionary or (v.get("schema",0)!=1 and v.get("schema",0)!=2):
  return false
 if v.has("xpCurve") and v.xpCurve!=2:return false
 var materials:Variant=v.get("materials",{})
 if not materials is Dictionary:return false
 for id in materials:
  if not Materials.BOOK.has(id) or not whole(materials[id]):return false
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
 var copies:Variant=v.get("gearCopies",{})
 if not copies is Dictionary:return false
 for key in copies:
  if not seen.has(key) or not whole(copies[key]) or int(copies[key])<1 or int(copies[key])>=10000000:return false
 for slot in v.equipped:
  var key: Variant=v.equipped[slot]
  if not seen.has(key) or ITEMS[key].slot!=slot:
   return false
 var vault:Variant=v.get("vault",{"gear":[],"cargo":{}})
 if not vault is Dictionary or not vault.get("gear") is Array or not vault.get("cargo") is Dictionary:return false
 if vault.gear.size()+vault.cargo.size()>VAULT_CAPACITY:return false
 var stored:={}
 for item in vault.gear:
  if not item is String or not seen.has(item):return false
  stored[item]=int(stored.get(item,0))+1
  var reserved:=int(v.equipped.values().has(item))
  if int(stored[item])+reserved>1+int(copies.get(item,0)):return false
 for key in vault.cargo:
  if not key is String or not valid_cargo_key(key) or not whole(vault.cargo[key]) or int(vault.cargo[key])<1:return false
 for route in v.clears:
  if not ROUTES.has(route) or not whole(v.clears[route]):
   return false
 var ranks:Variant=v.get("bestRank",{})
 if not ranks is Dictionary:return false
 for route in ranks:
  if not ROUTES.has(route) or int(v.clears.get(route,0))<1 or not whole(ranks[route]) or int(ranks[route])>2:return false
 for item in v.cargo:
  if not valid_cargo_key(item) or not whole(v.cargo[item]):
   return false
 var tickets:Variant=v.get("abyssTickets",{})
 if not tickets is Dictionary:return false
 for region in tickets:
  if not region is String or not region.is_valid_int() or str(int(region))!=region or int(region)<0 or int(region)>=Catalog.REGIONAL_DROPS.size() or not whole(tickets[region]) or int(tickets[region])>9:
   return false
 var nonce:Variant=v.get("abyssNonce",0)
 if not whole(nonce):return false
 if v.has("abyssEntry"):
  var entry:Variant=v.abyssEntry
  if not entry is Dictionary:return false
  var seed_value:Variant=entry.get("seed",-1)
  if not (seed_value is int or seed_value is float) or seed_value<0 or seed_value>1000000000 or seed_value!=floorf(float(seed_value)):
   return false
  if not abyss_route_supported(str(entry.get("route",""))) or not whole(entry.get("rank",-1)) or int(entry.rank)>2 or not whole(entry.get("nonce",-1)) or int(entry.nonce)!=int(nonce) or int(nonce)<1:
   return false
 var fragments:Variant=v.get("fragments",{})
 if not fragments is Dictionary:return false
 for id in fragments:
  if not Journal.FRAGMENTS.has(id) or not (fragments[id] is bool) or not fragments[id]:
   return false
 var kill_counts:Variant=v.get("commissionKills",{})
 if not kill_counts is Dictionary:return false
 for id in kill_counts:
  var job:=Jobs.by_id(id)
  if job.get("kind","")!="kills" or not whole(kill_counts[id]) or int(kill_counts[id])>int(job.count):return false
 var feats:Variant=v.get("commissionFeats",{})
 if not feats is Dictionary:return false
 for id in feats:
  var job:=Jobs.by_id(id)
  if job.get("kind","")!="feat" or not whole(feats[id]) or int(feats[id])>int(job.count):return false
 var claimed:Variant=v.get("claimed",{})
 if not claimed is Dictionary: return false
 for id in claimed:
  if Jobs.by_id(id).is_empty() or not (claimed[id] is bool) or not claimed[id]:
   return false
 var chosen:Variant=v.get("commissionRewards",{})
 if not chosen is Dictionary:return false
 for id in chosen:
  if not claimed.has(id) or not chosen[id] is String:return false
  var job:=Jobs.by_id(id)
  # Prior characters may already have claimed a light-armor reward. Keep the
  # historical item ID valid while new claims are checked for the active class.
  var history:Array=job.get("reward_choices",[]).duplicate()
  for career in CLASS_EQUIPMENT:
   history.append_array(reward_choices_for(job,career))
  if chosen[id] not in history:return false
 for k in ["forge","pity"]:
  var box: Variant=v.get(k,{})
  if not box is Dictionary:return false
  for slot in box:
   if slot not in ["weapon","coat"] or not whole(box[slot]) or (k=="forge" and box[slot]>10):
    return false
 var amps:Variant=v.get("enhancements",{})
 if not amps is Dictionary:return false
 for slot in amps:
  if slot not in SLOTS or not Enhance.valid_grade(amps[slot]):return false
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
 return level()>=int(spec.level) and (req.is_empty() or cleared(req)) and job_unlocked(str(spec.get("requiresJob","")))

func job_unlocked(prerequisite:String)->bool:
 return prerequisite.is_empty() or state.get("claimed",{}).has(prerequisite)

func job_status(key:String)->String:
 var job:=Jobs.by_id(key)
 if job.is_empty():return "missing"
 if state.get("claimed",{}).has(key):return "claimed"
 if not job_unlocked(str(job.get("requires",""))):return "locked"
 return "ready" if job_done(job) else "open"

func job_done(job:Dictionary)->bool:
 match job.get("kind","clear"):
  "fragment":return state.get("fragments",{}).has(job.route)
  "rank":return int(state.get("bestRank",{}).get(job.route,-1))>=1
  "materials":return can_pay(job.materials)
  "feat":return int(state.get("commissionFeats",{}).get(job.id,0))>=int(job.count)
  "lore":return job.lore.all(func(route):return state.get("fragments",{}).has(route))
  "kills":return int(state.get("commissionKills",{}).get(job.id,0))>=int(job.count)
  _:return cleared(job.route)

func job_progress(job:Dictionary)->String:
 var claimed:bool=state.get("claimed",{}).has(job.id)
 match job.get("kind","clear"):
  "materials":
   var labels:Array[String]=[]
   for id in job.materials:
    var need:int=job.materials[id]
    labels.append("%s %d/%d"%[Materials.label(id),need if claimed else mini(need,material_amount(id)),need])
   return "  ·  ".join(labels)
  "feat":return "%d / %d"%[int(state.get("commissionFeats",{}).get(job.id,0)),job.count]
  "lore":return "%d / %d"%[job.lore.filter(func(route):return state.get("fragments",{}).has(route)).size(),job.lore.size()]
  "kills":return "%d / %d"%[int(state.get("commissionKills",{}).get(job.id,0)),job.count]
  _:return "1 / 1" if claimed or job_done(job) else "0 / 1"

static func job_goal(job:Dictionary)->String:
 var place:String=str(ROUTES.get(job.get("route",""),{}).get("name",""))
 match job.get("kind","clear"):
  "fragment":return "从%s带出手记残页"%place
  "rank":return "通关%s · 冒险级或以上"%place
  "kills":return ("在%s"%place if not place.is_empty() else "")+"击败 %d %s%s，通关后计入"%[job.count,"只" if job.enemy=="forest_hound" else "名",job.enemy_label]
  "materials":return "交付 "+"、".join(Materials.names(job.materials))
  "lore":
   var names:Array[String]=[]
   for route in job.lore:names.append(str(ROUTES[route].name))
   return "带出"+"、".join(names)+"各一份残页"
  "feat":return str(job.task)
  _:return str(job.get("task","通关"+place))

# Generated rewards use the authored item as a template for level, slot,
# rarity and variant. Named rewards and accessories retain their identity.
static func reward_item_for(key:String,career:int)->String:
 var item:Dictionary=ITEMS.get(key,{})
 if not key.begins_with("armory_") or item.is_empty():return key
 var slot:String=item.slot
 if slot!="weapon" and slot not in ARMOR_SLOTS:return key
 return class_gear_key(career,int(item.band),int(item.rarity),slot,int(key.get_slice("_",5)))

static func reward_choices_for(job:Dictionary,career:int)->Array:
 return job.get("reward_choices",[]).map(func(key):return reward_item_for(str(key),career))

func commission_job(key:String)->Dictionary:
 var job:=Jobs.by_id(key)
 if not job.has("reward_choices") and not job.has("reward_gear"):return job
 var resolved:=job.duplicate()
 if job.has("reward_choices"):resolved.reward_choices=reward_choices_for(job,class_id)
 if job.has("reward_gear"):resolved.reward_gear=reward_item_for(str(job.reward_gear),class_id)
 return resolved

func claim_job(key:String,choice:String="")->String:
 var job:=commission_job(key)
 if job.is_empty() or job_status(key)!="ready":
  return "这份委托还不能交付"
 var choices:Array=job.get("reward_choices",[])
 if not choices.is_empty() and not choices.has(choice):return "请选择一件委托装备"
 if choices.is_empty() and not choice.is_empty():return "这份委托没有自选装备"
 var reward:String=choice if not choices.is_empty() else str(job.get("reward_gear",""))
 if not reward.is_empty() and not ITEMS.has(reward):return "这件装备暂不可领取"
 var next:=state.duplicate(true)
 if not next.has("claimed"): next.claimed={}
 for id in job.get("materials",{}):add_material(next,id,-int(job.materials[id]))
 next.claimed[key]=true
 next.gold+=int(job.gold)
 next.iron+=int(job.iron)
 if not choices.is_empty():
  next["commissionRewards"]=next.get("commissionRewards",{})
  next.commissionRewards[key]=choice
 if not reward.is_empty():
  if next.owned.has(reward):
   next["gearCopies"]=next.get("gearCopies",{})
   next.gearCopies[reward]=int(next.gearCopies.get(reward,0))+1
  else:next.owned.append(reward)
 if not commit(next):return "保存失败，委托仍可交付"
 if job.has("unlock_route"):
  var route:Dictionary=ROUTES[job.unlock_route]
  return "已开放："+str(route.name) if level()>=int(route.level) else "获得%s通行资格，%d 级可进入"%[route.name,route.level]
 if not reward.is_empty():return "获得 "+str(ITEMS[reward].name)+"，报酬已入账"
 return "获得 %d 金币、%d 精铁"%[job.gold,job.iron]

func apply_commission_kills(next:Dictionary,route:String,kills:Dictionary)->void:
 if kills.is_empty():return
 for job in Jobs.CHAINS:
  if job.kind!="kills" or job_status(job.id)!="open" or (job.has("route") and job.route!=route):continue
  var amount:=clampi(int(kills.get(job.enemy,0)),0,200)
  if amount<=0:continue
  next["commissionKills"]=next.get("commissionKills",{})
  next.commissionKills[job.id]=mini(int(job.count),int(next.commissionKills.get(job.id,0))+amount)

func apply_commission_feats(next:Dictionary,route:String,feats:Dictionary)->void:
 if feats.is_empty():return
 for job in Jobs.CHAINS:
  if job.kind!="feat" or job.route!=route or job_status(job.id)!="open":continue
  var amount:=clampi(int(feats.get(job.metric,0)),0,100)
  if amount<=0:continue
  next["commissionFeats"]=next.get("commissionFeats",{})
  next.commissionFeats[job.id]=mini(int(job.count),int(next.commissionFeats.get(job.id,0))+amount)

const STOCK_PAGE_SIZE:=6

func available_stock(page:int=-1)->Array:
 var stock:Array=STOCK.duplicate()
 var band:=Armory.band_for(level())
 if band>0:
  stock=["dock_spear","watch_coat","dock_boots","brass_ring"]
  for row in Catalog.SHOP_TIERS:
   if row[5]==Armory.LEVELS[band]:stock.append(row[0])
 for rank in [0,1]:
  for slot in SLOTS:
   stock.append(class_gear_key(class_id,band,rank,slot))
 stock=stock.filter(weapon_matches_class)
 if page<0:return stock
 var start:=posmod(page,ceili(stock.size()/float(STOCK_PAGE_SIZE)))*STOCK_PAGE_SIZE
 return stock.slice(start,start+STOCK_PAGE_SIZE)

func stock_page_count()->int:
 return ceili(available_stock().size()/float(STOCK_PAGE_SIZE))

const RECIPE_PAGE_SIZE:=6

func recipes_for(rank:int,variant:int=0)->Array:
 var out:Array=[]
 var band:=Armory.band_for(level())
 if rank==2 or (band==6 and rank in [4,5]):
  for slot in SLOTS:
   out.append(class_gear_key(class_id,band,rank,slot,variant))
 return out

func recipe_pages()->Array:
 var regional:Array=["heron_spear"]
 for key in Catalog.UNLOCK_RECIPE:
  if int(ITEMS[key].rarity)>=2 and cleared(Catalog.UNLOCK_RECIPE[key]) and level()>=ITEMS[key].level:
   regional.append(key)
 regional=regional.filter(weapon_matches_class)
 var pages:Array=[]
 for rank in ([2,4,5] if level()>=50 else [2]):
  for variant in (2 if rank>=4 else 1):
   var batch:=recipes_for(rank,variant)
   var tier:String={2:"紫装",4:"终局遗珍",5:"终局史诗"}[rank]
   if rank>=4:tier+=(" · 断潮" if variant==0 else " · 踏云")
   pages.append({"label":tier+" · 武器防具","keys":batch.slice(0,6)})
   pages.append({"label":tier+" · 首饰","keys":batch.slice(6,9)})
 if level()>=50:
  var exchange:Array=["crosswind_spear","rift_cuirass","rift_ring","rift_belt","moon_spear"]
  pages.append({"label":"终局兑换","keys":exchange.filter(weapon_matches_class)})
  pages.append({"label":"终局兑换 · 磐石","keys":["bulwark_coat","bulwark_ring","bulwark_belt"]})
 for i in range(0,regional.size(),RECIPE_PAGE_SIZE):
  pages.append({"label":"地区旧配方","keys":regional.slice(i,i+RECIPE_PAGE_SIZE)})
 return pages

func available_recipes(page:int=-1)->Array:
 var pages:=recipe_pages()
 if page>=0:return pages[clampi(page,0,pages.size()-1)]["keys"]
 var out:Array=[]
 for row in pages:out.append_array(row["keys"])
 return out

func recipe_page_count()->int:
 return recipe_pages().size()

func recipe_cost(key:String)->Dictionary:
 if not ITEMS.has(key) or int(ITEMS[key].rarity)<2:return {}
 return Materials.cost(ITEMS[key])

func material_amount(id:String)->int:
 if Materials.BOOK.has(id):return int(state.get("materials",{}).get(id,0))
 return int(state.get(id,0)) if Materials.LABELS.has(id) else 0

func can_pay(cost:Dictionary)->bool:
 for id in cost:
  if material_amount(id)<int(cost[id]):return false
 return not cost.is_empty()

static func add_material(next:Dictionary,id:String,amount:int)->void:
 if Materials.BOOK.has(id):
  next["materials"]=next.get("materials",{})
  next.materials[id]=int(next.materials.get(id,0))+amount
 elif Materials.LABELS.has(id):
  next[id]=int(next.get(id,0))+amount

func craft(key:String)->String:
 if not available_recipes().has(key) or not can_wear(key):return "这件装备的配方尚未开放"
 if state.owned.has(key):return equip(key)
 var cost:=recipe_cost(key)
 var missing:Dictionary={}
 for id in cost:
  if material_amount(id)<int(cost[id]):missing[id]=int(cost[id])-material_amount(id)
 if not missing.is_empty():return "材料不足，还缺 "+"、".join(Materials.names(missing))
 var next:=state.duplicate(true)
 for id in cost:add_material(next,id,-int(cost[id]))
 var item:Dictionary=ITEMS[key]
 next.owned.append(key)
 next.equipped[item.slot]=key
 return "已制作并穿戴：%s"%item.name if commit(next) else "保存失败，材料已保留"

func skill_allowed(key: String)->bool:
 return level()>=int(SKILL_LEVELS.get(key,99))

func stock_price(key:String)->int:
 return Materials.retail(ITEMS[key])

func buy(key: String)->String:
 if ITEMS.has(key) and not weapon_matches_class(key):return "职业或等级不符合穿戴条件"
 if not available_stock().has(key):
  return craft(key) if available_recipes().has(key) else "这件装备不出售"
 if state.owned.has(key):
  return equip(key)
 var item: Dictionary=ITEMS[key]
 if not can_wear(key): return "职业或等级不符合穿戴条件"
 var price:=stock_price(key)
 if int(state.gold)<price:return "金币不足"
 var next:=state.duplicate(true)
 next.gold=int(next.gold)-price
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

func weapon_matches_class(key:String)->bool:
 return ITEMS.has(key) and (ITEMS[key].slot!="weapon" or item_category(key)==Armory.weapon_label(weapon_key()))

func can_wear(key:String)->bool:
 if not ITEMS.has(key) or is_stored(key):return false
 var item:Dictionary=ITEMS[key]
 return level()>=int(item.get("level",1)) and weapon_matches_class(key)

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
  if key=="guard" and ITEMS[id].slot=="coat" and item_category(id)==class_rule().mastery:
   total+=1
 if key=="guard" and sets_for(loadout,"bulwark")>=2:
  total+=3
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

# Legacy forge fields remain compatible with fallback to the prior build.
func enhancement_level(slot:String)->int:
 return int(state.get("enhancements",{}).get(slot,state.forge.get(slot,0)))

func enhancement_quote(slot:String)->Dictionary:
 if slot not in SLOTS or not state.equipped.has(slot):return {}
 var item:String=state.equipped[slot]
 var grade:=enhancement_level(slot)
 var item_level:=int(ITEMS[item].get("level",1))
 var now:=Enhance.bonus(slot,item_level,grade)
 var next:=Enhance.bonus(slot,item_level,grade+1)
 return {"item":item,"level":grade,"fee":Enhance.fee(grade,slot),"chance":Enhance.chance(grade),
  "failed":Enhance.after_failure(grade),"bonus":now,"next_bonus":next}

func enhance_stats()->Dictionary:
 var total:={"attack":0.0,"four":0.0}
 for slot in state.equipped:
  var item:Dictionary=ITEMS[state.equipped[slot]]
  var add:=Enhance.bonus(slot,int(item.get("level",1)),enhancement_level(slot))
  total.attack+=add.attack
  total.four+=add.four
 return total

func improve(slot:String,roll:int=-1)->String:
 var q:=enhancement_quote(slot)
 if q.is_empty():return "请先穿戴这个部位的装备。"
 if state.gold<int(q.fee):return "金币不足，需要 %d 金币。"%q.fee
 var result_ok:bool=(randf() if roll<0 else clampf(float(roll)/100.0,0.0,.99))<float(q.chance)
 var next:=state.duplicate(true)
 next.gold=int(next.gold)-int(q.fee)
 var grade:int=int(q.level)+1 if result_ok else int(q.failed)
 next["enhancements"]=next.get("enhancements",{}).duplicate()
 next.enhancements[slot]=grade
 if not commit(next):return "保存失败，金币未扣除。"
 if result_ok:return "强化成功：+%d。"%grade
 return "强化失败，降至 +%d。装备完好。"%grade if grade<int(q.level) else "强化失败，保留 +%d。装备完好。"%grade

static func encounter(route: String,index: int,_art: int,variant: int=3)->Array:
 return Catalog.encounter(ROUTES[route],index,variant)

static func threat_scale(route: String)->float:
 if route=="salvage":return .36
 return Catalog.scale(ROUTES[route])

static func incoming_scale(route: String)->float:
 if route.is_empty():return 1.0
 var lv:=int(ROUTES[route].level)
 return .66 if lv<=3 else (1.25 if route=="ordeal" else minf(1.10,.75+lv*.007))

static func abyss_route_supported(route:String)->bool:
 return ROUTES.has(route) and route not in ["salvage","sluice_channel"] and int(ROUTES[route].get("region",0))<Catalog.REGIONAL_DROPS.size()

func abyss_tickets(region:int)->int:
 return int(state.get("abyssTickets",{}).get(str(region),0))

func abyss_available(route:String)->bool:
 return abyss_route_supported(route) and eligible(route) and abyss_tickets(int(ROUTES[route].get("region",0)))>0

static func abyss_ticket_price(region:int)->int:
 return roundi(1.5*(120+65*clampi(region,0,Catalog.REGIONAL_DROPS.size()-1)))

static func abyss_ticket_cost(region:int)->Dictionary:
 return {"gold":abyss_ticket_price(region),"iron":ceili(1.5*(2+clampi(region,0,Catalog.REGIONAL_DROPS.size()-1)))}

func buy_abyss_ticket(region:int)->String:
 if region<0 or region>=Catalog.REGIONAL_DROPS.size() or not ROUTES.keys().any(func(route):return abyss_route_supported(route) and int(ROUTES[route].get("region",0))==region and eligible(route)):
  return "这一区域的深渊尚未开放"
 if abyss_tickets(region)>=9:return "此地深渊挑战书已达 9 张"
 var cost:=abyss_ticket_cost(region)
 if not can_pay(cost):return "兑换需要 "+"、".join(Materials.names(cost))
 var next:=state.duplicate(true)
 var tickets:Dictionary=next.get("abyssTickets",{})
 tickets[str(region)]=abyss_tickets(region)+1
 next["abyssTickets"]=tickets
 for id in cost:add_material(next,id,-int(cost[id]))
 return "已兑换当地深渊挑战书" if commit(next) else "保存失败，未扣除材料"

func begin_abyss(route:String,seed_value:int,difficulty:int)->int:
 if not abyss_available(route) or seed_value<0 or seed_value>1000000000:
  return 0
 var region:=str(int(ROUTES[route].get("region",0)))
 var next:=state.duplicate(true)
 var nonce:=int(next.get("abyssNonce",0))+1
 next.abyssTickets[region]=int(next.abyssTickets[region])-1
 next["abyssNonce"]=nonce
 next["abyssEntry"]={"route":route,"seed":seed_value,"rank":clampi(difficulty,0,2),"nonce":nonce}
 return nonce if commit(next) else 0

static func abyss_loot_roll(route:String,seed_value:int)->int:
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value^int(route.hash())^2647113
 return rng.randi_range(0,99)

func complete(route: String,seed_value: int,bag: Array,_detour:=false,captures:=0,difficulty:=0,abyss_nonce:=0,kills:Dictionary={},feats:Dictionary={})->Dictionary:
 if not eligible(route):
  return {}
 var spec:Dictionary=ROUTES[route]
 var region:=int(spec.get("region",0))
 var tier_index:=clampi(difficulty,0,2)
 var reservation:Dictionary=state.get("abyssEntry",{})
 if abyss_nonce>0 and (int(reservation.get("nonce",0))!=abyss_nonce or reservation.get("route","")!=route or int(reservation.get("seed",-1))!=seed_value or int(reservation.get("rank",-1))!=tier_index):
  return {}
 var xp:=clear_xp(route,tier_index)
 var before_level:=level()
 var next:=state.duplicate(true)
 if abyss_nonce>0:next.erase("abyssEntry")
 var tickets:Dictionary=next.get("abyssTickets",{})
 var ticket_reward:=0
 var fragment_recovered:Array[String]=[]
 var fragments:Dictionary=next.get("fragments",{})
 var cargo_count:=0
 var loot_gear:Array[String]=[]
 var dropped:=""
 var abyss_item:=""
 var abyss_iron:=0
 var loot_iron:=0
 var shards:=0
 var crests:=0
 for entry in bag:
  var key:String=entry.get("key","")
  var kind:String=entry.get("kind","cargo")
  var amount:=clampi(int(entry.get("amount",0)),0,30)
  match kind:
   "gear":
    if ITEMS.has(key) and int(next.get("gearCopies",{}).get(key,0))<9999999:
     if next.owned.has(key):
      next["gearCopies"]=next.get("gearCopies",{})
      next.gearCopies[key]=int(next.gearCopies.get(key,0))+1
     else:next.owned.append(key)
     loot_gear.append(key)
     if abyss_nonce>0 and (bool(entry.get("from_abyss",false)) or key==Catalog.REGIONAL_DROPS[region]):
      abyss_item=key
     elif dropped.is_empty() or int(ITEMS[key].rarity)>int(ITEMS[dropped].rarity):
      dropped=key
   "material":
    if key=="iron":
     loot_iron+=amount
     if abyss_nonce>0 and entry.get("from_abyss",false):abyss_iron+=amount
    elif Materials.BOOK.has(key):add_material(next,key,amount)
   "ticket":
    if abyss_nonce==0 and abyss_route_supported(route) and abyss_tickets(region)<9 and ticket_reward==0:
     tickets[str(region)]=abyss_tickets(region)+1
     ticket_reward=1
   "shard":shards+=amount
   "crest":crests+=amount
   "cargo":
    if valid_cargo_key(key):
     next.cargo[key]=int(next.cargo.get(key,0))+1
     cargo_count+=1
  var fragment:String=entry.get("fragment","")
  if fragment==route and Journal.FRAGMENTS.has(fragment) and not fragments.has(fragment):
   fragments[fragment]=true
   fragment_recovered.append(fragment)
 next["fragments"]=fragments
 if not tickets.is_empty():next["abyssTickets"]=tickets
 next.shard=int(next.shard)+shards
 next.crest=int(next.crest)+crests
 next.iron=int(next.iron)+loot_iron
 next.xp=int(next.xp)+xp
 next.clears[route]=int(next.clears.get(route,0))+1
 next["bestRank"]=next.get("bestRank",{})
 next.bestRank[route]=maxi(tier_index,int(next.bestRank.get(route,0)))
 apply_commission_kills(next,route,kills)
 apply_commission_feats(next,route,feats)
 if not commit(next):
  return {}
 var after_level:=level()
 var skills:Array[String]=[]
 for key in SKILL_LEVELS:
  if before_level<int(SKILL_LEVELS[key]) and after_level>=int(SKILL_LEVELS[key]):
   skills.append(key)
 var abyss_reward:Dictionary={"item":abyss_item,"iron":abyss_iron} if abyss_nonce>0 else {}
 return {"gold":0,"iron":loot_iron,"xp":xp,"loot_gear":loot_gear,"difficulty":tier_index,"drop":dropped,"cargo":cargo_count,"fragments":fragment_recovered,"shard":shards,"crest":crests,"captures":clampi(captures,0,5) if route=="supply" else 0,"skills":skills,"abyss_reward":abyss_reward,"abyss_ticket":ticket_reward}

func vault_contents()->Dictionary:
 return state.get("vault",{"gear":[],"cargo":{}})

## One original copy is represented by owned; only surplus copies are stored
## separately so old save files retain their original inventory exactly.
func gear_amount(key:String)->int:
 return 1+int(state.get("gearCopies",{}).get(key,0)) if state.owned.has(key) else 0

func stored_gear_amount(key:String)->int:
 return vault_contents().gear.count(key)

func carried_gear_amount(key:String)->int:
 return gear_amount(key)-stored_gear_amount(key)

func sellable_gear_amount(key:String)->int:
 return maxi(0,carried_gear_amount(key)-int(state.equipped.values().has(key)))

func is_stored(key:String)->bool:
 return stored_gear_amount(key)>0 and carried_gear_amount(key)==0

func quick_sale()->Dictionary:
 var result:={}
 for key:String in state.owned:
  var available:=sellable_gear_amount(key)
  if available>0:result["gear:"+key]=available
 for key:String in state.cargo:
  var amount:=int(state.cargo[key])
  if amount>0:result["cargo:"+key]=amount
 return result

## Transfer a gear record or a whole collectible stack. Both sides are saved
## together. One gear copy moves at a time; worn copies stay in the loadout.
func move_vault(token:String,deposit:bool)->String:
 var next:=state.duplicate(true)
 next["vault"]=vault_contents().duplicate(true)
 var vault:Dictionary=next.vault
 var key:=token.get_slice(":",1)
 if token=="gear:"+key:
  if (deposit and sellable_gear_amount(key)<1) or (not deposit and stored_gear_amount(key)<1):return "这件装备不能转移"
  if deposit:vault.gear.append(key)
  else:vault.gear.erase(key)
 elif token=="cargo:"+key and valid_cargo_key(key):
  var source:Dictionary=next.cargo if deposit else vault.cargo
  var dest:Dictionary=vault.cargo if deposit else next.cargo
  var amount:=int(source.get(key,0))
  if amount<1:return "这组物品已移走"
  if not whole(int(dest.get(key,0))+amount):return "该物品数量已达上限"
  dest[key]=int(dest.get(key,0))+amount
  source.erase(key)
 else:return "请选择物品"
 if vault.gear.size()+vault.cargo.size()>VAULT_CAPACITY:return "仓库已满"
 return ("已存入仓库" if deposit else "已取回物品栏") if commit(next) else "保存失败，物品未移动"

func sell_cargo()->int:
 var selection:Dictionary={}
 for key in state.cargo:
  if int(state.cargo[key])>0:selection["cargo:"+key]=int(state.cargo[key])
 return sell_inventory(selection)

## Quote and commit the exact same set. A stale stack or worn item rejects the
## entire transaction, including any unrelated gear or collectible in the set.
func inventory_sale_quote(selection:Dictionary)->int:
 var gross:=0
 for token in selection:
  if not token is String or not whole(selection[token]) or int(selection[token])<1:return 0
  var key:String=token.get_slice(":",1)
  var amount:=int(selection[token])
  if token=="gear:"+key:
   if not ITEMS.has(key) or amount>sellable_gear_amount(key):return 0
   gross+=gear_sale_price(key)*amount
  elif token=="cargo:"+key:
   if not valid_cargo_key(key) or amount>int(state.cargo.get(key,0)):return 0
   gross+=int(cargo_info(key).price)*amount
  else:return 0
 return gross

func sell_inventory(selection:Dictionary)->int:
 var gross:=inventory_sale_quote(selection)
 if gross==0:return 0
 var next:=state.duplicate(true)
 for token in selection:
  var key:String=token.get_slice(":",1)
  if token.begins_with("gear:"):
   var remaining:=gear_amount(key)-int(selection[token])
   next["gearCopies"]=next.get("gearCopies",{})
   if remaining>1:next.gearCopies[key]=remaining-1
   else:
    next.gearCopies.erase(key)
    if remaining==0:next.owned.erase(key)
  else:
   next.cargo[key]=int(next.cargo[key])-int(selection[token])
   if next.cargo[key]<=0:next.cargo.erase(key)
 next.gold=int(next.gold)+gross
 return gross if commit(next) else -1

## Select loose carried copies only. Stored gear and the worn copy of a
## duplicate stay untouched, and collectible stacks are never candidates.
func quick_dismantle()->Dictionary:
 var selection:={}
 for key:String in state.owned:
  var amount:=sellable_gear_amount(key)
  if amount>0:selection[key]=amount
 return selection

func dismantle_quote(selection:Dictionary)->Dictionary:
 var yields:={}
 for key in selection:
  if not key is String or not ITEMS.has(key) or not whole(selection[key]):
   return {}
  var amount:=int(selection[key])
  if amount<1 or amount>sellable_gear_amount(key):return {}
  var piece:=Materials.salvage(ITEMS[key])
  for id in piece:yields[id]=int(yields.get(id,0))+int(piece[id])*amount
 return yields

func dismantle_inventory(selection:Dictionary)->String:
 var yields:=dismantle_quote(selection)
 if yields.is_empty():return "装备已变动，未分解"
 var next:=state.duplicate(true)
 next["gearCopies"]=next.get("gearCopies",{})
 for key in selection:
  var remaining:=gear_amount(key)-int(selection[key])
  if remaining>1:next.gearCopies[key]=remaining-1
  else:
   next.gearCopies.erase(key)
   if remaining==0:next.owned.erase(key)
 for id in yields:add_material(next,id,int(yields[id]))
 return "获得 "+"、".join(Materials.names(yields)) if commit(next) else "保存失败，装备已保留"

func dismantle_gear(key:String,amount:int=1)->String:
 if not ITEMS.has(key) or amount<1 or amount>sellable_gear_amount(key):
  return "这件装备已穿戴或存入仓库"
 return dismantle_inventory({key:amount})

func reclaim_iron()->String:
 var n:=0
 var next:=state.duplicate(true)
 for key in state.cargo:
  if key.get_slice("@",0)=="plate":
   n+=int(state.cargo[key])
   next.cargo.erase(key)
 if n<=0:return "尚未带回精铁锭"
 next.iron+=n*2
 return "拆得 %d 份精铁"%(n*2) if commit(next) else "保存失败，精铁锭已保留"

func iron_cargo_count()->int:
 var n:=0
 for key in state.cargo:
  if key.get_slice("@",0)=="plate":n+=int(state.cargo[key])
 return n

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

func clear_xp(route:String,difficulty:int)->int:
 var spec:Dictionary=ROUTES[route]
 var lv:=level()
 var gap:=maxi(0,lv-maxi(int(spec.level)+2,int(spec.get("goal",0))))
 var rate:=maxf(.02,pow(.75,gap))
 var xp:=roundi(float(spec.xp)*float(Catalog.tier(difficulty).xp)*rate)
 return clampi(xp,0,maxi(0,Catalog.xp_floor(50)-int(state.xp)))

func clear_gold(route:String,difficulty:int)->int:
 var spec:Dictionary=ROUTES[route]
 var rate:=1.0 if not cleared(route) else (.45 if level()>=int(spec.get("goal",0)) else .32)
 var base:=roundi(float(spec.gold)*rate*float(Catalog.tier(difficulty).gold))
 return base+(230 if route=="citadel" and not cleared(route) else 0)

static func cargo_key(key:String,lv:int)->String:
 return key+"@"+str(lv) if lv>=5 else key

static func valid_cargo_key(key:String)->bool:
 if CARGO.has(key):return true
 var parts:=key.split("@")
 if parts.size()!=2 or not CARGO.has(parts[0]) or not parts[1].is_valid_int():return false
 var level_id:=int(parts[1])
 return level_id>=5 and level_id<=50 and str(level_id)==parts[1]

static func cargo_info(key:String)->Dictionary:
 var parts:=key.split("@")
 var row:Dictionary=CARGO.get(parts[0],{})
 if row.is_empty() or parts.size()==1:return row
 var out:=row.duplicate()
 out.price=roundi(float(row.price)*(1.0+int(parts[1])*.043))
 return out

static func gear_sale_price(key:String)->int:
 var item:Dictionary=ITEMS[key]
 var lv:=int(item.get("level",1))
 return maxi(roundi(float(item.get("price",0))*.30),8+lv*2+int(item.rarity)*9)

func sell_gear(key:String)->int:
 return sell_inventory({"gear:"+key:1})

func collect_coins(amount:int)->bool:
 if amount<1:return false
 var next:=state.duplicate(true)
 next.gold=int(next.gold)+amount
 return commit(next)

static func chest_drop_odds(difficulty:int)->int:
 return roundi(20*float(Catalog.tier(difficulty).drop))

func ordinary_gear_candidates(lv:int,bag:Array,min_rarity:int=0,repeatable:=false)->Array[String]:
 var candidates:Array[String]=[]
 for key in LEGACY_ITEMS:
  var item:Dictionary=LEGACY_ITEMS[key]
  var item_level:=int(item.get("level",1))
  if int(item.rarity)<min_rarity or item_level>lv+4 or item_level<maxi(1,lv-11):
   continue
  if not repeatable and (state.owned.has(key) or bag.any(func(e):return e.get("key","")==key)):
   continue
  # Exclusive challenge and set rewards retain their original sources.
  if (not repeatable and lv<4 and item_level>3) or Catalog.REGIONAL_REWARDS.has(key) or item.has("shard") or item.has("crest") or key=="warden_clasp":
   continue
  candidates.append(key)
 candidates.sort()
 return candidates

static func cargo_loot(cargo:String,lv:int)->Dictionary:
 var key:=cargo_key(cargo,lv)
 var value:=cargo_info(key)
 return {"key":key,"name":value.name,"icon":cargo,"kind":"cargo","rarity":value.rarity,"size":value.size,"value":value.price,"description":CARGO_NOTES[cargo]}

static func king_abyss_gear(lv:int,rng:RandomNumberGenerator)->Dictionary:
 return gear_loot(Armory.choose(lv,2,rng))

func chest_loot(route:String,seed_value:int,room_index:int,chest_index:int,risk:bool,boss:bool,difficulty:int,bag:Array,abyss_nonce:=0,detour:=false,captures:=0)->Array:
 var spec:Dictionary=ROUTES[route]
 var lv:int=spec.level
 var rank:=clampi(difficulty,0,2)
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value ^ (room_index*853659317) ^ ((chest_index+1)*575557187) ^ (2081677 if boss else 0)
 var out:Array=[]
 var cargo:=cache_item(seed_value,room_index,chest_index,risk or boss,rank)
 out.append(cargo_loot(cargo_variant(cargo,seed_value,room_index,chest_index,int(spec.get("region",0))),lv))
 if boss or rng.randi_range(0,99)<[44,62,80][rank]:
  var coins:=roundi((rng.randi_range(8,16)+lv*.64)*float(Catalog.tier(rank).gold)*(2.25 if boss else 1.0))
  if boss:
   coins+=clear_gold(route,rank)+(35 if detour else 0)
   if route=="supply":coins+=clampi(captures,0,5)*34
  out.append(resource_loot("coins","金币","coin",coins,1,"coins",coins))
 if boss or rng.randi_range(0,99)<[32,48,64][rank]:
  var amount:=1+int(boss or rank==2)
  if boss:
   amount+=(int(spec.iron) if not cleared(route) else mini(2,int(spec.iron)))+rank+(2 if detour else 0)
  out.append(resource_loot("iron","精铁","material",amount,1,"iron"))
 var king_abyss_boss:=boss and route=="abyss" and rank==2
 if not king_abyss_boss and rng.randi_range(0,99)<(chest_drop_odds(rank)+15 if boss else chest_drop_odds(rank)):
  var quality:=Armory.rank_roll(rng,rank,boss)
  var key:=Armory.choose(lv,quality,rng)
  # Keep old non-exclusive drops obtainable without flattening rarity weights.
  if rng.randi_range(0,99)<15:
   var eligible_old:=ordinary_gear_candidates(lv,bag,quality,boss and route=="abyss").filter(func(id):return int(ITEMS[id].rarity)==quality)
   if not eligible_old.is_empty():key=eligible_old[rng.randi_range(0,eligible_old.size()-1)]
  out.append(gear_loot(key))
 if boss:
  var unique:=boss_gear(route,seed_value,rank)
  if not unique.is_empty() and (route=="abyss" or (not state.owned.has(unique) and not bag.any(func(e):return e.get("key","")==unique))):
   if not out.any(func(e):return e.key==unique):out.append(gear_loot(unique))
  if king_abyss_boss and not out.any(func(e):return e.kind=="gear"):
   out.append(gear_loot(Armory.choose(lv,2+Armory.weighted(rng,[72,22,6]),rng)))
  var region:=int(spec.get("region",0))
  if abyss_nonce==0 and abyss_route_supported(route) and abyss_tickets(region)<9 and (not cleared(route) or (int(state.clears.get(route,0))+1)%3==0):
   out.append(resource_loot("challenge_ticket","地区深渊挑战书","ticket",1,2,"mandate"))
  if route in ["abyss","ordeal"]:
   out.append(resource_loot("abyss_shard","深渊碎片","shard",roundi(float(7 if route=="abyss" else 10)*[1.0,1.6,2.2][rank]),3,"opal"))
  if route in ["rift","ordeal"]:
   out.append(resource_loot("rift_crest","异界徽记","crest",roundi(float(6 if route=="rift" else 4)*[1.0,1.6,2.2][rank]),3,"truce"))
 if boss:
  out.append(crafting_loot("fittings",2+rank+int(lv>=15)))
  if lv>=15 or rank>=1:out.append(crafting_loot("essence",1+int(rank==2)))
  if lv==50 and rank>=1:out.append(crafting_loot("heart",rank))
 if Journal.FRAGMENTS.has(route) and not state.get("fragments",{}).has(route) and not boss and out.size()<5:
  out.append({"key":"","name":"手记残页","kind":"fragment","fragment":route,"rarity":0,"size":Vector2i.ONE,"value":0})
 return out


static func crafting_loot(id:String,amount:int)->Dictionary:
 var mat:Dictionary=Materials.BOOK[id]
 var out:=resource_loot(id,mat.name,"material",amount,mat.rarity,mat.icon)
 out.description=mat.note
 return out

static func resource_loot(key:String,label:String,kind:String,amount:int,rarity:int,icon:String,value:=0)->Dictionary:
 return {"key":key,"name":label,"kind":kind,"rarity":rarity,"size":Vector2i.ONE,"amount":amount,"icon":icon,"value":value,"description":RESOURCE_NOTES.get(kind,"")}

static func gear_core_fields(key:String)->PackedStringArray:
 var item:Dictionary=ITEMS[key]
 var stats:Dictionary=CharacterStats.item_affixes(key,item).get("stats",{})
 var fields:PackedStringArray=[]
 if int(item.get("atk",0))>0:fields.append("基础攻击 +%d"%roundi(float(item.atk)*4.5))
 if int(item.get("hp",0))>0:fields.append("生命 +%d"%int(item.hp))
 for field in [["max_mp","魔力"],["physical_defense","物防"],["magical_defense","魔防"]]:
  var amount:=float(stats.get(field[0],0.0))
  if amount>0.0:fields.append("%s +%s"%[field[1],str(snappedf(amount,.1))])
 if Armory.ACCESSORY_RESISTANCES.has(item.slot):
  var resistance:String=Armory.ACCESSORY_RESISTANCES[item.slot][0]
  for row in CharacterStats.FIELDS:
   if row[0]==resistance:fields.append("%s +%s"%[row[1],CharacterStats.format_value(resistance,float(stats[resistance]))])
 if int(item.get("guard",0))>0:fields.append("减伤 +%d"%int(item.guard))
 return fields

static func gear_loot(key:String)->Dictionary:
 var item:Dictionary=ITEMS[key]
 var size:=Vector2i(2,1) if item.slot=="weapon" else (Vector2i(2,2) if item.slot in ["coat","trousers"] else Vector2i.ONE)
 var fields:=gear_core_fields(key)
 var details:="%d 级 · %s"%[int(item.get("level",1)),item_category(key)]
 if not fields.is_empty():details+="\n"+"  ·  ".join(fields)
 var groups:=equip_effect_lines(key)
 if not groups.is_empty():details+="\n"+"\n".join(groups)
 return {"key":key,"name":item.name,"kind":"gear","slot":item.slot,"rarity":item.rarity,"size":size,"value":gear_sale_price(key),"description":details}

static func equip_effect_lines(key:String)->Array[String]:
 var item:Dictionary=ITEMS.get(key,{})
 var out:=CharacterStats.item_special_lines(key,item)
 var group:=str(item.get("set",""))
 if not group.is_empty():out.append(Armory.set_name(group)+" · 套装")
 return out

func boss_gear(route:String,seed_value:int,rank:int)->String:
 if route=="watergate":return "warden_clasp"
 if route=="wolf_den":return "trapper_band"
 if route=="abyss" and posmod(seed_value,Catalog.ABYSS_EPIC_ONE_IN[rank])==0:
  var rng:=RandomNumberGenerator.new()
  rng.seed=seed_value ^ 25877919
  return "moon_spear" if rng.randi_range(0,99)<26 else Armory.choose(50,5,rng)
 if route=="rift" and posmod(seed_value,[6,4,2][rank])==0:return "rift_ring"
 return ""

func abyss_chest_loot(route:String,seed_value:int,difficulty:int,_bag:Array)->Array:
 var rank:=clampi(difficulty,0,2)
 if not abyss_route_supported(route):return []
 var spec:Dictionary=ROUTES[route]
 var region:=int(spec.get("region",0))
 var gold:=roundi((20+6*region)*float(Catalog.tier(rank).gold))
 var out:Array=[resource_loot("coins","金币","coin",gold,1,"coins",gold),resource_loot("iron","精铁","material",2+rank,1,"iron")]
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value ^ int(route.hash()) ^ 56302777
 if abyss_loot_roll(route,seed_value)<int(Catalog.REGIONAL_ODDS[rank]):
  var grade:=3+Armory.weighted(rng,[[92,7,1],[85,13,2],[74,22,4]][rank])
  var key:String=Catalog.REGIONAL_DROPS[region] if grade==3 and rng.randi_range(0,99)<16 else Armory.choose(int(spec.level),grade,rng)
  out.append(gear_loot(key))
 elif rank==2:
  out.append(king_abyss_gear(int(spec.level),rng))
 out.append(crafting_loot("essence",1+rank))
 for item in out:item["from_abyss"]=true
 return out
