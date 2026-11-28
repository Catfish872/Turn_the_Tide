extends RefCounted
## Economy tests model a player recovering the terminal chest, not automatic loot.
static func recover_terminal(profile,route:String,seed_value:int,detour:=false,captures:=0,difficulty:=0)->Dictionary:
 var rows:Array=profile.chest_loot(route,seed_value,5,0,false,true,difficulty,[],0,detour,captures)
 var bag:Array=[]
 var gold:=0
 for row in rows:
  if row.kind=="coin":
   assert(profile.collect_coins(row.amount))
   gold+=int(row.amount)
  elif row.kind in ["material","ticket","shard","crest"] or (row.kind=="gear" and row.key==profile.boss_gear(route,seed_value,difficulty)):
   bag.append(row)
 var result:Dictionary=profile.complete(route,seed_value,bag,detour,captures,difficulty)
 if not result.is_empty():result.gold=gold
 return result

static func search_all(s)->bool:
 var old:Vector2=s.hero.p
 s.hero.p=s.search_point()
 s.begin_search()
 if not s.loot_overlay:
  s.hero.p=old
  return false
 for i in 1200:s.HarborMenu.Salvage.tick_grid(s)
 for row in s.loot_source.duplicate():
  s.take_loot(row.id)
 s.close_loot()
 s.hero.p=old
 return true
