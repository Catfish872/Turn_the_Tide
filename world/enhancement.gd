extends RefCounted
## Gold sink, not a second item acquisition system. Levels belong to slots.
const CHANCES:=[100,100,100,100,85,75,65,55,45,35,26,20,16]
const WALLET_FEE_LIMIT:=8_000_000.0

static func chance(current:int)->float:
 if current<CHANCES.size():return float(CHANCES[maxi(0,current)])/100.0
 return maxf(.025,.16*pow(.82,minf(float(current-12),180.0)))

static func fee(current:int,slot:String)->int:
 var grade:=maxf(0.0,float(current))
 var multiplier:=1.30 if slot=="weapon" else (.86 if slot in ["bracelet","necklace","ring"] else 1.0)
 var raw:float=(72.0+18.0*grade+7.0*grade*grade)*(1.0+.14*pow(maxf(0.0,grade-4.0),1.8))*multiplier
 # The fee stays payable within the existing save wallet representation.
 return roundi(raw/(1.0+raw/WALLET_FEE_LIMIT))

static func after_failure(current:int)->int:
 if current<7:return current
 return current-(1 if current<=9 else (2 if current<=12 else 3))

static func valid_grade(value:Variant)->bool:
 # Exact integers survive the JSON reader's double representation.
 return (value is int or value is float) and is_finite(float(value)) and value>=0 and value<9007199254740991 and value==floorf(value)

static func bonus(slot:String,level:int,grade:int)->Dictionary:
 var fraction:=clampf((float(level)-1.0)/49.0,0,1)
 var g:=maxf(0.0,float(grade))
 var gain:float=g*(.72+.065*g)*lerpf(.22,1.0,fraction)
 return {"attack":gain*(8.10 if slot=="weapon" else .70),"four":gain*(.52 if slot=="weapon" else .46)}
