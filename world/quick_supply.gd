extends RefCounted
## Keeps inventory on the profile and resource/cooldown state on the running stage.
const UI=preload("res://world/forged_ui.gd")
const BASE_MP:=120
const REGEN_TICKS:=51
const GROUP_CD:=459
const COSTS:={"launch":5,"lift":8,"skill":10,"rush":5,"eddy":17,"chase":9,"break":13,"ult":33}
const Catalog=preload("res://world/supply_catalog.gd")
const IDS=Catalog.IDS
const BOOK=Catalog.BOOK
const BUTTON_DEFENSIVE:=Rect2(105,552,286,42)
const POPUP:=Rect2(302,87,676,543)
const CLOSE:=Rect2(869,101,87,41)
const SLOTS_TOP:=191
const AUTO_HP:=Rect2(326,145,306,39)
const AUTO_MP:=Rect2(646,145,306,39)
const ITEMS_TOP:=259
const ITEM_H:=41
const ATLAS_PATH:="res://assets/equipment/supplies.webp"
static var atlas:Texture2D
static var icons:Dictionary={}

static func defaults()->Dictionary:
 return Catalog.defaults()

static func valid(raw:Variant)->bool:
 return Catalog.valid(raw)

static func buy(p,id:String)->String:
 if not BOOK.has(id) or p.level()<int(BOOK[id].level): return "等级不足"
 var next:Dictionary=p.state.duplicate(true)
 var value:Dictionary=next.get("supplies",defaults())
 if int(value.items.get(id,0))>=999:return "已达携带上限"
 if int(next.gold)<int(BOOK[id].price):return "金币不足"
 next.gold-=int(BOOK[id].price)
 value.items[id]=int(value.items.get(id,0))+1
 next.supplies=value
 return "已购买「%s」"%BOOK[id].name if p.commit(next) else "保存失败"

static func configure(p,index:int,id:String)->String:
 if not index in [0,1,2,3] or (id!="" and (not BOOK.has(id) or p.level()<int(BOOK[id].level))):return "等级不足"
 var next:Dictionary=p.state.duplicate(true)
 var value:Dictionary=next.get("supplies",defaults())
 var previous:int=value.slots.find(id) if id!="" else -1
 if previous>=0:value.slots[previous]=value.slots[index]
 value.slots[index]=id
 next.supplies=value
 return "已更新快捷栏" if p.commit(next) else "保存失败"

static func auto_enabled(value:Dictionary,group:String)->bool:
 return bool(value.get("auto",{}).get(group,false))

static func toggle_auto(p,group:String)->String:
 if group not in Catalog.AUTO_GROUPS:return ""
 var next:Dictionary=p.state.duplicate(true)
 var value:Dictionary=next.get("supplies",defaults())
 var auto:Dictionary=value.get("auto",{})
 auto[group]=not auto_enabled(value,group)
 value.auto=auto
 next.supplies=value
 if not p.commit(next):return "保存失败"
 return ("已开启" if auto[group] else "已关闭")+("自动回血" if group=="hp" else "自动回蓝")

static func can_spend(s)->bool:
 return s.phase=="fight" and not s.journey_route.is_empty() and s.exit_fade==0 and not s.loot_overlay and s.hero!=null and s.hero.hp>0

static func auto_spend(s)->void:
 if not can_spend(s):return
 var value:Dictionary=s.harbor.state.get("supplies",{})
 var hp:bool=auto_enabled(value,"hp") and s.hero.hp*4<s.hero.max_hp and int(s.supply_cooldowns.get("hp",0))==0
 var mp:bool=auto_enabled(value,"mp") and s.current_mp*4<s.max_mp and int(s.supply_cooldowns.get("mp",0))==0
 if not hp and not mp:return
 for i in 4:
  var kind:String=BOOK.get(id_at(s,i),{}).get("kind","")
  if kind=="hp" and hp and spend(s,i):hp=false
  elif kind=="mp" and mp and spend(s,i):mp=false
  if not hp and not mp:return

static func id_at(s,index:int)->String:
 var val:Dictionary=s.harbor.state.get("supplies",defaults())
 return str(val.slots[index]) if index in [0,1,2,3] else ""

static func spend(s,index:int)->bool:
 if not can_spend(s):return false
 var id:=id_at(s,index)
 if not BOOK.has(id):return false
 var item:Dictionary=BOOK[id]
 var group:String=item.kind
 var next:Dictionary=s.harbor.state.duplicate(true)
 var value:Dictionary=next.get("supplies",defaults())
 if s.harbor.level()<int(item.level) or int(value.items.get(id,0))<=0 or int(s.supply_cooldowns.get(group,0))>0:
  return false
 if group=="hp" and s.hero.hp>=s.hero.max_hp:return false
 if group=="mp" and s.current_mp>=s.max_mp:return false
 if group=="antidote" and not s.hero.timed_buffs.any(func(b):return String(b.id).begins_with("chill") or String(b.id).begins_with("poison") or String(b.id).begins_with("bleed")):return false
 value.items[id]=int(value.items[id])-1
 next.supplies=value
 if not s.harbor.commit(next):return false
 s.supply_cooldowns[group]=GROUP_CD
 match group:
  "hp":s.hero.hp=mini(s.hero.max_hp,s.hero.hp+int(item.amount))
  "mp":s.current_mp=mini(s.max_mp,s.current_mp+int(item.amount))
  "ward":s.hero.add_stat_buff("ward_tonic",{"physical_defense":float(item.amount),"magical_defense":float(item.amount)},306)
  "antidote":s.hero.clear_debuffs()
 s.supply_notice=str(item.name)
 s.supply_notice_ticks=72
 return true

static func icon(key:String)->Texture2D:
 if icons.has(key):return icons[key]
 var index:=IDS.find(key)
 if index<0 or not ResourceLoader.exists(ATLAS_PATH):return null
 if atlas==null:atlas=load(ATLAS_PATH)
 var tex:=AtlasTexture.new()
 tex.atlas=atlas
 tex.region=Rect2((index%4)*112,(index/4)*112,112,112)
 tex.filter_clip=true
 icons[key]=tex
 return tex

static func hud(s)->void:
 UI.orb(s,s.FontR,UI.HP_CENTER,s.hero.hp,s.hero.max_hp,false,s.hero.hp_trail)
 if s.journey_route.is_empty():return
 UI.orb(s,s.FontR,UI.MP_CENTER,s.current_mp,s.max_mp,true)
 var value:Dictionary=s.harbor.state.get("supplies",defaults())
 for i in 4:
  var key:=id_at(s,i)
  var item:Dictionary=BOOK.get(key,{})
  var cd:=float(s.supply_cooldowns.get(item.get("kind",""),0))/REGEN_TICKS
  UI.quick_slot(s,s.FontR,i,icon(key),int(value.items.get(key,0)),cd,not item.is_empty() and s.harbor.level()>=int(item.level))
 if s.supply_notice_ticks>0:
  UI.caption(s,s.FontR,Vector2(372,560),308,s.supply_notice,17)

static func auto_label(group:String,enabled:bool)->String:
 return "%s低于 25%% 自动用药：%s"%["生命" if group=="hp" else "法力","开" if enabled else "关"]

static func menu(s)->void:
 var value:Dictionary=s.harbor.state.get("supplies",defaults())
 s.draw_rect(Rect2(0,0,1280,720),Color("#110d18d9"))
 s.draw_rect(POPUP,Color("#211c29"))
 s.draw_rect(POPUP,Color("#92765b"),false,2.0)
 UI.caption(s,s.FontR,Vector2(327,132),240,"随身消耗品",25)
 UI.button(s,s.FontR,CLOSE,"关闭")
 var hp:bool=auto_enabled(value,"hp")
 var mp:bool=auto_enabled(value,"mp")
 UI.button(s,s.FontR,AUTO_HP,auto_label("hp",hp),true,hp,false,false,16)
 UI.button(s,s.FontR,AUTO_MP,auto_label("mp",mp),true,mp,false,false,16)
 for i in 4:
  var key:=id_at(s,i)
  UI.button(s,s.FontR,Rect2(326+157*i,SLOTS_TOP,146,49),"%d  %s"%[i+1,BOOK.get(key,{}).get("name","空")],true,s.supply_slot==i,false,false,16)
 UI.caption(s,s.FontR,Vector2(343,248),585,"先选槽位，再选择药品。相同用途的药品共用冷却。",16,UI.INACTIVE)
 for i in IDS.size():
  var key:String=IDS[i]
  var item:Dictionary=BOOK[key]
  var y:=ITEMS_TOP+ITEM_H*i
  var tex:=icon(key)
  if tex!=null:s.draw_texture_rect(tex,Rect2(328,y+2,36,36),false)
  var enabled:bool=s.harbor.level()>=int(item.level)
  var effect:String={"hp":"生命 +%d"%int(item.amount),"mp":"法力 +%d"%int(item.amount),"ward":"短时提高防御","antidote":"解除寒蚀、中毒、流血"}[item.kind]
  s.draw_string(s.FontR,Vector2(371,y+26),"%s  %d级   %s  ×%d"%[item.name,item.level,effect,int(value.items.get(key,0))],HORIZONTAL_ALIGNMENT_LEFT,377,17,UI.IVORY if enabled else UI.INACTIVE)
  UI.button(s,s.FontR,Rect2(750,y+2,99,35),"装入",enabled,true,false,false,16)
  UI.button(s,s.FontR,Rect2(860,y+2,92,35),"%d 金"%item.price,enabled and int(s.harbor.state.gold)>=int(item.price),false,false,false,16)
 UI.button(s,s.FontR,Rect2(750,591,99,31),"清空此槽",true,false,false,false,15)
 if not s.harbor_notice.is_empty():
  s.draw_string(s.FontR,Vector2(335,615),s.harbor_notice,HORIZONTAL_ALIGNMENT_LEFT,409,16,UI.IVORY)

static func menu_touch(s,at:Vector2)->void:
 if CLOSE.has_point(at) or not POPUP.has_point(at):
  s.supply_menu=false
  return
 if AUTO_HP.has_point(at) or AUTO_MP.has_point(at):
  s.harbor_notice=toggle_auto(s.harbor,"hp" if AUTO_HP.has_point(at) else "mp")
  return
 for i in 4:
  if Rect2(326+157*i,SLOTS_TOP,146,49).has_point(at):
   s.supply_slot=i
   return
 if Rect2(750,591,99,31).has_point(at):
  s.harbor_notice=configure(s.harbor,s.supply_slot,"")
 for i in IDS.size():
  var y:=ITEMS_TOP+ITEM_H*i
  if Rect2(750,y+2,99,35).has_point(at):s.harbor_notice=configure(s.harbor,s.supply_slot,IDS[i])
  elif Rect2(860,y+2,92,35).has_point(at):s.harbor_notice=buy(s.harbor,IDS[i])
