extends RefCounted
## Ground-space footprints are shared by damage, pull and rendered boundary.
const RITUAL := {"size":Vector2(312,113),"peak":[32,53,74,95,119],"damage":[18,18,18,18,88],"duration":153}
const EDDY := {"size":Vector2(210,88),"peak":[13,34,55,77],"damage":[12,13,15,25],"duration":96}

var kind: String
var center: Vector2
var age := 0
var pulse := 0
var config: Dictionary
var source: int
var detached := false
var actor_p := Vector2.ZERO
var actor_face := 1

func _init(mode: String,origin: Vector2,attacker: int) -> void:
 kind=mode
 center=origin
 source=attacker
 config=RITUAL if mode=="ritual" else EDDY

func includes(p: Vector2, z: float) -> bool:
 if z>112.0 or z<0:
  return false
 return ((p-center)/(config.size as Vector2)).length_squared()<=1.0

func finished() -> bool:
 return age>=int(config.duration)

func has_pulse() -> bool:
 return pulse<config.peak.size() and age==int(config.peak[pulse])

func final_pulse() -> bool:
 return pulse==config.peak.size()-1
