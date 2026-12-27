class_name OriginFallAnimalWaterVisual
extends RefCounted
## Read-only presentation policy for checked surface-swimming and bottom-
## walking assets. No water behavior, collision or resource authority.
## Fractions are approximate resting waterlines within the actual local
## rendered mesh AABB, not real-world biological measurements.
const SURFACE_WATERLINE={
	"FAU-000033":.65, # beaver
	"FAU-000034":.65, # otter
	"FAU-000035":.72, # Nile crocodile
	"FAU-000036":.72, # alligator
	"FAU-000042":.48, # frog
	"FAU-000043":.66, # salamander
	"FAU-000067":.32, # swan: raised neck stays above water
	"FAU-000071":.36, # pelican
	"FAU-000072":.40, # gull
	"FAU-000125":.66, # platypus
	"PAN-000007":.40, "PAN-000008":.40, "PAN-000013":.40, # ducks
	"PAN-000009":.31, "PAN-000014":.38, # geese
	"PAN-000022":.40, # Muscovy duck
	"PAN-000033":.66, # Sparkspine salamander
	"PAN-000043":.64, # Mossback terrapin
	"FAU-000081":.78, "FAU-000082":.80, # dolphin, orca
	"FAU-000083":.85, "FAU-000084":.85, "FAU-000085":.85, # whales
	"FAU-000109":.72, "FAU-000111":.75, "FAU-000124":.85 # seal, walrus, manatee
}
const BOTTOM_ACTION={
	"FAU-000018":"swim", # existing named bottom_walk native hippo animation
	"FAU-000112":"walk", # crab
	"FAU-000113":"walk" # lobster
}
const TRAVEL_ACTIONS=["walk","run","flee","swim"]

static func has_policy(taxon:String)->bool:
	return SURFACE_WATERLINE.has(taxon) or BOTTOM_ACTION.has(taxon)

static func visual_pose(taxon:String,depth:float,bounds:AABB,scale:float,action:String,supported:Dictionary)->Dictionary:
	# Output offset is relative to the existing projected water surface.
	# Use the actual loaded mesh and current juvenile/adult scale. Clamp
	# immersion to the existing bed; never manufacture additional depth.
	var unchanged:Dictionary={"offset_y":0.0,"action":action,"mode":"unchanged"}
	if not has_policy(taxon) or not is_finite(depth) or depth<=0.0 or not is_finite(scale) or scale<=0.0 or not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.y<=0.0:
		return unchanged
	var low:float=bounds.position.y*scale
	var height:float=bounds.size.y*scale
	var bed_offset:float=-depth-low
	if BOTTOM_ACTION.has(taxon):
		var travel:String=BOTTOM_ACTION[taxon]
		return {"offset_y":bed_offset,"action":travel if action in TRAVEL_ACTIONS and supported.has(travel) else action,"mode":"bottom"}
	var submergence:float=height*float(SURFACE_WATERLINE[taxon])
	# A shallow puddle cannot suspend a large animal. Keep grounded and
	# retain original walking/standing animation until hull immersion fits.
	if depth<submergence:
		return {"offset_y":bed_offset,"action":action,"mode":"wading"}
	var swim_allowed:bool=action in TRAVEL_ACTIONS and supported.has("swim")
	return {"offset_y":-low-submergence,"action":"swim" if swim_allowed else action,"mode":"surface"}
