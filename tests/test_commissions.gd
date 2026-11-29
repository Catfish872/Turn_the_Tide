extends SceneTree

const P=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/harbor_menu.gd")
const Main=preload("res://main.tscn")
const SAVE="user://test-commission-board.json"
var total:=0
var failed:=0

func check(ok:bool,m:String)->void:
 total+=1
 if not ok:
  failed+=1
  printerr("FAIL: "+m)

func _initialize()->void:call_deferred("run")

func run()->void:
 DirAccess.remove_absolute(SAVE)
 var profile:=P.new(SAVE)
 var stage=Main.instantiate()
 root.add_child(stage)
 stage.set_physics_process(false)
 stage.harbor=profile
 stage.enter_harbor()
 stage.harbor_tab=0
 var ids:={}
 var seen_routes:={}
 for region in range(7):
  var rows:=P.Jobs.list_for(region)
  check(rows.size()==(6 if region in [0,1,5] else 5),"regional board includes the standalone tasks and local story-chain steps")
  check(rows.any(func(job):return job.has("chain") and (job.has("reward_gear") or job.has("reward_choices"))),"each region has a meaningful chain finale")
  for i in rows.size():
   var row:=rows[i]
   check(not str(row.get("speaker","")).is_empty(),"brief and outcome have an identified speaker")
   if row.has("route"):seen_routes[row.route]=true
   for route in row.get("lore",[]):seen_routes[route]=true
   if row.has("requires"):
    var prerequisite:=P.Jobs.by_id(row.requires)
    check(not prerequisite.is_empty() and int(prerequisite.region)==region,"prerequisite remains in the same region")
    var traversed:={}
    while not prerequisite.is_empty():
     if traversed.has(prerequisite.id):
      check(false,"commission chain cycle");break
     traversed[prerequisite.id]=true
     prerequisite=P.Jobs.by_id(str(prerequisite.get("requires","")))
   if row.has("reward_choices"):
    var slots:={}
    for item in row.reward_choices:
     check(P.ITEMS.has(item) and int(P.ITEMS[item].rarity)>=3,"higher rarity long-chain reward")
     slots[P.ITEMS[item].slot]=true
    check(slots.size()==3,"select from three distinct pieces, not all slots")
   check(not ids.has(row.id) and P.Jobs.by_id(row.id)==row and (not row.has("route") or int(P.ROUTES[row.route].get("region",0))==region),"quest id resolves to a local map")
   ids[row.id]=true
   check(HUD.MERCHANT_BODY.grow(-10).encloses(HUD.job_row(i%HUD.JOB_PAGE_SIZE)),"mobile hitboxes remain within the commission list")
   if i%HUD.JOB_PAGE_SIZE>0:check(not HUD.job_row(i%HUD.JOB_PAGE_SIZE).intersects(HUD.job_row((i-1)%HUD.JOB_PAGE_SIZE)),"commission row hitboxes never overlap")
   check(stage.FontR.get_string_size(row.name,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=303,"commission title fits list")
   check(stage.FontR.get_string_size(P.job_goal(row),HORIZONTAL_ALIGNMENT_LEFT ,-1,18).x<=566,"objective fits separate goal strip")
   for field in ["brief","after"]:
    var para:=TextParagraph.new()
    para.width=624
    para.break_flags=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
    para.add_string(row[field],stage.FontR,20)
    check(para.get_size().y<=89.0,"wrapped narrative fits above objective: "+str(row.id)+":"+field)
 for key in P.ROUTES:
  if key!="salvage":check(seen_routes.has(key),"active route has commission coverage: "+key)
 check(P.abyss_ticket_price(0)==180 and P.abyss_ticket_cost(0).iron==3 and P.abyss_ticket_price(5)==668 and P.abyss_ticket_cost(5).iron==11,"tier endpoints match fifty percent increase with integer rounding")

 check(profile.job_status("dock_manifest")=="open" and profile.job_status("dock_patrol")=="open","initial optional goals uncompleted")
 check(not profile.complete("warehouse",20,[]).is_empty(),"normal successful run")
 check(profile.job_status("dock_manifest")=="open" and profile.job_status("dock_patrol")=="open","normal clear alone does not finish either optional goal")
 check(not profile.complete("warehouse",21,[],false,0,1).is_empty(),"adventure rank successful run")
 check(profile.job_status("dock_patrol")=="ready" and profile.job_status("dock_manifest")=="open","rank tracked apart from fragment")
 check(not profile.complete("warehouse",22,[{"key":"","kind":"fragment","fragment":"warehouse"}]).is_empty(),"extract matching fragment")
 check(profile.job_status("dock_manifest")=="ready" and profile.job_status("dock_patrol")=="ready","normal replay does not reset best rank and closes recovery")
 var reloaded:=P.new(SAVE)
 check(reloaded.job_status("dock_patrol")=="ready" and reloaded.job_status("dock_manifest")=="ready","rank and recovered paper persist")
 var legacy:=profile.state.duplicate(true)
 legacy.erase("bestRank")
 check(P.valid(legacy),"old profile without rank history is accepted")
 legacy["bestRank"]={"hunt":2}
 check(not P.valid(legacy),"best rank requires recorded clear")
 var previous:=profile.state.duplicate(true)
 HUD.touch_town(stage,HUD.job_row(1).get_center())
 check(HUD.commission_index(stage,3)==1 and profile.state==previous,"selecting never claims a reward")
 HUD.touch_town(stage,HUD.JOB_CLAIM.get_center())
 check(profile.job_status("dock_manifest")=="claimed" and profile.state.gold==int(previous.gold)+54 and profile.state.iron==int(previous.iron)+1,"only selected job pays gold and material")
 HUD.touch_town(stage,HUD.JOB_CLAIM.get_center())
 check(profile.state.gold==int(previous.gold)+54 and profile.job_status("dock_patrol")=="ready","repeat tap cannot pay twice or claim another job")
 check(profile.job_status("sluice_escort")=="open","first story step opens after its initial journal commission")
 HUD.touch_town(stage,HUD.JOB_NEXT.get_center())
 check(HUD.commission_index(stage,6)==3,"next page leads to the story chain")
 HUD.touch_town(stage,HUD.job_row(1).get_center())
 check(HUD.commission_index(stage,6)==4 and profile.job_status("sluice_repair")=="locked","selected later step shows locked prerequisite")
 check(not profile.eligible("sluice_channel"),"new location cannot be entered before repairing the gate")
 profile.state.xp=P.Catalog.xp_floor(8)
 profile.state.clears.watergate=1
 profile.state.clears.hunt=1
 stage.start_adventure("warehouse",4)
 var target
 for mob in stage.mobs:
  if mob.type=="raider":target=mob;break
 check(target!=null and stage.phase=="fight","kill fixture enters the actual dungeon")
 if target!=null:target.hp=0
 stage.record_commission_defeats()
 stage.record_commission_defeats()
 check(stage.commission_run_kills.get("raider",0)==1 and profile.state.commissionKills.is_empty(),"a defeated mob is counted once, and has no persistent progress until completion")
 stage.enter_harbor()
 check(profile.state.commissionKills.is_empty(),"leaving without clearing never saves pending kills")
 check(not profile.complete("warehouse",31,[],false,0,0,0,{"raider":3,"guard":12}).is_empty(),"record first real settlement fixture")
 check(profile.job_progress(P.Jobs.by_id("sluice_escort"))=="3 / 6","wrong enemy type does not contribute")
 check(not profile.complete("watergate",33,[],false,0,0,0,{"raider":4}).is_empty() and profile.job_status("sluice_escort")=="ready","unrestricted kill task accepts matching enemies in different maps")
 check(profile.job_progress(P.Jobs.by_id("sluice_escort"))=="6 / 6","progress is capped at the target")
 profile.claim_job("sluice_escort")
 profile.state.iron=8
 P.add_material(profile.state,"fittings",3)
 var insufficient:=profile.state.duplicate(true)
 check(profile.job_status("sluice_repair")=="open" and profile.claim_job("sluice_repair").contains("还不能") and profile.state==insufficient,"material delivery requires both items and consumes nothing on failure")
 P.add_material(profile.state,"fittings",1)
 check(profile.claim_job("sluice_repair").contains("旧闸暗渠") and profile.state.iron==0 and profile.material_amount("fittings")==0,"repair delivers both materials and issues the pass")
 check(profile.eligible("sluice_channel") and HUD.TownNavigation.route_ids(0).has("sluice_channel"),"repair opens an actual dungeon node")
 check(not profile.abyss_available("sluice_channel"),"the story-specific route does not offer separate regional Abyss")
 stage.start_adventure("sluice_channel",9)
 check(stage.phase=="fight" and stage.route_length()==4 and stage.mobs.size()>1,"new map has four playable rooms")
 stage.room=stage.route_length()
 stage.spawn_wave()
 check(stage.mobs.any(func(enemy):return enemy.type=="crusher" and enemy.is_boss()),"new route spawns its promoted overseer boss")
 for mob in stage.mobs:mob.hp=0
 stage.record_commission_defeats()
 stage.finish_run()
 check(stage.phase=="journey_clear" and profile.job_status("sluice_rescue")=="ready","actual route settlement advances the final story step")
 var choices:Array=P.Jobs.by_id("sluice_rescue").reward_choices
 var slot_set:={}
 for key in choices:
  check(P.ITEMS.has(key) and int(P.ITEMS[key].rarity)==3 and int(P.ITEMS[key].level)==5,"story choice is valid pink gear at the intended level")
  slot_set[P.ITEMS[key].slot]=true
 check(choices.size()==3 and slot_set.size()==3 and not slot_set.has("weapon"),"a limited selection of three distinct slots")
 profile.state.owned.append(choices[0]) # Show an already-owned option without auto-selecting it.
 var reward_slot:String=P.ITEMS[choices[1]].slot
 var old_key: String=P.ITEMS.keys().filter(func(k):return k!=choices[1] and P.ITEMS[k].slot==reward_slot and P.ITEMS[k].rarity==0)[0]
 if not profile.state.owned.has(old_key):profile.state.owned.append(old_key)
 profile.state.equipped[reward_slot]=old_key
 var before_reward:=profile.state.duplicate(true)
 check(profile.claim_job("sluice_rescue").contains("请选择") and profile.claim_job("sluice_rescue","moon_spear").contains("请选择") and profile.state==before_reward,"missing or invalid choice never claims or pays")
 stage.enter_harbor()
 stage.harbor_tab=0
 stage.set_meta("commission_selected",5)
 HUD.touch_town(stage,HUD.JOB_CLAIM.get_center())
 check(stage.get_meta("commission_reward")=="sluice_rescue","claim opens reward selection")
 HUD.touch_town(stage,HUD.REWARD_CONFIRM.get_center())
 check(profile.state==before_reward,"confirm is inert until a player selects an item")
 HUD.touch_town(stage,HUD.reward_row(0).get_center())
 HUD.touch_town(stage,HUD.REWARD_BACK.get_center())
 check(profile.state==before_reward and stage.get_meta("commission_reward")=="","back leaves all rewards unclaimed")
 HUD.touch_town(stage,HUD.JOB_CLAIM.get_center())
 HUD.touch_town(stage,HUD.reward_row(1).get_center())
 HUD.touch_town(stage,HUD.REWARD_COMPARE.get_center())
 check(stage.harbor_compare==choices[1] and profile.compare_gear(choices[1]).equipped==old_key and not HUD.compare_rows.is_empty(),"reward opens shared comparison against the corresponding equipped slot")
 HUD.touch_town(stage,HUD.REWARD_CONFIRM.get_center())
 check(profile.state==before_reward and stage.get_meta("commission_choice")==choices[1],"comparison cannot claim the reward; closing preserves selection")
 stage.queue_redraw()
 await process_frame
 HUD.touch_town(stage,HUD.REWARD_CONFIRM.get_center())
 check(profile.job_status("sluice_rescue")=="claimed" and profile.state.owned.has(choices[1]) and not profile.state.owned.has(choices[2]),"tap confirm grants only the chosen piece")
 check(profile.gear_amount(choices[0])==1 and profile.state.equipped==before_reward.equipped and profile.state.gold==int(before_reward.gold)+620,"no duplicate or auto-equip, money is paid once")
 # Same task, different save: display, comparison and delivery share one class resolver.
 var knight_path:="user://commission_knight_%d.json"%Time.get_ticks_usec()
 var knight:=P.new(knight_path,"",1)
 check(knight.commit(before_reward.duplicate(true)),"knight uses the same completed commission fixture")
 var knight_options:Array=knight.commission_job("sluice_rescue").reward_choices
 check(knight_options[0]!=choices[0] and P.item_category(knight_options[0])=="重甲" and knight_options[2]==choices[2],"class armor changes; accessory does not")
 check(knight.claim_job("sluice_rescue",choices[0]).contains("请选择") and knight.job_status("sluice_rescue")=="ready","wrong-class reward is rejected without consuming claim")
 stage.harbor=knight
 stage.enter_harbor()
 stage.harbor_tab=0
 stage.set_meta("commission_selected",5)
 HUD.touch_town(stage,HUD.JOB_CLAIM.get_center())
 HUD.touch_town(stage,HUD.reward_row(0).get_center())
 HUD.touch_town(stage,HUD.REWARD_COMPARE.get_center())
 check(stage.harbor_compare==knight_options[0],"knight compares the heavy item actually offered")
 HUD.touch_town(stage,Vector2(913,192))
 HUD.touch_town(stage,HUD.REWARD_CONFIRM.get_center())
 var knight_reload:=P.new(knight_path,"",1)
 check(not knight_reload.blocked and knight_reload.state.commissionRewards.get("sluice_rescue")==knight_options[0] and knight_reload.state.owned.has(knight_options[0]),"heavy reward survives reload and preserves exact reward identity")
 check(knight_reload.gear_amount(choices[0])==int(choices[0] in before_reward.owned),"claim does not grant the light version")
 DirAccess.remove_absolute(knight_path)
 stage.harbor=profile
 for region in range(7):
  for job in P.Jobs.list_for(region):
   var source:Array=job.get("reward_choices",[])
   var resolved:Array=knight.commission_job(job.id).get("reward_choices",[])
   for i in source.size():
    var before:Dictionary=P.ITEMS[source[i]]
    var after:Dictionary=P.ITEMS[resolved[i]]
    check(after.slot==before.slot and after.rarity==before.rarity and after.level==before.level,"reward preserves slot, tier and level "+job.id)
    check(P.item_category(resolved[i])=="重甲" if before.slot in P.ARMOR_SLOTS else source[i]==resolved[i],"every regional reward resolves its armor group "+job.id)
 var saved_reward:=profile.state.duplicate(true)
 var old_knight:=P.new("","",1)
 check(old_knight.commit(saved_reward.duplicate(true)),"already-claimed light armor remains valid in legacy knight saves")

 check(not profile.claim_job("sluice_rescue",choices[2]).begins_with("获得") and profile.state==saved_reward,"already claimed reward cannot be paid twice or swapped")
 reload_checks(profile)
 regional_mechanics(stage)
 stage.queue_redraw()
 await process_frame
 for player in stage.audio_players:player.stop()
 stage.queue_free()
 await process_frame
 await process_frame
 DirAccess.remove_absolute(SAVE)
 print("COMMISSIONS: %d checks, %d failures"%[total,failed])
 quit(int(failed>0))

func reload_checks(profile:P)->void:
 var reopened:=P.new(SAVE)
 check(reopened.eligible("sluice_channel") and reopened.job_status("sluice_rescue")=="claimed" and reopened.state.commissionRewards.get("sluice_rescue","")=="armory_5_3_boots_light_0","story unlock and final reward survive reload")
 profile.complete("hunt",40,[{"kind":"fragment","fragment":"hunt"}])
 profile.claim_job("forest_marks")
 profile.complete("marsh",41,[],false,0,0,0,{"forest_hound":9})
 check(profile.job_progress(P.Jobs.by_id("forest_hounds"))=="0 / 6","the same monster on the wrong map never counts")
 profile.complete("hunt",42,[],false,0,0,0,{"raider":20,"forest_hound":6})
 check(profile.job_status("forest_hounds")=="ready","specified map and enemy finish the forest objective")

func regional_mechanics(stage)->void:
 var p:=P.new("")
 p.state.xp=P.Catalog.xp_floor(50)
 for route in P.ROUTES:
  if route!="sluice_channel":p.state.clears[route]=1
 p.state.claimed={"rail_payroll":true,"bridge_letter":true,"priory_ledger":true,"wagon_manifest":true,"rift_page":true,"forest_marks":true}
 stage.harbor=p
 stage.start_adventure("forge",4)
 stage.hero.p=stage.forge_props.valve
 stage.Forge.pull_valve(stage)
 stage.Forge.pull_valve(stage)
 check(stage.commission_run_feats.get("forge_vent",0)==1 and p.job_status("forge_pressure")=="open","actual valve counts once but stays pending until clear")
 stage.finish_run()
 check(stage.phase=="journey_clear" and p.job_status("forge_pressure")=="ready","valve event is saved through actual settlement")
 p.claim_job("forge_pressure")
 p.complete("furnace",7,[],false,0,0)
 check(p.job_status("forge_rollcall")=="open","normal does not satisfy the mine finale")
 p.complete("furnace",7,[],false,0,1)
 check(p.job_status("forge_rollcall")=="ready","adventure difficulty qualifies only after the prerequisite")
 for cases in [["beacon","beacon_relight","snow_watchfires","hunt"],["priory","abbey_snuff","abbey_twolights","forge"],["supply","captured_runner","front_hold_wagons","citadel"]]:
  p.complete(cases[3],9,[],false,0,0,0,{},{cases[1]:2})
  check(p.job_status(cases[2])=="open" and p.job_progress(P.Jobs.by_id(cases[2]))=="0 / 2","mechanic on wrong map does not count")
  p.complete(cases[0],10,[],false,0,0,0,{},{cases[1]:1})
  check(p.job_progress(P.Jobs.by_id(cases[2]))=="1 / 2","partial feat is visible")
  p.complete(cases[0],11,[],false,0,0,0,{},{cases[1]:1})
  check(p.job_status(cases[2])=="ready","valid map actions accumulate across completed runs")
 p.complete("abyss",12,[{"kind":"fragment","fragment":"abyss"}])
 check(p.job_progress(P.Jobs.by_id("rift_letters"))=="1 / 2","the first terminal letter alone is insufficient")
 p.complete("ordeal",13,[{"kind":"fragment","fragment":"ordeal"}],false,0,1)
 check(p.job_status("rift_letters")=="ready","terminal chain reads two distinct existing finds")
 p.claim_job("rift_letters")
 check(p.job_status("rift_final_guard")=="ready","already earned challenge credit is recognized without a replay")
 stage.enter_harbor()
 stage.harbor_tab=0
