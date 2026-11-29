extends RefCounted
## Authoritative character sheet. Percentages are fractions; speeds are ratios.
## The original attack/flat-guard progression is preserved beneath new affixes.
const Armory=preload("res://world/gear_catalog.gd")
const TICKS_PER_SECOND:=51
const FIELDS: Array = [
 ["max_hp","生命上限","integer"],["max_mp","魔力上限","integer"],
 ["strength","力量","integer"],["intelligence","智力","integer"],["vitality","体力","integer"],["spirit","精神","integer"],
 ["physical_attack","物理攻击","integer"],["magical_attack","魔法攻击","integer"],["independent_attack","独立攻击","integer"],
 ["physical_defense","物理防御","integer"],["magical_defense","魔法防御","integer"],
 ["physical_crit","物理暴击率","percent"],["magical_crit","魔法暴击率","percent"],["critical_damage","暴击伤害","percent"],
 ["attack_speed","攻击速度","percent"],["cast_speed","施放速度","percent"],["move_speed","移动速度","percent"],
 ["hit_rate","命中率","percent"],["evasion","回避率","percent"],
 ["fire_attack","火属性强化","integer"],["ice_attack","冰属性强化","integer"],["light_attack","光属性强化","integer"],["dark_attack","暗属性强化","integer"],
 ["fire_resist","火属性抗性","integer"],["ice_resist","冰属性抗性","integer"],["light_resist","光属性抗性","integer"],["dark_resist","暗属性抗性","integer"],
 ["status_resist","异常状态抗性","percent"],["poison_resist","中毒抗性","percent"],["bleed_resist","出血抗性","percent"],["chill_resist","寒蚀抗性","percent"],["stun_resist","眩晕抗性","percent"],
 ["hp_regen","每秒生命恢复","decimal"],["mp_regen","每秒魔力恢复","decimal"],
 ["jump_power","跳跃力","percent"],["hit_recovery","受击恢复","percent"],
 ["physical_reduction","参考物理减伤","percent"],["magical_reduction","参考魔法减伤","percent"],
 ["anti_magic","抗魔值","integer"],["poise","抗击退阈值","integer"],
 ["cooldown_reduction","冷却缩减","percent"],["lifesteal","伤害吸血","percent"],["damage_bonus","伤害加成","percent"]
]
const ELEMENTS: Array = ["fire","ice","light","dark"]
const AFFIXES: Dictionary = {
 "dock_spear":{"stats":{"strength":2.0}}, "watch_spear":{"stats":{"hit_rate":0.03}},
 "leather_coat":{"stats":{"evasion":0.02}}, "watch_coat":{"stats":{"vitality":2.0,"poise":2.0}},
 "dock_boots":{"stats":{"move_speed":0.03},"traits":{"doorstep":true}},
 "brass_ring":{"stats":{"mp_regen":0.3,"spirit":2.0}},
 "heron_spear":{"stats":{"physical_crit":0.03,"critical_damage":0.05},"traits":{"bleed":0.10}},
 "warden_clasp":{"stats":{"hit_recovery":0.08,"stun_resist":0.06}},
 "ranger_spear":{"stats":{"strength":3.0,"hit_rate":0.02}},
 "trail_coat":{"stats":{"poison_resist":0.12},"traits":{"trap_guard":0.10}},
 "iron_spear":{"stats":{"fire_attack":10.0},"element":"fire"},
 "iron_coat":{"stats":{"fire_resist":12.0,"poise":3.0}},
 "frost_spear":{"stats":{"ice_attack":12.0},"element":"ice","traits":{"chill":0.08}},
 "frost_coat":{"stats":{"ice_resist":14.0,"chill_resist":0.15}},
 "vow_spear":{"stats":{"light_attack":14.0,"intelligence":4.0},"element":"light"},
 "vow_coat":{"stats":{"magical_defense":8.0,"anti_magic":10.0}},
 "front_spear":{"stats":{"strength":5.0,"physical_crit":0.03}},
 "front_coat":{"stats":{"bleed_resist":0.15,"hit_recovery":0.08}},
 "veteran_spear":{"stats":{"hit_rate":0.04,"independent_attack":8.0},"traits":{"tide_cut":5}},
 "veteran_coat":{"stats":{"status_resist":0.05,"vitality":4.0}},
 "moon_spear":{"stats":{"dark_attack":22.0,"physical_crit":0.05,"independent_attack":15.0,"lifesteal":0.02},"element":"dark","traits":{"tide_cut":4}},
 "crosswind_spear":{"stats":{"attack_speed":0.08,"physical_crit":0.04},"traits":{"tide_cut":5}},
 "rift_cuirass":{"stats":{"anti_magic":18.0,"magical_defense":12.0}},
 "rift_ring":{"stats":{"dark_attack":10.0,"magical_crit":0.05}},
 "rift_belt":{"stats":{"cooldown_reduction":0.04,"mp_regen":0.4}},
 "bulwark_coat":{"stats":{"physical_defense":12.0,"poise":6.0},"traits":{"once_guard":true}},
 "bulwark_ring":{"stats":{"hp_regen":0.5,"light_resist":14.0}},
 "bulwark_belt":{"stats":{"hit_recovery":0.12,"stun_resist":0.15}},
 "oath_shoulder":{"stats":{"spirit":5.0,"magical_defense":8.0,"dark_resist":12.0}},
 "forge_boots":{"stats":{"move_speed":0.05,"fire_resist":8.0},"traits":{"doorstep":true}},
 "trapper_band":{"stats":{"physical_crit":0.03,"jump_power":0.08},"traits":{"bleed":0.08}},
 "monk_chain":{"stats":{"cast_speed":0.10,"intelligence":5.0,"magical_attack":6.0,"mp_regen":0.5}},
 "front_legs":{"stats":{"vitality":4.0,"bleed_resist":0.15},"traits":{"trap_guard":0.15}},
 "dock_tunic":{"stats":{"vitality":2.0,"chill_resist":0.05}},
 "trail_ring":{"stats":{"hit_rate":0.02,"poison_resist":0.06}},
 "rail_belt":{"stats":{"poise":2.0,"fire_resist":7.0}},
 "beacon_bracelet":{"stats":{"hit_recovery":0.05,"ice_resist":8.0}},
 "abyss_dock_belt":{"stats":{"physical_defense":3.0,"hit_recovery":0.04}},
 "abyss_forest_ring":{"stats":{"poison_resist":0.14,"physical_crit":0.024}},
 "abyss_iron_shoulder":{"stats":{"poise":4.0,"fire_resist":12.0}},
 "abyss_frost_boots":{"stats":{"ice_resist":15.0,"chill_resist":0.12},"traits":{"doorstep":true}},
 "abyss_abbey_chain":{"stats":{"light_resist":12.0,"magical_defense":8.0,"spirit":4.0}},
 "abyss_banner_greaves":{"stats":{"vitality":3.0,"bleed_resist":0.16},"traits":{"trap_guard":0.12}}
}
const TRAIT_NAMES: Dictionary = {"doorstep":"穿过房门后，移动速度提高10%，持续4秒。","tide_cut":"每数次命中追加一次独立攻击伤害。","bleed":"命中有几率使目标出血3秒。","chill":"命中有几率使目标寒蚀2秒。","once_guard":"每次冒险一次：受到伤害降至30%生命以下，获得8秒防护。","trap_guard":"降低机关与环境伤害。","dodge_rush":"完美闪避后，移动速度 +12%、受击恢复 +16%，持续 4 秒。","break_mp":"击破首领时恢复魔力。","first_skill":"每个房间首次技能命中提高伤害。"}

# Ungeared, after the normal vitality/spirit calculation: 210 HP, 115 MP.
const IRON_RIDGE_BASE:={"max_hp":200.0,"max_mp":119.0,
 "strength":12.0,"intelligence":8.0,"vitality":15.0,"spirit":8.0,
 "physical_attack":102.0,"magical_attack":96.0,"independent_attack":103.0,
 "physical_defense":4.0,"magical_defense":2.0}

static func blank(class_id:int=0)->Dictionary:
 var result:Dictionary={}
 for row in FIELDS:result[row[0]]=0.0
 result.max_hp=200.0;result.max_mp=120.0
 for key in ["strength","intelligence","vitality","spirit"]:result[key]=10.0
 for key in ["physical_attack","magical_attack","independent_attack"]:result[key]=100.0
 for key in ["attack_speed","cast_speed","move_speed","hit_rate","jump_power","hit_recovery"]:result[key]=1.0
 result.critical_damage=1.5;result.mp_regen=4.0
 result._flat_guard=0.0;result._base_attack=100.0;result._traits={};result._element="";result._skills={};result._mastery=0
 if class_id==1:result.merge(IRON_RIDGE_BASE,true)
 return result

static func item_affixes(key:String,item:Dictionary={}) -> Dictionary:
 var result:Dictionary=AFFIXES.get(key,{}).duplicate(true)
 if item.has("affixes"):
  var supplied:Dictionary=item.affixes
  for part in ["stats","traits"]:
   var merged:Dictionary=result.get(part,{}).duplicate()
   for field in supplied.get(part,{}):merged[field]=supplied[part][field]
   result[part]=merged
  if supplied.has("element"):result.element=supplied.element
 return result

static func merge_traits(target:Dictionary,traits:Dictionary)->void:
 for key in traits:
  var value:Variant=traits[key]
  if value is bool:target[key]=bool(target.get(key,false)) or value
  elif key=="tide_cut":target[key]=mini(int(target.get(key,99)),int(value))
  else:target[key]=maxf(float(target.get(key,0.0)),float(value))

static func snapshot(profile, buffs:Array=[], class_id:int=0) -> Dictionary:
 var result:=blank(class_id if profile==null else int(profile.class_id))
 if profile!=null:
  result.max_hp+=float(profile.stat("hp"))
  var gear_attack:=4.5*float(profile.stat("atk"))
  result.physical_attack+=gear_attack
  result.magical_attack+=gear_attack
  result._base_attack+=gear_attack
  var forge:Dictionary=profile.enhance_stats()
  result.physical_attack+=float(forge.attack)
  result.magical_attack+=float(forge.attack)
  for attribute in ["strength","intelligence","vitality","spirit"]:result[attribute]+=float(forge.four)
  result._flat_guard=float(profile.stat("guard"))
  result.physical_defense+=result._flat_guard
  var groups:={}
  for key in profile.state.equipped.values():
   var item:Dictionary=profile.ITEMS.get(key,{})
   var affixes:=item_affixes(str(key),item)
   for stat in affixes.get("stats",{}):
    if result.has(stat):result[stat]+=float(affixes.stats[stat])
   merge_traits(result._traits,affixes.get("traits",{}))
   if not str(affixes.get("element","")).is_empty():result._element=affixes.element
   if item.get("slot","") in profile.ARMOR_SLOTS and profile.item_category(key)==profile.class_rule().mastery:
    result._mastery+=1
    var primary:=Armory.armor_primary(profile.class_rule().mastery)
    result[primary]+=.6+float(item.get("level",1))*.018
    result.physical_defense+=.7+float(item.get("level",1))*.015
   var group:String=item.get("set","")
   if not group.is_empty():groups[group]=int(groups.get(group,0))+1
  for group in groups:
   var spec:=Armory.set_spec(group)
   if spec.is_empty():continue
   if int(groups[group])>=2:merge_traits(result._traits,spec.get("two",{}))
   if int(groups[group])>=3:
    merge_traits(result._traits,spec.get("three",{}))
    for move in spec.get("skills",{}):
     result._skills[move]=maxf(float(result._skills.get(move,0)),float(spec.skills[move]))
 return apply_buffs(result,buffs)

static func apply_buffs(base:Dictionary,buffs:Array=[]) -> Dictionary:
 var result:Dictionary=base.duplicate(true)
 # Derived values are rebuilt from raw fields for every live snapshot.
 if result.has("_raw"):result=result._raw.duplicate(true)
 for buff in buffs:
  if int(buff.get("ticks",0))<=0:continue
  for key in buff.get("stats",{}):
   if result.has(key):result[key]+=float(buff.stats[key])
 var raw:Dictionary=result.duplicate(true)
 result.max_hp=maxf(1.0,result.max_hp+(result.vitality-10.0)*2.0)
 result.max_mp=maxf(1.0,result.max_mp+(result.spirit-10.0)*2.0)
 result.physical_attack=maxf(1.0,result.physical_attack*(1.0+(result.strength-10.0)/250.0))
 result.magical_attack=maxf(1.0,result.magical_attack*(1.0+(result.intelligence-10.0)/250.0))
 result.hp_regen=maxf(0.0,result.hp_regen+(result.vitality-10.0)*0.01)
 result.mp_regen=maxf(0.0,result.mp_regen+(result.spirit-10.0)*0.02)
 for key in ["physical_crit","magical_crit","evasion","lifesteal"]:result[key]=clampf(float(result[key]),0.0,1.0)
 for key in ["status_resist","poison_resist","bleed_resist","chill_resist","stun_resist","cooldown_reduction"]:result[key]=clampf(float(result[key]),0.0,0.75)
 for key in ["attack_speed","cast_speed","move_speed","jump_power","hit_recovery"]:result[key]=clampf(float(result[key]),0.25,2.0)
 result.physical_reduction=1.0-maxf(0.01,1.0-float(result._flat_guard)/100.0)*100.0/(100.0+maxf(0.0,result.physical_defense-result._flat_guard))
 result.magical_reduction=1.0-100.0/(100.0+maxf(0.0,result.magical_defense)+maxf(0.0,result.anti_magic)*0.5)
 result._raw=raw
 return result

static func format_value(key:String,value:float) -> String:
 var kind:="integer"
 for row in FIELDS:
  if row[0]==key:kind=row[2];break
 if kind=="percent":return str(snappedf(value*100.0,0.1))+"%"
 if kind=="decimal":return str(snappedf(value,0.1))
 return str(roundi(value))

static func item_affix_lines(key:String,item:Dictionary={}) -> Array[String]:
 var result:Array[String]=[]
 var affixes:=item_affixes(key,item)
 for row in FIELDS:
  if affixes.get("stats",{}).has(row[0]):result.append("%s +%s"%[row[1],format_value(row[0],float(affixes.stats[row[0]]))])
 if affixes.has("element"):result.append({"fire":"火","ice":"冰","light":"光","dark":"暗"}.get(affixes.element,"")+"属性攻击")
 result.append_array(item_special_lines(key,item))
 return result

static func item_special_lines(key:String,item:Dictionary={}) -> Array[String]:
 var result:Array[String]=[]
 var affixes:=item_affixes(key,item)
 for trait_id in affixes.get("traits",{}):
  var description:String=TRAIT_NAMES.get(trait_id,"")
  if trait_id=="tide_cut":description="每%d次命中追加一次独立攻击伤害。"%int(affixes.traits[trait_id])
  if trait_id in ["bleed","chill"]:description=str(snappedf(float(affixes.traits[trait_id])*100.0,0.1))+"%几率："+description
  if trait_id=="trap_guard":description="机关与环境伤害降低"+str(snappedf(float(affixes.traits[trait_id])*100.0,0.1))+"%。"
  if trait_id=="break_mp":description="击破首领时恢复 %d 魔力。"%int(affixes.traits[trait_id])
  if trait_id=="first_skill":description="每个房间首次技能命中，伤害提高 %d%%。"%roundi(float(affixes.traits[trait_id])*100.0)
  if not description.is_empty():result.append(description)
 if item.get("unexplored",false):result.append(Armory.LORE)
 return result

static func damage(stats:Dictionary,target:Dictionary,raw:float,kind:String="physical",element:String="",critical:bool=false)->int:
 var attack:String="independent_attack" if kind=="fixed" else ("magical_attack" if kind=="magical" else "physical_attack")
 var baseline:float=100.0 if kind=="fixed" else maxf(1.0,float(stats.get("_base_attack",100.0)))
 var amount:float=raw*maxf(0.0,float(stats.get(attack,100.0)))/baseline
 amount*=maxf(0.0,1.0+float(stats.get("damage_bonus",0.0)))
 if critical:amount*=maxf(1.0,float(stats.get("critical_damage",1.5)))
 if kind!="fixed":
  var defense:float=maxf(0.0,float(target.get("magical_defense" if kind=="magical" else "physical_defense",0.0)))
  if kind=="magical":defense+=maxf(0.0,float(target.get("anti_magic",0.0)))*0.5
  amount*=100.0/(100.0+defense)
 if element in ELEMENTS:
  amount*=maxf(0.25,1.0+(float(stats.get(element+"_attack",0.0))-float(target.get(element+"_resist",0.0)))/100.0)
 return maxi(1,roundi(amount))

static func incoming(stats:Dictionary,raw:float,kind:String="physical",element:String="",environment:bool=false)->int:
 var defense:float=maxf(0.0,float(stats.magical_defense) if kind=="magical" else float(stats.physical_defense)-float(stats.get("_flat_guard",0.0)))
 if kind=="magical":defense+=maxf(0.0,float(stats.anti_magic))*0.5
 var amount:float=raw*(100.0/(100.0+defense) if kind!="fixed" else 1.0)
 if element in ELEMENTS:amount*=clampf(1.0-float(stats.get(element+"_resist",0.0))/100.0,0.1,2.0)
 if environment:amount*=1.0-clampf(float(stats.get("_traits",{}).get("trap_guard",0.0)),0.0,0.75)
 return maxi(1,roundi(amount))
