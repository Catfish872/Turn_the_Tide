extends SceneTree
const P=preload("res://world/harbor_progress.gd")
const A=P.Armory
const Stats=preload("res://world/character_stats.gd")
const Fighter=preload("res://world/fighter.gd")
const Menu=preload("res://world/harbor_menu.gd")
const Art=preload("res://world/gear_art.gd")
const Main=preload("res://main.tscn")
var failures:Array[String]=[]
var count:=0

func check(ok:bool,what:String)->void:
 count+=1
 if not ok:failures.append(what)

func _initialize()->void:call_deferred("run")

func kit(profile:P,band:int,rank:int,material:String,variant:int,slots:Array)->void:
 var state:=profile.state.duplicate(true)
 state.equipped={}
 for s:String in slots:
  var id:=A.key(band,rank,s,"spear" if s=="weapon" else (material if s in P.ARMOR_SLOTS else "accessory"),variant)
  if not state.owned.has(id):state.owned.append(id)
  state.equipped[s]=id
 check(profile.commit(state),"setting up valid equipped items")

func class_equipment_paths()->void:
 for row in [[0,"spear","light","长枪","轻甲"],[1,"greatsword","heavy","巨剑","重甲"]]:
  var career:int=row[0]
  var profile:=P.new("","",career)
  check(profile.class_rule().weapons==[row[3]] and profile.class_rule().mastery==row[4],"equipment permission and mastery use the catalog labels")
  for band in A.LEVELS.size():
   profile.state.xp=P.Catalog.xp_floor(A.LEVELS[band])
   var stock:=profile.available_stock()
   var recipes:=profile.available_recipes()
   check(stock.all(profile.weapon_matches_class) and recipes.all(profile.weapon_matches_class),"merchant and forge never list off-class weapons")
   for slot:String in P.SLOTS:
    var kind:String=row[1] if slot=="weapon" else (row[2] if slot in P.ARMOR_SLOTS else "accessory")
    var blue:=A.key(band,1,slot,kind)
    var purple:=A.key(band,2,slot,kind)
    check(blue in stock and profile.can_wear(blue),"merchant offers the compatible blue piece "+blue)
    check(purple in recipes and profile.can_wear(purple),"forge offers the compatible purple piece "+purple)
   if band==6:
    var weapon_variant:=1 if career==0 else 0
    check(profile.recipes_for(5,1)[0]==A.key(band,5,"weapon",row[1],weapon_variant),"forge preserves existing variant or falls back to the same class weapon")
    check(profile.recipes_for(5,1)[1]==A.key(band,5,"coat",row[2],1),"alternate endgame armor is preserved")
  var authored_weapon:=A.key(6,4,"weapon","spear",1)
  check(P.reward_item_for(authored_weapon,career)==A.key(6,4,"weapon",row[1],1 if career==0 else 0),"commission weapon templates use the same variant resolver")
  check(("moon_spear" in profile.available_recipes())==(career==0),"named terminal exchange remains intact for its intended class")
  check("bulwark_coat" in profile.available_recipes(),"named armor recipes remain available without mastery")

func run()->void:
 class_equipment_paths()
 var variants:=0
 var p:=P.new("")
 var art_size:=Vector2i(112,112)
 var sheet:Image=load(Art.NEW_PATH).get_image()
 for i in Art.NEW_KEYS.size():
  var cell:=sheet.get_region(Rect2i(Vector2i(i%4,i/4)*art_size,art_size))
  check(cell.get_pixel(0,0).a==0 and cell.get_used_rect().has_area(),"new transparent icon "+Art.NEW_KEYS[i])
 for band in A.LEVELS.size():
  for rank in A.RANKS.size():
   for s:String in P.SLOTS:
    var types:Array=A.WEAPON_DATA if s=="weapon" else (A.ARMOR_DATA if s in P.ARMOR_SLOTS else [["accessory",""]])
    for material:Array in types:
     var id:=A.key(band,rank,s,material[0])
     var item:Dictionary=P.ITEMS.get(id,{})
     check(not item.is_empty() and item.slot==s and item.level==A.LEVELS[band] and item.rarity==rank and item.affixes.stats.size()>0,"full category/slot/rank coverage "+id)
     check(item.art in Art.KEYS or item.art in Art.NEW_KEYS,"every new item uses a painted icon "+id)
     if rank>=2:
      var other:=A.key(band,rank,s,material[0],1)
      if P.ITEMS.has(other):
       variants+=1
       check(P.ITEMS[other].affixes!=item.affixes,"same-rarity alternative is mechanically different: "+other)
  var shop:=p.state.duplicate(true)
  shop.xp=P.Catalog.xp_floor(A.LEVELS[band])
  check(p.commit(shop),"shop profile advances to band")
  var listings:Array=[]
  for page in p.stock_page_count():
   var rack:=p.available_stock(page)
   check(rack.size()<=P.STOCK_PAGE_SIZE,"merchant pages stay inside panel")
   listings.append_array(rack)
  for rank in [0,1]:
   for s:String in P.SLOTS:
    var expected:=A.key(band,rank,s,"spear" if s=="weapon" else ("light" if s in P.ARMOR_SLOTS else "accessory"))
    check(expected in listings and p.can_wear(expected),"merchant has every class compatible white/blue slot")
 check(variants>=300,"purple+ includes hundreds of sidegrade choices")
 var shelf:=P.new("")
 var loot_stats:Array=[]
 for rank in range(3):
  var equips:=0
  var rare:=0
  var king_floors:=true
  var reachable:={}
  for route in ["warehouse","hunt","rail","bridge","priory","citadel","rift"]:
   for seed in 512:
    for row in shelf.chest_loot(route,seed,2,0,false,false,rank,[]):
     if row.kind!="gear":continue
     equips+=1
     rare+=int(row.rarity>=2)
     if row.key.begins_with("armory_"):
      var item:Dictionary=P.ITEMS[row.key]
      reachable[item.slot]=true
      check(item.level==A.LEVELS[A.band_for(P.ROUTES[route].level)],"drop belongs to current level band")
    if rank==2 and P.abyss_route_supported(route):
     king_floors=king_floors and shelf.abyss_chest_loot(route,seed,2,[]).any(func(row):return row.kind=="gear" and row.rarity>=2)
  check(king_floors and reachable.size()==P.SLOTS.size(),"all slots can drop and King local Abyss floor remains")
  loot_stats.append([equips,rare])
 check(loot_stats[0][0]<loot_stats[1][0] and loot_stats[1][0]<loot_stats[2][0] and loot_stats[0][1]<loot_stats[1][1] and loot_stats[1][1]<loot_stats[2][1],"higher difficulty improves chance of equipment and of high-rarity draw")
 var invisible:=A.key(6,5,"weapon","staff")
 check(not p.can_wear(invisible) and P.equip_effect_lines(invisible).has(A.LORE),"unreleased class weapon is exchangeable loot but not wearable by Red Plume")
 var e:=A.key(6,4,"coat","light")
 check(p.available_recipes().has(e),"existing endgame currency gives a deterministic route to the new class set")
 kit(p,6,4,"light",0,["coat","trousers","shoulder"])
 var pressure:=Stats.snapshot(p)
 check(pressure._mastery==3 and pressure._traits.break_mp==12.0 and pressure._skills=={"rapid_thrust":.15,"tide_dash":.15},"three matching light armor pieces grant class mastery and specific ground combo boosts")
 kit(p,6,4,"light",1,["coat","trousers","shoulder"])
 var air:=Stats.snapshot(p)
 check(air._traits.dodge_rush>0.0 and air._skills.has("sky_chase") and not air._skills.has("rapid_thrust"),"alternate graduation kit powers air combos and successful dodges")
 kit(p,6,4,"heavy",0,P.ARMOR_SLOTS)
 var heavy:=Stats.snapshot(p)
 kit(p,6,4,"cloth",0,P.ARMOR_SLOTS)
 var cloth:=Stats.snapshot(p)
 kit(p,6,4,"plate",0,P.ARMOR_SLOTS)
 var plate:=Stats.snapshot(p)
 kit(p,6,4,"leather",0,P.ARMOR_SLOTS)
 var leather:=Stats.snapshot(p)
 check(heavy._mastery==0 and cloth._mastery==0 and plate._mastery==0 and leather._mastery==0 and heavy.physical_defense>cloth.physical_defense and cloth.cast_speed>heavy.cast_speed and plate.magical_defense>heavy.magical_defense and leather.move_speed>heavy.move_speed,"the five material families produce different effective sheets")
 check(heavy.strength>heavy.intelligence and leather.strength>leather.intelligence and cloth.intelligence>cloth.strength and plate.intelligence>plate.strength,"armor profiles follow physical and magic primary attributes")
 var covered_accessories:=0
 var covered_armor:=0
 for key in P.ITEMS:
  var item:Dictionary=P.ITEMS[key]
  var stats:Dictionary=Stats.item_affixes(key,item).get("stats",{})
  if A.ACCESSORY_RESISTANCES.has(item.slot):
   covered_accessories+=1
   check(not item.has("hp") and not item.has("guard") and stats.max_mp>0 and stats.magical_defense>0 and A.ACCESSORY_RESISTANCES[item.slot].all(func(resist):return float(stats.get(resist,0))>0.0),"accessory has mana, magic defense and unique status resistances: "+key)
  elif item.slot in P.ARMOR_SLOTS:
   covered_armor+=1
   check(int(item.get("hp",0))>0 and stats.physical_defense>0 and stats.get(A.armor_primary(P.item_category(key)),0)>0,"armor supplies health, physical defense and its primary attribute: "+key)
 check(covered_accessories>100 and covered_armor>100,"legacy and generated families covered")
 var jewelry_profile:=P.new("")
 var before_jewelry:=Stats.snapshot(jewelry_profile)
 for slot in A.ACCESSORY_RESISTANCES:
  jewelry_profile.state.equipped[slot]=A.key(A.band_for(25),3,slot,"accessory")
 var after_jewelry:=Stats.snapshot(jewelry_profile)
 check(after_jewelry.max_hp==before_jewelry.max_hp and after_jewelry.max_mp>165 and after_jewelry.magical_defense>before_jewelry.magical_defense,"a midgame jewelry set affects the real sheet and grants no health")
 check(Stats.incoming(after_jewelry,100,"magical")<Stats.incoming(before_jewelry,100,"magical") and after_jewelry.bleed_resist>0.0,"accessory defense and resistance are effective")
 check(P.gear_loot("brass_ring").description.contains("魔力") and not P.gear_loot("brass_ring").description.contains("生命"),"old item advertises the new stats")
 var save:="user://saves/armory_test_%d.json"%Time.get_ticks_usec()
 var recorded:=P.new(save)
 var ready:=recorded.state.duplicate(true)
 ready.xp=P.Catalog.xp_floor(50)
 ready.clears.citadel=1
 check(recorded.commit(ready) and not recorded.complete("abyss",398,[P.gear_loot(invisible)]).is_empty(),"future class item travels through normal loot and extraction")
 check(P.new(save).state.owned.has(invisible) and recorded.sell_gear(invisible)>0,"future class item survives reload and can sell")
 DirAccess.remove_absolute(save)
 var s=Main.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.harbor=p
 check(Menu.comparison_effects(s,e).any(func(row):return "连刺" in row),"comparison exposes actual named skill effect")
 s.phase="fight"
 s.room=4
 s.current_mp=0
 s.max_mp=120
 s.hero=Fighter.new(1,"hero",Vector2(250,510),200)
 var foe:=Fighter.new(2,"warden",Vector2(320,510),1000)
 var raw:=Stats.blank()
 raw._skills=pressure._skills
 raw._traits={"first_skill":.08,"break_mp":12.0,"dodge_rush":1.0}
 s.hero.combat_stats=raw
 s.hero.start("pike1")
 check(s.player_stat_damage(s.hero,foe,100.0)==100,"first skill bonus does not apply to basic attacks")
 s.hero.start("rapid_thrust")
 check(s.player_stat_damage(s.hero,foe,100.0)==123 and s.player_stat_damage(s.hero,foe,100.0)==115,"first skill proc and named set skill boost are actually applied")
 s.room+=1
 check(s.player_stat_damage(s.hero,foe,100.0)==123,"first skill proc re-arms in the next room")
 s.damage_poise(foe,120)
 s.damage_poise(foe,120)
 check(foe.is_broken() and s.current_mp==12,"a real boss break grants the correct amount of MP once")
 var prior:float=s.live_character_stats().move_speed
 s.hero.start("dodge")
 s.reward_dodge()
 var buffed:Dictionary=s.live_character_stats()
 check(is_equal_approx(float(buffed.move_speed)-prior,.12) and is_equal_approx(float(buffed.hit_recovery)-1.0,.16),"successful dodge affix updates live character stats")
 s.queue_free()
 await process_frame
 print("GEAR CATALOG ",P.ITEMS.size()," total items, ",variants," alternate variants, ",count," checks, ",failures.size()," failures; draw/rare by rank ",loot_stats)
 for err in failures:printerr("FAIL: ",err)
 quit(int(not failures.is_empty()))
