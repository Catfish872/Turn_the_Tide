extends RefCounted
## Stable keys shared by loot, recipes and save files. Precise inventory
## quantities are stored separately from saleable cargo and gear.
const Armory=preload("res://world/gear_catalog.gd")
const PIECES_PER_RECIPE:=3
const BOOK:={
 "fittings":{"name":"工匠配件","icon":"compass","rarity":1,"note":"在首领奖匣中搜取，或分解任意装备获得。"},
 "essence":{"name":"淬炼晶","icon":"stone","rarity":2,"note":"在进阶副本与地区深渊中搜取，或分解紫装及以上装备获得。"},
 "heart":{"name":"裂界结晶","icon":"opal","rarity":4,"note":"在冒险级以上的终局首领奖匣中搜取，或分解终局遗珍、史诗装备获得。"}
}
const LABELS:={"gold":"金币","iron":"精铁","shard":"深渊碎片","crest":"异界徽记"}

static func label(id:String)->String:
 return str(LABELS.get(id,BOOK.get(id,{}).get("name",id)))

static func names(counts:Dictionary)->Array[String]:
 var pieces:Array[String]=[]
 for id in counts:
  if int(counts[id])>0:pieces.append("%s %d"%[label(id),counts[id]])
 return pieces

## Discounted crafting never changes the drop resale value. Keep the named
## starter stock intact so a new profile can afford its first two pieces.
static func retail(item:Dictionary)->int:
 var band:=int(item.get("band",0))
 if item.has("band"):
  return roundi(float(item.price)*(1.35+band*.25 if item.rarity==0 else 4.75+band*.85))
 var level:=int(item.get("level",1))
 return roundi(float(item.price)*(2.25+level*.045)) if level>1 else int(item.price)

static func cost(item:Dictionary)->Dictionary:
 var level:=int(item.get("level",1))
 var rank:=int(item.rarity)
 if rank<2:return {}
 # Named endgame rewards remain direct currency exchanges, not dismantling recipes.
 if not item.has("band") and (item.has("crest") or item.has("shard")):
  return {"gold":item.price,"iron":item.get("iron",0),"shard":item.get("shard",0),"crest":item.get("crest",0)}
 var end:=level==50 and rank>=4
 var gold:=roundi(float(item.price)*(4.25 if item.has("band") else 1.60))
 if end:gold=int(item.price)+(700 if rank==4 else 1400)
 var quote:Dictionary={"gold":gold}
 var yield_per_piece:=salvage(item)
 for id in yield_per_piece:quote[id]=PIECES_PER_RECIPE*int(yield_per_piece[id])
 if end:
  quote.crest=int(item.get("crest",10 if rank==4 else 18))
  if rank==5:quote.shard=25
 return quote

static func salvage(item:Dictionary)->Dictionary:
 var rank:=int(item.rarity)
 var level:=int(item.get("level",1))
 var band:=Armory.band_for(level)
 var drops:Dictionary={"iron":1+band+rank+2*maxi(0,rank-3),"fittings":1+band+rank}
 if rank>=2:drops.essence=band+rank-1
 if level==50 and rank>=4:drops.heart=rank-3
 return drops
