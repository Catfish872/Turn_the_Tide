extends RefCounted
const UI=preload("res://world/forged_ui.gd")
const Stats=preload("res://world/character_stats.gd")
const OPEN:=Rect2(1053,66,90,38)
const CLOSE:=Rect2(965,100,102,40)
const BOX:=Rect2(190,83,900,541)
const BATTLE_FIELDS=19
const COLUMN_ROWS=12

static func draw(s)->void:
 var profile:Variant=null if s.phase=="fight" and s.journey_route.is_empty() else s.harbor
 var baseline:Dictionary=Stats.snapshot(profile)
 var stats:Dictionary=s.live_character_stats() if s.phase=="fight" else baseline
 var page:int=s.stat_page
 s.draw_rect(BOX,Color("#211c29f5"))
 s.draw_rect(BOX,Color("#9e805e"),false,2.0)
 s.draw_line(Vector2(213,155),Vector2(1067,155),Color("#725947"),1,true)
 s.draw_string(s.FontR,Vector2(220,130),"人物属性",HORIZONTAL_ALIGNMENT_LEFT,164,28,UI.IVORY)
 UI.button(s,s.FontR,Rect2(420,100,151,40),"战斗属性",true,page==0)
 UI.button(s,s.FontR,Rect2(585,100,151,40),"元素与抗性",true,page==1)
 if profile!=null:
  s.draw_string(s.FontR,Vector2(752,126),"%s精通 · %d/5 件"%[profile.class_rule().mastery,int(stats.get("_mastery",0))],HORIZONTAL_ALIGNMENT_LEFT,196,16,UI.IVORY)
 UI.button(s,s.FontR,CLOSE,"关闭")
 var first:=0 if page==0 else BATTLE_FIELDS
 var count:=BATTLE_FIELDS if page==0 else Stats.FIELDS.size()-BATTLE_FIELDS
 for j in count:
  var index:=first+j
  var row:Array=Stats.FIELDS[index]
  var key:String=row[0]
  var x:=218+433*(j/COLUMN_ROWS)
  var y:=171+34*(j%COLUMN_ROWS)
  var value:Variant=stats.get(key,0)
  var ink:=UI.IVORY
  if not is_equal_approx(float(value),float(baseline.get(key,value))):
   ink=Color("#99e1bf") if float(value)>float(baseline.get(key)) else Color("#f4a18c")
  s.draw_rect(Rect2(x,y,414,32),Color("#2d2633") if j%2==0 else Color("#251f2b"))
  s.draw_string(s.FontR,Vector2(x+12,y+25),str(row[1]),HORIZONTAL_ALIGNMENT_LEFT,250,18,UI.INACTIVE)
  s.draw_string(s.FontR,Vector2(x+245,y+25),Stats.format_value(key,value),HORIZONTAL_ALIGNMENT_RIGHT,151,20,ink)
 s.draw_string(s.FontR,Vector2(224,603),"浅绿和浅红数字表示属性正在变化" if s.phase=="fight" else "更换装备后，面板会立即显示新数值。",HORIZONTAL_ALIGNMENT_LEFT,750,17,UI.INACTIVE)

static func touch(s,at:Vector2)->bool:
 if s.stat_page>=0:
  if CLOSE.has_point(at) or not BOX.has_point(at):
   s.stat_page=-1
  elif Rect2(420,100,151,40).has_point(at):
   s.stat_page=0
  elif Rect2(585,100,151,40).has_point(at):
   s.stat_page=1
  return true
 if s.phase=="fight" and OPEN.has_point(at):
  s.stat_page=0
  return true
 return false
