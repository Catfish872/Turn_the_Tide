extends SceneTree
const Stage=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const Stats=preload("res://world/character_stats.gd")
const Enhance=preload("res://world/enhancement.gd")
var errors:=0
var count:=0
func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
 count+=1
 if not ok:
  errors+=1
  printerr("FAIL: "+label)

func run()->void:
 var p:=P.new("")
 var state:=p.state.duplicate(true)
 state.gold=2400
 check(p.commit(state),"early fixture savings")
 check(p.buy("dock_spear").begins_with("已") and p.level()==1,"first tier equipment is available")
 var s=Stage.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process(false)
 s.enter_harbor()
 s.harbor=p
 var menu=s.HarborMenu
 s.hero.p=menu.station_position(2,0)
 menu.interact(s,2)
 check(s.harbor_tab==2,"early town blacksmith accessible")
 menu.touch_town(s,menu.ENHANCEMENTS.get_center())
 check(menu.ForgePanel.show(s),"early panel accessible through normal interaction")
 var base:=Stats.snapshot(p)
 var gold:int=p.state.gold
 var iron:int=p.state.iron
 var fee:int=p.enhancement_quote("weapon").fee
 menu.touch_town(s,menu.ForgePanel.EXECUTE.get_center())
 check(p.state.gold==gold-fee and p.state.iron==iron and p.enhancement_level("weapon")==1,"touch spends only displayed gold")
 var gained:=Stats.snapshot(p)
 check(gained.physical_attack>base.physical_attack and gained.magical_attack>base.magical_attack,"equipped attack increases")
 for k:String in ["strength","intelligence","vitality","spirit"]:check(gained[k]>base[k],"boosted "+k)
 check(gained._base_attack==base._base_attack,"damage baseline stays unchanged")
 check(Stats.damage(gained,Stats.blank(),1000)>Stats.damage(base,Stats.blank(),1000),"combat uses new physical attack")
 check(Stats.damage(gained,Stats.blank(),1000,"magical")>Stats.damage(base,Stats.blank(),1000,"magical"),"combat uses new magical attack")
 check(Enhance.bonus("weapon",1,4).attack<8 and Enhance.bonus("weapon",50,4).attack>30,"low-level gains stay modest")
 var mid:Dictionary=Enhance.bonus("weapon",25,10)
 var mid_next:Dictionary=Enhance.bonus("weapon",25,11)
 check(absf(float(mid.attack)-66.8)<0.05,"level 25 +10 gets about 67 attack with original balance")
 check(absf(float(mid.four)-4.3)<0.15 and absf(float(mid_next.attack-mid.attack)-10.2)<0.3,"four attributes and next-rank increase are scaled")
 var item_key:=P.Armory.key(P.Armory.band_for(25),2,"weapon","spear")
 var mid_profile:=P.new("")
 mid_profile.state.owned=[item_key]
 mid_profile.state.equipped.weapon=item_key
 var mid_base:=Stats.snapshot(mid_profile)
 mid_profile.state.enhancements={"weapon":10}
 var mid_sheet:=Stats.snapshot(mid_profile)
 check(int(P.ITEMS[item_key].level)==25 and absf(float(mid_sheet.spirit-mid_base.spirit)-float(mid.four))<.0001,"real level 25 item uses the new four attributes")
 check(mid_sheet.physical_attack-mid_base.physical_attack>mid.attack and Stats.damage(mid_sheet,Stats.blank(),1000)>Stats.damage(mid_base,Stats.blank(),1000),"new attack enters both actual sheet and damage")
 check(mid_profile.enhancement_quote("weapon").bonus==mid,"panel and combat get the same cumulative bonuses")
 check(Enhance.bonus("weapon",50,11).attack-Enhance.bonus("weapon",50,10).attack>Enhance.bonus("weapon",50,5).attack-Enhance.bonus("weapon",50,4).attack,"growth accelerates")
 menu.touch_town(s,menu.ForgePanel.CLOSE.get_center())
 check(not menu.ForgePanel.show(s),"close modal does not modify equipment")
 check(p.buy("dock_boots").begins_with("已") and p.improve("boots",99).begins_with("强化成功"),"non-weapon gear works at level one")
 var poor:=p.state.duplicate(true)
 poor.gold=0
 check(p.commit(poor),"zero funds fixture")
 var fingerprint:=JSON.stringify(p.state)
 check(p.improve("weapon",99).contains("金币不足") and JSON.stringify(p.state)==fingerprint,"unaffordable rolls have no side effects")
 var path:="user://saves/amp_test_%d.json"%Time.get_ticks_usec()
 var durable:=P.new(path)
 var late:=p.state.duplicate(true)
 late.gold=2000000
 late.forge.weapon=7
 late.enhancements.erase("weapon")
 late.pity.weapon=2
 check(durable.commit(late),"old slot grades and pity load without a migration lock")
 var reopened:=P.new(path)
 var prev:int=reopened.state.gold
 var q:=reopened.enhancement_quote("weapon")
 check(reopened.improve("weapon",99).contains("降至 +6") and reopened.enhancement_level("weapon")==6 and reopened.state.gold==prev-q.fee,"failed +8 loses one, ignoring former pity")
 check(reopened.state.equipped.weapon=="dock_spear" and reopened.state.owned.has("dock_spear"),"equipped and owned item survives downgrade")
 check(reopened.state.forge.weapon==7 and reopened.state.pity.weapon==2,"fallback build still sees a valid original save")
 var high:=reopened.state.duplicate(true)
 high.enhancements.weapon=15
 check(reopened.commit(high) and reopened.improve("weapon",0).begins_with("强化成功"),"no +10 or +15 gameplay cap")
 check(P.new(path).enhancement_level("weapon")==16,"high grade saves and reloads")
 check(reopened.improve("weapon",99).contains("降至 +13") and P.new(path).enhancement_level("weapon")==13,"tail failure downgrades without losing item")
 for grade in range(4,41):
  check(Enhance.fee(grade,"weapon")>Enhance.fee(grade-1,"weapon") and Enhance.chance(grade)<=Enhance.chance(grade-1),"fee/probability progression "+str(grade))
 DirAccess.remove_absolute(path)
 s.free()
 print("ENHANCEMENT ",count," checks, ",errors," failures")
 quit(1 if errors else 0)
