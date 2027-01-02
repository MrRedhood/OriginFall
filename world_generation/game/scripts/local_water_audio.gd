extends RefCounted
## Presentation only: a soft water bed requires a local authoritative
## surface-distance witness AND published, visible water geometry.
## No terrain survey, physics, camera query, extra mesh or decoder.
const HEAR_DISTANCE_M:=72.0
const MAX_GAIN:=.48

static func volume(surface:Dictionary,focus:Vector3,chunks:Dictionary)->float:
	var kind:String=str(surface.get("water",""))
	if kind in ["","outside world"] or not focus.is_finite() or bool(surface.get("climate",{}).get("freeze",false)):return 0.0
	var distance:=0.0 if kind in ["river","freshwater lake","saline lake","ocean"] else minf(float(surface.get("freshwater_distance_m",INF)),float(surface.get("coast_distance_m",INF)))
	if not is_finite(distance) or distance<0.0 or distance>=HEAR_DISTANCE_M:return 0.0
	# Published detail chunks are already bounded to 25 by the world
	# renderer; no far coarse horizon or unseen water triggers sound.
	var closest:=INF
	for holder in chunks.values():
		if not is_instance_valid(holder) or holder.is_queued_for_deletion() or not holder.is_visible_in_tree():continue
		var water:=holder.get_node_or_null("WaterSurface") as MeshInstance3D
		if not is_instance_valid(water) or water.is_queued_for_deletion() or water.mesh==null or not water.is_visible_in_tree() or water.mesh.get_surface_count()==0:continue
		# Existing rendered mesh bounds, not a generated water marker.
		# The terrain witness above prevents a remote meander's rectangular
		# mesh bounds from implying water at a dry camera position.
		var box:AABB=water.global_transform*water.mesh.get_aabb()
		var nearest:=Vector3(clampf(focus.x,box.position.x,box.end.x),clampf(focus.y,box.position.y,box.end.y),clampf(focus.z,box.position.z,box.end.z))
		closest=minf(closest,focus.distance_to(nearest))
	if closest>=HEAR_DISTANCE_M:return 0.0
	return MAX_GAIN*(1.0-maxf(distance,closest)/HEAR_DISTANCE_M)
