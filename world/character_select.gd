extends RefCounted

const HUD=preload("res://world/battle_hud.gd")
const InventorySkin=preload("res://world/inventory_skin.gd")
const Forged=preload("res://world/forged_ui.gd")
const BACKDROP=preload("res://assets/rooms/harbor_town.webp")
const SWORD_ART=preload("res://assets/knight/portrait.webp")
const SPEAR_ART=preload("res://assets/crew/straitlancer_portrait.webp")
const WINDOW:=Rect2(53,47,1174,625)
const FIGURE:=Rect2(412,129,413,447)
const INFO:=Rect2(847,129,349,447)
const CARD_ONE:=Rect2(84,178,308,89)
const CARD_TWO:=Rect2(84,281,308,89)
const PAGE_SIZE:=3
const NEW_CARD:=Rect2(235,596,166,53)
const DELETE:=Rect2(817,596,153,53)
const PREVIOUS:=Rect2(84,490,90,46)
const NEXT:=Rect2(302,490,90,46)
const DIALOG:=Rect2(392,232,496,251)
const CANCEL_DELETE:=Rect2(423,403,174,52)
const CONFIRM_DELETE:=Rect2(683,403,174,52)
const PRIMARY:=Rect2(988,596,208,53)
const TRIAL:=Rect2(762,596,208,53)
const BACK:=Rect2(84,596,132,53)


static func write(s,p:Vector2,caption:String,size:int=22,col:Color=HUD.IVORY,width:float=-1)->void:
 HUD.write(s,p,caption,size,col,width,HORIZONTAL_ALIGNMENT_LEFT,3)

static func card(s,r:Rect2,knight:bool,sub:String,selected:bool)->void:
 InventorySkin.socket(s,r,HUD.BRASS,selected)
 var badge:=Rect2(r.position+Vector2(13,13),Vector2(62,62))
 InventorySkin.socket(s,badge,HUD.BRASS,selected)
 var portrait:Texture2D=SWORD_ART if knight else SPEAR_ART
 var dims:=portrait.get_size()
 var crop:=Rect2(dims.x*.39,dims.y*.018,dims.x*.45,dims.x*.45) if knight else Rect2(dims.x*.35,dims.y*.022,dims.x*.43,dims.x*.43)
 s.draw_texture_rect_region(portrait,badge.grow(-4),crop)
 write(s,r.position+Vector2(88,36),"铁脊骑士" if knight else "赤翎枪手",24,HUD.GOLD if selected else HUD.IVORY)
 write(s,r.position+Vector2(88,65),sub,17,HUD.BONE)

static func draw(s)->void:
 s.draw_texture_rect(BACKDROP,Rect2(0,0,1280,720),false)
 InventorySkin.window(s,WINDOW)
 InventorySkin.header_rule(s,Vector2(83,112),Vector2(1196,112))
 InventorySkin.header_rule(s,Vector2(83,584),Vector2(1196,584))
 var creating:bool=s.phase=="create_character"
 var is_knight:bool=s.selected_class==1
 write(s,Vector2(85,94),"创建角色" if creating else "选择角色",32,HUD.GOLD)
 write(s,Vector2(84,155),"职业" if creating else "角色存档",18)
 var listing:Array=s.roster.ids()
 var selected=s.roster.profiles.get(s.selected_save)
 if creating:
  card(s,CARD_ONE,false,"长枪 · 轻甲",not is_knight)
  card(s,CARD_TWO,true,"巨剑 · 重甲",is_knight)
 elif listing.is_empty():
  write(s,Vector2(90,221),"还没有角色",23,HUD.BONE)
 else:
  for i in range(PAGE_SIZE):
   var index:int=s.selection_page*PAGE_SIZE+i
   if index>=listing.size():break
   var id:int=listing[index]
   var profile=s.roster.profiles[id]
   var caption:="%02d 号  ·  %d 级"%[id,profile.level()] if not profile.blocked else "%02d 号  ·  无法读取"%id
   card(s,save_card(i),profile.class_id==1,caption,id==s.selected_save)
  if listing.size()>PAGE_SIZE:
   var pages:=ceili(float(listing.size())/PAGE_SIZE)
   Forged.button(s,s.FontR,PREVIOUS,"上一页",s.selection_page>0,false,false,false,17)
   Forged.button(s,s.FontR,NEXT,"下一页",s.selection_page+1<pages,false,false,false,17)
   HUD.write(s,Vector2(174,520),"%d / %d"%[s.selection_page+1,pages],17,HUD.BONE,128,HORIZONTAL_ALIGNMENT_CENTER,3)
 InventorySkin.tray(s,FIGURE)
 if creating or selected!=null:
  var extent:=Vector2((FIGURE.size.y-12.0)/1.5,FIGURE.size.y-12.0)
  s.draw_texture_rect(SWORD_ART if is_knight else SPEAR_ART,Rect2(FIGURE.get_center()-extent*.5,extent),false)
 InventorySkin.tray(s,INFO)
 var left:=INFO.position.x+23.0
 if creating or selected!=null:
  write(s,Vector2(left,185),"铁脊骑士" if is_knight else "赤翎枪手",35,HUD.GOLD)
  write(s,Vector2(left,226),"巨剑 · 重甲" if is_knight else "长枪 · 轻甲",19,HUD.BONE)
  InventorySkin.header_rule(s,Vector2(left,252),Vector2(INFO.end.x-23,252))
  write(s,Vector2(left,293),"重剑破阵" if is_knight else "长枪追击",23)
  write(s,Vector2(left,330),"迎向来招，格挡成功即反斩。" if is_knight else "先用枪尖挑起对手，",18,HUD.BONE)
  write(s,Vector2(left,359),"以重剑横扫战线，压住群敌。" if is_knight else "再由幻影接手后续攻势。",18,HUD.BONE)
 if not str(s.selection_notice).is_empty():
  write(s,Vector2(85,565),s.selection_notice,17,HUD.GOLD,305)
 Forged.button(s,s.FontR,BACK,"返回")
 if creating:
  Forged.button(s,s.FontR,PRIMARY,"创建角色",true,true,false,false,22)
  Forged.button(s,s.FontR,TRIAL,"全技能试玩",true,false,false,false,20)
 else:
  Forged.button(s,s.FontR,NEW_CARD,"创建角色",true,false,false,false,20)
  if selected!=null:
   Forged.button(s,s.FontR,PRIMARY,"进入游戏",not selected.blocked,true,false,false,22)
   Forged.button(s,s.FontR,DELETE,"删除角色",true,false,false,false,18)
 if s.pending_delete!=0 and selected!=null:
  s.draw_rect(Rect2(0,0,1280,720),Color(0.025,0.035,0.055,0.82))
  InventorySkin.window(s,DIALOG)
  write(s,Vector2(423,285),"删除角色",28,HUD.GOLD)
  var title:="铁脊骑士" if is_knight else "赤翎枪手"
  write(s,Vector2(423,329),"%02d 号 · %s · %d 级"%[s.pending_delete,title,selected.level()],21,HUD.IVORY)
  write(s,Vector2(423,365),"此角色的进度、装备和仓库将从列表移除。",18,HUD.BONE)
  Forged.button(s,s.FontR,CANCEL_DELETE,"取消")
  Forged.button(s,s.FontR,CONFIRM_DELETE,"确认删除",true,true,false,false,20)

static func save_card(index:int)->Rect2:
 return Rect2(CARD_ONE.position+Vector2(0,index*103),CARD_ONE.size)

static func touch(s,at:Vector2)->void:
 if s.pending_delete!=0:
  if CANCEL_DELETE.has_point(at):s.pending_delete=0
  elif CONFIRM_DELETE.has_point(at):s.remove_selected_character()
  else:return
  s.play("ui_click")
  return
 var creating:bool=s.phase=="create_character"
 if creating and CARD_ONE.has_point(at):
  s.selected_class=0
  s.selection_notice=""
 elif creating and CARD_TWO.has_point(at):
  s.selected_class=1
  s.selection_notice=""
 elif NEW_CARD.has_point(at) and not creating:
  s.open_creation()
 elif BACK.has_point(at):
  s.leave_selection()
 elif PRIMARY.has_point(at) and (creating or s.selected_save!=0):
  s.enter_selected_character()
 elif TRIAL.has_point(at) and creating:
  s.start_character_trial()
 elif not creating:
  var listing:Array=s.roster.ids()
  var start:int=s.selection_page*PAGE_SIZE
  if DELETE.has_point(at) and s.selected_save!=0:
   s.pending_delete=s.selected_save
  elif PREVIOUS.has_point(at) and start>0:
   s.pick_save(int(listing[start-PAGE_SIZE]))
  elif NEXT.has_point(at) and start+PAGE_SIZE<listing.size():
   s.pick_save(int(listing[start+PAGE_SIZE]))
  else:
   for i in range(mini(PAGE_SIZE,listing.size()-start)):
    if save_card(i).has_point(at):
     s.pick_save(int(listing[start+i]))
     s.play("ui_click")
     return
   return
 else:return
 s.play("ui_click")
