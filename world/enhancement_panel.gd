extends RefCounted
const HUD=preload("res://world/battle_hud.gd")
const SkinUI=preload("res://world/inventory_skin.gd")
const Buttons=preload("res://world/forged_ui.gd")
const PANEL:=Rect2(149,107,982,508)
const CLOSE:=Rect2(992,126,111,45)
const EXECUTE:=Rect2(857,536,245,49)

static func slot_rect(index:int)->Rect2:
 return Rect2(177+float(index%3)*137.0,207+floori(index/3.0)*86.0,128,74)

static func open(s)->void:
 s.set_meta("enhancement_open",true)
 s.set_meta("enhancement_slot","weapon")
 s.set_meta("enhancement_notice","")

static func show(s)->bool:
 return s.harbor_tab==2 and bool(s.get_meta("enhancement_open",false))

static func close(s)->void:
 s.set_meta("enhancement_open",false)

static func draw(s)->void:
 var p=s.harbor
 var slot:String=s.get_meta("enhancement_slot","weapon")
 SkinUI.window(s,PANEL)
 HUD.write(s,Vector2(178,161),"装备强化",32,HUD.GOLD)
 SkinUI.header_rule(s,Vector2(177,178),Vector2(1102,178))
 Buttons.button(s,s.FontR,CLOSE,"关闭")
 for i in p.SLOTS.size():
  var name:String=p.SLOTS[i]
  var r:=slot_rect(i)
  var equipped:bool=p.state.equipped.has(name)
  var label:String="%s  +%d"%[p.SLOT_NAMES[i],p.enhancement_level(name)] if equipped else p.SLOT_NAMES[i]+" · 空"
  Buttons.button(s,s.FontR,r,label,equipped,name==slot,false,false,17)
 var q:Dictionary=p.enhancement_quote(slot)
 var left:=Vector2(616,219)
 SkinUI.tray(s,Rect2(594,200,509,308))
 if q.is_empty():
  HUD.write(s,left+Vector2(0,25),"先穿戴一件装备",23,HUD.IVORY)
  HUD.write(s,left+Vector2(0,63),"强化等级跟随部位，更换装备不会清零。",17,HUD.BONE)
  return
 var item:String=p.ITEMS[q.item].name
 HUD.write(s,left+Vector2(0,25),item,23,HUD.IVORY,463)
 HUD.write(s,left+Vector2(0,68),"+%d  →  +%d"%[q.level,int(q.level)+1],30,HUD.GOLD)
 HUD.write(s,left+Vector2(0,108),"已累计：物攻、魔攻各 +%.1f，四维各 +%.1f"%[q.bonus.attack,q.bonus.four],18,HUD.IVORY,463)
 HUD.write(s,left+Vector2(0,135),"成功后再加：物攻、魔攻各 +%.1f，四维各 +%.1f"%[q.next_bonus.attack-q.bonus.attack,q.next_bonus.four-q.bonus.four],17,HUD.JADE,463)
 HUD.write(s,left+Vector2(0,173),"金币 %d     成功率 %.1f%%"%[q.fee,q.chance*100.0],20,HUD.GOLD)
 HUD.write(s,left+Vector2(0,210),"失败降至 +%d，装备不会损坏。"%q.failed if int(q.failed)<int(q.level) else "失败保留当前等级，装备不会损坏。",18,HUD.BONE)
 HUD.write(s,left+Vector2(0,245),"持有 %d 金币"%p.state.gold,17,HUD.BONE)
 HUD.write(s,Vector2(177,503),"强化跟随部位；装备级别越高，加成越足。",16,HUD.BONE,407)
 HUD.write(s,Vector2(177,566),str(s.get_meta("enhancement_notice","")),18,HUD.GOLD,641)
 Buttons.button(s,s.FontR,EXECUTE,"消耗金币强化",int(p.state.gold)>=int(q.fee),true,false,false,20)

static func touch(s,at:Vector2)->void:
 if CLOSE.has_point(at) or not PANEL.has_point(at):
  close(s)
  return
 var p=s.harbor
 for i in p.SLOTS.size():
  if slot_rect(i).has_point(at) and p.state.equipped.has(p.SLOTS[i]):
   s.set_meta("enhancement_slot",p.SLOTS[i])
   s.set_meta("enhancement_notice","")
   return
 if EXECUTE.has_point(at):
  var slot:String=s.get_meta("enhancement_slot","weapon")
  s.set_meta("enhancement_notice",p.improve(slot))
  s.play("ui_click")
