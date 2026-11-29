extends RefCounted
## Pure save validation and consumable catalog; no scene or art dependencies.
const AUTO_GROUPS:=["hp","mp"]
const IDS:=["hp1","mp1","hp2","mp2","hp3","mp3","ward","antidote"]
const BOOK:={
 "hp1":{"name":"红草汁","kind":"hp","level":1,"amount":38,"price":8},
 "mp1":{"name":"凉泉剂","kind":"mp","level":1,"amount":33,"price":8},
 "hp2":{"name":"赤苔药剂","kind":"hp","level":15,"amount":79,"price":18},
 "mp2":{"name":"澄蓝药剂","kind":"mp","level":15,"amount":55,"price":18},
 "hp3":{"name":"金纹复原剂","kind":"hp","level":35,"amount":142,"price":31},
 "mp3":{"name":"幽蓝浓缩剂","kind":"mp","level":35,"amount":84,"price":31},
 "ward":{"name":"铁皮药剂","kind":"ward","level":15,"amount":14,"price":20},
 "antidote":{"name":"净霜药剂","kind":"antidote","level":25,"amount":0,"price":23}}

static func defaults()->Dictionary:
 return {"items":{"hp1":3,"mp1":3},"slots":["hp1","mp1","",""]}

static func valid(raw:Variant)->bool:
 if not raw is Dictionary or not raw.get("items") is Dictionary or not raw.get("slots") is Array or raw.slots.size()!=4:
  return false
 var auto:Variant=raw.get("auto",{})
 if not auto is Dictionary:return false
 for group in auto:
  if group not in AUTO_GROUPS or not auto[group] is bool:return false
 for id in raw.items:
  var count:Variant=raw.items[id]
  if not BOOK.has(id) or (not count is int and not count is float) or count<0 or count>999 or count!=floorf(float(count)):
   return false
 var seen:Dictionary={}
 for id in raw.slots:
  if not id is String or (id!="" and (not BOOK.has(id) or seen.has(id))):
   return false
  if id!="": seen[id]=true
 return true
