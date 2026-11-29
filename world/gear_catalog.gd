extends RefCounted
## Stable generated IDs: never renumber tiers, ranks, slots or material IDs.
const LEVELS:=[1,5,15,25,35,45,50]
const ZONES:=["潮门","荆棘","赤炉","白崖","圣烛","断旗","裂界"]
const RANKS:=["粗制","工坊","守誓","秘纹","遗珍","传世"]
const WEAPON_DATA:=[
 ["spear","长枪"],["halberd","战戟"],["katana","太刀"],["greatsword","巨剑"],["gauntlet","拳套"],["staff","法杖"]]
const ARMOR_DATA:=[
 ["cloth","布甲",{"intelligence":1.2,"spirit":.55,"cast_speed":.011,"mp_regen":.09}],
 ["leather","皮甲",{"attack_speed":.010,"move_speed":.009,"evasion":.009,"physical_crit":.006}],
 ["light","轻甲",{"strength":.8,"hit_recovery":.013,"physical_crit":.007}],
 ["heavy","重甲",{"strength":.45,"vitality":.8,"physical_defense":1.8,"poise":.5}],
 ["plate","板甲",{"intelligence":.65,"spirit":.45,"magical_defense":1.5,"anti_magic":.65}]]
const SLOTS:=["weapon","coat","trousers","shoulder","belt","boots","bracelet","necklace","ring"]
const SLOT_LABELS:=["武器","上衣","下装","头肩","腰带","护靴","手镯","项链","戒指"]
const LORE:="神秘效果目前还没有被发掘。"
const SETS:={
 "pressure":{"title":"断潮枪阵","at2":"2 件：击破首领时回复 12 魔力。","at3":"3 件：连刺与贯阵伤害 +15%。","two":{"break_mp":12.0},"skills":{"rapid_thrust":.15,"tide_dash":.15}},
 "airborne":{"title":"踏云枪阵","at2":"2 件：完美闪避后，移动与受击恢复短暂提高。","at3":"3 件：挑空、空中追击、坠击伤害 +15%。","two":{"dodge_rush":1.0},"skills":{"spear_lift":.15,"sky_chase":.15,"pike_dive":.15}},
 "trail":{"title":"巡境行装","at2":"2 件：进入房间后加速 4 秒。","at3":"3 件：每 7 次命中追加少量独立伤害。","two":{"doorstep":true},"three":{"tide_cut":7}},
 "ardor":{"title":"先登行装","at2":"2 件：每个房间首次技能命中伤害 +6%。","at3":"3 件：完美闪避后短暂加速并提高受击恢复。","two":{"first_skill":.06},"three":{"dodge_rush":1.0}},
 "focus":{"title":"凝息行装","at2":"2 件：击破首领时恢复 8 魔力。","at3":"3 件：每 9 次命中追加少量独立伤害。","two":{"break_mp":8.0},"three":{"tide_cut":9}},
 "ward":{"title":"守径行装","at2":"2 件：低于三成生命时获得一次防护。","at3":"3 件：机关伤害降低 12%。","two":{"once_guard":true},"three":{"trap_guard":.12}}}
const RECIPES:=["襟甲","束腿","护肩","束腰","行靴"]
const REGULAR_WEIGHTS:=[[4700,3650,1400,220,27,3],[3400,4110,2100,330,53,7],[2150,4360,2750,610,110,20]]
const BOSS_WEIGHTS:=[[3550,4050,2000,340,54,6],[2350,4130,2800,590,115,15],[1400,3750,3600,980,235,35]]

const ACCESSORY_RESISTANCES:={
 "bracelet":["poison_resist","bleed_resist"],
 "necklace":["chill_resist","poison_resist"],
 "ring":["stun_resist","bleed_resist"],
}
const ARMOR_DEFENSE:={"布甲":.72,"皮甲":.88,"轻甲":1.0,"重甲":1.20,"板甲":1.25}
const ARMOR_SLOTS_WEIGHT:={"coat":1.65,"trousers":1.22,"shoulder":.94,"belt":.75,"boots":.82}

static func weapon_label(key:String)->String:
 for weapon in WEAPON_DATA:
  if weapon[0]==key:return weapon[1]
 return ""

static func armor_label(key:String)->String:
 for armor in ARMOR_DATA:
  if armor[0]==key:return armor[1]
 return ""

static func armor_primary(material:String)->String:
 return "intelligence" if material in ["布甲","板甲"] else "strength"

## Apply this once to each catalog entry, including named equipment from old saves.
static func apply_slot_stats(item:Dictionary,material:String="")->void:
 var slot:String=item.slot
 if slot=="weapon":return
 var rank:=int(item.rarity)
 var level:=int(item.get("level",1))
 var affixes:Dictionary=item.get("affixes",{}).duplicate(true)
 var stats:Dictionary=affixes.get("stats",{})
 if ACCESSORY_RESISTANCES.has(slot):
  var old_hp:=int(item.get("hp",0))
  item.erase("hp")
  var old_guard:=int(item.get("guard",0))
  item.erase("guard")
  stats.max_mp=float(stats.get("max_mp",0.0))+float(roundi(float(old_hp)*.88) if old_hp>0 else roundi(5.0+level*.32+rank*1.5))
  stats.magical_defense=float(stats.get("magical_defense",0.0))+1.3+level*.085+rank*.78+old_guard*1.2
  var resist:float=.013+level*.00065+rank*.006
  for i in range(2):
   var key:String=ACCESSORY_RESISTANCES[slot][i]
   stats[key]=float(stats.get(key,0.0))+resist*(1.0 if i==0 else .65)
 elif ARMOR_SLOTS_WEIGHT.has(slot):
  var extra_defense:float=(.95+level*.045+rank*.35)*float(ARMOR_SLOTS_WEIGHT[slot])*float(ARMOR_DEFENSE.get(material,1.0))
  stats.physical_defense=float(stats.get("physical_defense",0.0))+extra_defense
  var primary:=armor_primary(material)
  if not stats.has(primary):
   stats[primary]=(.60+.14*band_for(level)+.11*rank)*(.52 if material=="皮甲" else .72)
 affixes.stats=stats
 item.affixes=affixes

static func band_for(lv:int)->int:
 for i in range(LEVELS.size()-1,-1,-1):
  if lv>=LEVELS[i]:return i
 return 0

static func key(band:int,rank:int,slot:String,kind:String="",variant:int=0)->String:
 return "armory_%d_%d_%s_%s_%d"%[LEVELS[band],rank,slot,kind,variant]

static func rank_roll(rng:RandomNumberGenerator,difficulty:int,boss:bool)->int:
 var row:Array=(BOSS_WEIGHTS if boss else REGULAR_WEIGHTS)[clampi(difficulty,0,2)]
 return weighted(rng,row)

static func weighted(rng:RandomNumberGenerator,weights:Array)->int:
 var total:=0
 for amount in weights:total+=int(amount)
 var roll:=rng.randi_range(1,total)
 for i in weights.size():
  roll-=int(weights[i])
  if roll<=0:return i
 return weights.size()-1

static func build()->Dictionary:
 var items:={}
 for band in LEVELS.size():
  for rank in RANKS.size():
   for weapon in WEAPON_DATA:
    for variant in (2 if rank>=2 and weapon[0]=="spear" else 1):
     var id:=key(band,rank,"weapon",weapon[0],variant)
     items[id]=make(band,rank,0,weapon,variant)
   for slot in range(1,6):
    for armor in ARMOR_DATA:
     for variant in (2 if rank>=2 and (armor[0]=="light" or band==6) else 1):
      var id:=key(band,rank,SLOTS[slot],armor[0],variant)
      items[id]=make(band,rank,slot,armor,variant)
   for slot in range(6,9):
    for variant in (2 if rank>=2 else 1):
     var id:=key(band,rank,SLOTS[slot],"accessory",variant)
     items[id]=make(band,rank,slot,["accessory",""],variant)
 return items

static func make(band:int,rank:int,slot:int,material:Array,variant:int)->Dictionary:
 var lv:int=LEVELS[band]
 var kind:String=material[0]
 var base_name:String=material[1] if slot==0 else (material[1]+RECIPES[slot-1] if slot<=5 else SLOT_LABELS[slot])
 var scale:float=.60+.14*band+.11*rank
 var stats:={}
 var traits:={}
 var group:=""
 var qualifier:String=RANKS[rank]+("·星纹" if variant==1 else "")
 var name:String=ZONES[band]+qualifier+base_name
 var price:=roundi((30+lv*3.3)*[1.25,1.0,.66,.64,.61,.65,.65,.59,.54][slot]*(1.0+rank*.28))
 var item:={"name":name,"level":lv,"rarity":rank,"slot":SLOTS[slot],"band":band,"price":price,"art":art_for(band,slot,kind,variant)}
 if slot==0:
  item.weapon_type=material[1]
  item.atk=([4,8,14,21,29,37,45][band]+[0,2,5,7,10,14][rank]-(2 if variant else 0))
  if kind=="staff":
   stats={"intelligence":2.0*scale,"magical_attack":1.8*scale,"cast_speed":.018*scale}
  elif kind in ["greatsword","halberd"]:
   stats={"strength":2.3*scale,"physical_attack":1.6*scale}
  elif kind in ["katana","gauntlet"]:
   stats={"attack_speed":.022*scale,"physical_crit":.011*scale}
  else:
   stats={"strength":1.7*scale,"physical_crit":.01*scale} if variant==0 else {"attack_speed":.036*scale,"independent_attack":3.0*scale}
  if rank>=2 and (band+variant)%3==1:traits.chill=.07
  if rank>=2 and (band+variant)%3==2:traits.tide_cut=6 if variant==0 else 5
  if rank>=4 and kind!="spear":item["unexplored"]=true
 elif slot<=5:
  item.armor_type=material[1]
  for k in material[2]:stats[k]=float(material[2][k])*scale
  if slot==1:
   item.hp=roundi(float([15,25,34,46,59,74,87][band])+rank*(3.4+band*.65))
   item.guard=mini(9,1+floori(lv/12.0)+rank/2)
  else:
   item.hp=roundi((float([5,8,12,16,20,25,29][band])+rank*2.0)*[1.0,1.0,1.15,.76,.72,.85][slot])
   item.guard=int(rank>=2 and slot in [2,3,4])+int(rank>=4 and slot==2)
  if kind=="cloth":
   item.hp=roundi(item.hp*.86)
  elif kind=="heavy" or kind=="plate":
   item.hp=roundi(item.hp*1.10)
  if slot==5:stats.move_speed=(.013 if variant==0 else .026)*scale
  if slot==4:stats.mp_regen=float(stats.get("mp_regen",0))+.09*scale
  if slot==3:stats.hit_recovery=float(stats.get("hit_recovery",0))+.012*scale
  if rank>=2 and variant==1:
   stats["physical_crit" if kind in ["light","heavy","leather"] else "magical_crit"]=.011*scale
  if rank>=3:
   if band==6 and rank>=4 and kind=="light":
    group="pressure" if variant==0 else "airborne"
    item.name=SETS[group].title+RANKS[rank]+base_name
   elif (band+slot+variant)%3!=0:
    var families:Array=["trail","ardor"] if kind in ["leather","light"] else ["focus","trail"] if kind=="cloth" else ["ward","focus"]
    group="%s_%d_%s_%d"%[families[(band+rank)%2],band,kind,rank]
  if rank>=4 and kind!="light" and slot==1:item["unexplored"]=true
  if band==6 and rank==4 and kind=="light":
   item["crest"]=18 if slot==1 else 11
   item.price=0
 else:
  item.hp=roundi((6.0+band*2.25+rank*1.45)*(1.0 if slot!=6 else 1.1))
  if slot==6:stats={"hit_rate":.013*scale,"status_resist":.019*scale}
  elif slot==7:stats={"spirit":.65*scale,"mp_regen":.16*scale}
  else:stats={"physical_crit":.011*scale,"magical_crit":.011*scale}
  if rank>=2:
   if variant==1:
    stats.cooldown_reduction=.013*scale
    if slot==6:traits.dodge_rush=1.0
    elif slot==7:traits.break_mp=8.0
    else:traits.first_skill=.08
   else:
    var element:String=["fire","ice","light","dark"][(band+slot)%4]
    stats[element+"_resist"]=3.3*scale
    if rank>=3:stats[element+"_attack"]=2.5*scale
   if rank>=4 and band==6 and slot in [6,7,8]:
    group="pressure" if variant==0 else "airborne"
    item.name=SETS[group].title+RANKS[rank]+base_name
 if not group.is_empty():item.set=group
 item.affixes={"stats":stats,"traits":traits}
 return item

static func art_for(band:int,slot:int,kind:String,variant:int)->String:
 match slot:
  0:return "new_"+kind if kind!="spear" else ["dock_spear","ranger_spear","iron_spear","frost_spear","vow_spear","front_spear","crosswind_spear"][band] if variant==0 else ["watch_spear","heron_spear","front_spear","veteran_spear","vow_spear","moon_spear","moon_spear"][band]
  1:return "new_"+kind
  2:return "front_legs" if kind in ["cloth","leather"] else "abyss_banner_greaves"
  3:return "oath_shoulder" if kind in ["cloth","light"] else "abyss_iron_shoulder"
  4:return ["abyss_dock_belt","rail_belt","rift_belt","bulwark_belt","rail_belt"][["cloth","leather","light","heavy","plate"].find(kind)]
  5:return ["dock_boots","dock_boots","forge_boots","forge_boots","abyss_frost_boots"][["cloth","leather","light","heavy","plate"].find(kind)]
  6:return "trapper_band" if variant==0 else "beacon_bracelet"
  7:return "monk_chain" if variant==0 else "new_necklace"
  8:return "trail_ring" if variant==0 else "new_ring"
 return ""

static func choose(lv:int,rank:int,rng:RandomNumberGenerator)->String:
 var band:=band_for(lv)
 var slot_i:=weighted(rng,[13,11,11,10,10,11,11,11,12])
 var slot:String=SLOTS[slot_i]
 if slot_i==0:
  var family:Array=WEAPON_DATA[weighted(rng,[76,5,5,5,5,4])]
  return key(band,rank,slot,family[0],rng.randi_range(0,1) if rank>=2 and family[0]=="spear" else 0)
 if slot_i<=5:
  var family:Array=ARMOR_DATA[weighted(rng,[10,13,52,15,10])]
  return key(band,rank,slot,family[0],rng.randi_range(0,1) if rank>=2 and (family[0]=="light" or band==6) else 0)
 return key(band,rank,slot,"accessory",rng.randi_range(0,1) if rank>=2 else 0)

static func set_spec(id:String)->Dictionary:
 return SETS.get(id.get_slice("_",0),{})

static func set_name(id:String)->String:
 if id in SETS:return SETS[id].title
 if id in ["rift","bulwark"]:return "裂界套" if id=="rift" else "磐石套"
 if id.get_slice("_",0) in ["trail","ward","ardor","focus"] and id.split("_").size()==4:
  var armor:="轻甲"
  for row in ARMOR_DATA:
   if row[0]==id.get_slice("_",2):armor=row[1];break
  return ZONES[int(id.get_slice("_",1))]+RANKS[int(id.get_slice("_",3))]+armor+"套装"
 return ""

static func set_lines(id:String)->Array[String]:
 if id=="rift":return ["2 件：对被击破的首领伤害提高。","3 件：贯阵第三段伤害提高。"]
 if id=="bulwark":return ["2 件：提高减伤。","3 件：换房时额外恢复生命。"]
 var spec:=set_spec(id)
 return [] if spec.is_empty() else [str(spec.at2),str(spec.at3)]
