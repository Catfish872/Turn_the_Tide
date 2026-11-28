extends RefCounted
## Draw variations only from the authored middle of a route; the entrance and
## gatekeeper brief stay fixed. This does not touch the loot roll's seed.
const TAGS:=["","侧廊","回径"]
static func variant(seed:int,room:int,total:int)->int:
 if room<=1 or room>=total: return 0
 return posmod(seed+room+room*room,3)

static func adjust(rows:Array,kind:int)->Array:
 var plan:Array=rows.duplicate(true)
 if kind==0 or plan.size()<2:
  return plan
 if kind==1:
  # Open flanks. Keep an archer at range and split the melee pressure.
  for i in plan.size():
   var spawn:Array=plan[i]
   if spawn[0]=="sentry":
    spawn[1]=1103
    spawn[2]=448 if i%2==0 else 553
   else:
    spawn[1]=648+i*126
    spawn[2]=455 if i%2==0 else 551
 elif kind==2:
  # Receding lane: the leftmost creature starts close, the last creature
  # holds the upper ledge. No extra mob or change to base rewards.
  for i in plan.size():
   var spawn:Array=plan[i]
   spawn[1]=621+i*210
   spawn[2]=531 if i==0 else (563 if i==1 else 448)
 return plan
