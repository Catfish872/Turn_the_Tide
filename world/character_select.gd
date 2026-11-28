extends RefCounted

const HUD=preload("res://world/battle_hud.gd")
const InventorySkin=preload("res://world/inventory_skin.gd")
const Forged=preload("res://world/forged_ui.gd")
const BACKDROP=preload("res://assets/rooms/harbor_town.webp")
const SWORD_ART=preload("res://assets/knight/portrait.webp")
const SPEAR_ART=preload("res://assets/crew/hero1.png")
const WINDOW:=Rect2(53,47,1174,625)
const FIGURE:=Rect2(412,129,413,447)
const INFO:=Rect2(847,129,349,447)
const CARD_ONE:=Rect2(84,178,308,89)
const CARD_TWO:=Rect2(84,281,308,89)
const NEW_CARD:=Rect2(84,386,308,54)
const PRIMARY:=Rect2(988,596,208,53)
const TRIAL:=Rect2(762,596,208,53)
const BACK:=Rect2(84,596,132,53)
static var spear_source:=Rect2()

static func write(s,p:Vector2,caption:String,size:int=22,col:Color=HUD.IVORY,width:float=-1)->void:
 HUD.write(s,p,caption,size,col,width,HORIZONTAL_ALIGNMENT_LEFT,3)

static func card(s,r:Rect2,knight:bool,sub:String,selected:bool)->void:
 InventorySkin.socket(s,r,HUD.BRASS,selected)
 var badge:=Rect2(r.position+Vector2(13,13),Vector2(62,62))
 InventorySkin.socket(s,badge,HUD.BRASS,selected)
 var portrait:Texture2D=SWORD_ART if knight else SPEAR_ART
 var dims:=portrait.get_size()
 var crop:=Rect2(dims.x*.39,dims.y*.018,dims.x*.45,dims.x*.45) if knight else Rect2(dims.x*.32,dims.y*.03,dims.x*.40,dims.x*.40)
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
 card(s,CARD_ONE,false,"长枪 · 轻甲" if creating else "%d 级 · 长枪"%s.spear_profile.level(),not is_knight)
 if creating or s.has_knight_profile():
  card(s,CARD_TWO,true,"巨剑 · 重甲" if creating else "%d 级 · 巨剑"%s.knight_profile.level(),is_knight)
 if not creating:
  Forged.button(s,s.FontR,NEW_CARD,"职业试玩" if s.has_knight_profile() else "创建角色")
 InventorySkin.tray(s,FIGURE)
 if is_knight:
  var extent:=Vector2(FIGURE.size.y/1.5,FIGURE.size.y)
  s.draw_texture_rect(SWORD_ART,Rect2(FIGURE.get_center()-extent*.5,extent).grow(-3),false)
 else:
  if not spear_source.has_area():spear_source=Forged.visible_source(SPEAR_ART)
  s.draw_texture_rect_region(SPEAR_ART,Forged.fit_figure(FIGURE.grow(-10),spear_source,242),spear_source,Color.WHITE,false,true)
 InventorySkin.tray(s,INFO)
 var left:=INFO.position.x+23.0
 write(s,Vector2(left,185),"铁脊骑士" if is_knight else "赤翎枪手",35,HUD.GOLD)
 write(s,Vector2(left,226),"巨剑 · 重甲" if is_knight else "长枪 · 轻甲",19,HUD.BONE)
 InventorySkin.header_rule(s,Vector2(left,252),Vector2(INFO.end.x-23,252))
 write(s,Vector2(left,293),"重剑破阵" if is_knight else "长枪追击",23)
 write(s,Vector2(left,330),"迎向来招，格挡成功即反斩。" if is_knight else "先用枪尖挑起对手，",18,HUD.BONE)
 write(s,Vector2(left,359),"以重剑横扫战线，压住群敌。" if is_knight else "再由幻影接手后续攻势。",18,HUD.BONE)
 if not str(s.selection_notice).is_empty():
  write(s,Vector2(85,527),s.selection_notice,17,HUD.GOLD,305)
 Forged.button(s,s.FontR,BACK,"返回")
 var exists:bool=not is_knight or s.has_knight_profile()
 Forged.button(s,s.FontR,PRIMARY,"创建角色" if creating and not exists else "进入游戏",true,true,false,false,22)
 if creating:Forged.button(s,s.FontR,TRIAL,"全技能试玩",true,false,false,false,20)

static func touch(s,at:Vector2)->void:
 var creating:bool=s.phase=="create_character"
 if CARD_ONE.has_point(at):
  s.selected_class=0
  s.selection_notice=""
 elif CARD_TWO.has_point(at) and (creating or s.has_knight_profile()):
  s.selected_class=1
  s.selection_notice=""
 elif NEW_CARD.has_point(at) and not creating:
  s.open_creation()
 elif BACK.has_point(at):
  s.leave_selection()
 elif PRIMARY.has_point(at):
  s.enter_selected_character()
 elif TRIAL.has_point(at) and creating:
  s.start_character_trial()
 else:return
 s.play("ui_click")
