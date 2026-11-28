extends RefCounted
## Stable keys shared by loot, recipes and save files. Precise inventory
## quantities are stored separately from saleable cargo and gear.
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
 var major:bool=item.slot in ["weapon","coat"]
 var band:=int(item.get("band",0))
 var end:=level==50 and rank>=4
 if end:
  return {"gold":int(item.price)+(300 if rank==4 else 700),"iron":22 if rank==4 else 42,
   "fittings":10 if rank==4 else 18,"essence":9 if rank==4 else 16,
   "heart":2 if rank==4 else 5,"crest":int(item.get("crest",10 if rank==4 else 18)),
   "shard":0 if rank==4 else 25}
 return {"gold":roundi(float(item.price)*3.25),"iron":7+band+int(major),
  "fittings":3+int(major),"essence":1+band/2+int(major)}

static func salvage(item:Dictionary)->Dictionary:
 var rank:=int(item.rarity)
 var level:=int(item.get("level",1))
 var drops:Dictionary={"iron":1+level/15+rank/2,"fittings":1+rank/2}
 if rank>=2:drops.essence=1+(rank-2)/2
 if level==50 and rank>=4:drops.heart=rank-3
 return drops
