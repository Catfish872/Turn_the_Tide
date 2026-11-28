extends RefCounted
## Optional jobs acknowledge work already done. Never require a second clear.
const RECORDS:=[
 {"id":"port_lights","region":0,"route":"watergate","name":"让港口重新亮灯","brief":"米拉把两箱药留在码头。开了水闸，船今晚才靠得了岸。","after":"从这儿能看见靠岸的船。药箱第一批下货，等天亮就往村里送。","task":"通关铜冠水闸","gold":64,"iron":1},
 {"id":"forest_track","region":1,"route":"wolf_den","name":"替猎人找回来路","brief":"林子里的铃没人敢再去取。猎王倒下后，他们就能回去收队。","after":"老猎人等到了铃声。他把另一条猎道留给你，下回不必再绕沼地。","task":"通关猎王洞","gold":105,"iron":2},
 {"id":"iron_shift","region":2,"route":"furnace","name":"让夜班矿工回家","brief":"炉压顶到了红线，人在门外都能听见炉壳响。先让炉心停下来。","after":"矿工把名字划掉了。明天轮到空炉开工，不必再让人下到里面。","task":"通关封炉","gold":120,"iron":3},
 {"id":"cliff_track","region":3,"route":"avalanche","name":"重走旧道","brief":"走北坡的人还没回来。清出旧道，守烽营会派人进山找。","after":"坡上点了三盏灯。守烽营说，归队的人远远就能看见。","task":"通关雪崩旧道","gold":132,"iron":3},
 {"id":"abbey_letters","region":4,"route":"cathedral","name":"把钟楼里的信带回来","brief":"有封信从开战前就在钟楼里。她还在等，不管信上写了什么。","after":"她把信翻到最后一面才拆开。封蜡还完整，她一直以为已经等不到了。","task":"通关无钟大教堂","gold":142,"iron":3},
 {"id":"front_wagons","region":5,"route":"supply","name":"别让车队过去","brief":"守军缺粮，今天只有这一批车能进城。拦下来，城里就握不住那面旗。","after":"哨兵刚换了班，城墙上那面旗没升起来。今夜他们得先找一口吃的。","task":"通关辎重路","gold":152,"iron":4},
 {"id":"rift_gate","region":6,"route":"ordeal","name":"封住最后一道裂口","brief":"守门人回来后一句话也不肯说。只求我别把新的信送去那头。","after":"封口把传进来的声响一并截断了。料理好损坏的装备，前线才准备重新开门。","task":"通关破界试炼","gold":210,"iron":5}
]

static func for_region(region:int)->Dictionary:
 return RECORDS[region] if region>=0 and region<RECORDS.size() else {}

static func by_id(key:String)->Dictionary:
 for row in RECORDS:
  if row.id==key: return row
 return {}
