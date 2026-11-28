extends RefCounted
const HUD=preload("res://world/battle_hud.gd")
const OPEN:=Rect2(67,641,180,46)
const BOX:=Rect2(88,72,1104,574)
const CLOSE:=Rect2(1066,94,100,44)
const PREV:=Rect2(117,575,116,43)
const NEXT:=Rect2(967,575,116,43)
const GROUPS:=["music","effects","foley"]
const LABELS:=["背景音乐","战斗与搜刮","界面与脚步"]
const LINES:=18

static func tab(index:int)->Rect2:
 return Rect2(117+156*index,113,146,43)

static func get_lines(s)->PackedStringArray:
 var key:String=GROUPS[s.audio_credit_group]
 if not s.audio_credit_cache.has(key):
  var path:="res://assets/audio/%s/LICENSE-%s.txt"%[key,key]
  var result:=PackedStringArray()
  if FileAccess.file_exists(path):
   for line in FileAccess.get_file_as_string(path).split("\n"):
    var clean:=line.strip_edges().trim_prefix("## ").trim_prefix("# ").replace("**","")
    while clean.length()>98:
     var end:=clean.substr(0,98).rfind(" ")
     if end<40:end=98
     result.append(clean.substr(0,end))
     clean=clean.substr(end).strip_edges()
    result.append(clean)
  s.audio_credit_cache[key]=result
 return s.audio_credit_cache[key]

static func pages(s)->int:
 return maxi(1,ceili(get_lines(s).size()/float(LINES)))

static func draw(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#090e17df"))
 HUD.bevel(s,BOX,14,Color("#1a2230"),HUD.BRASS,1.5)
 for i in range(GROUPS.size()):s.HarborMenu.action(s,tab(i),LABELS[i],true,i==s.audio_credit_group)
 s.HarborMenu.action(s,CLOSE,"关闭")
 var lines:=get_lines(s)
 var p:int=s.audio_credit_page
 var start:=p*LINES
 for i in mini(LINES,lines.size()-start):
  HUD.write(s,Vector2(119,182+i*21),lines[start+i],16,HUD.IVORY,1042)
 s.HarborMenu.action(s,PREV,"上一页",p>0)
 var count:=pages(s)
 s.HarborMenu.action(s,NEXT,"下一页",p<count-1)
 HUD.write(s,Vector2(546,602),"%d / %d"%[p+1,count],17,HUD.BONE,190,HORIZONTAL_ALIGNMENT_CENTER)

static func touch(s,at:Vector2)->void:
 if CLOSE.has_point(at) or not BOX.has_point(at):
  s.audio_credit_open=false
  s.play("ui_cancel")
  return
 if PREV.has_point(at) or NEXT.has_point(at):
  s.audio_credit_page=clampi(s.audio_credit_page+(-1 if PREV.has_point(at) else 1),0,pages(s)-1)
  s.play("ui_click")
  return
 for i in range(GROUPS.size()):
  if tab(i).has_point(at):
   s.audio_credit_group=i
   s.audio_credit_page=0
   s.play("ui_click")
   return
