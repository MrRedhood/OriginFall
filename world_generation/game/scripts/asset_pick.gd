class_name OriginFallAssetPick
extends RefCounted
## A one-shot read-only bounds query for visible scene objects. AABB hit is
## intentionally approximate; no hidden asset, unrendered candidate, or collider
## consumes resources or changes selection-authoritative simulation.
static func distance(origin:Vector3,direction:Vector3,bounds:AABB,xf:Transform3D)->float:
	if not origin.is_finite() or not direction.is_finite() or direction.is_zero_approx() or absf(xf.basis.determinant())<.0000001:return INF
	var inv:=xf.affine_inverse()
	var local_origin:=inv*origin
	var local_direction:Vector3=inv.basis*direction
	var result:Variant=bounds.intersects_ray(local_origin,local_direction)
	if result==null:return INF
	var world_hit:Vector3=xf*result
	var d:float=(world_hit-origin).dot(direction.normalized())
	return d if d>=0 else INF

static func nearest(origin:Vector3,direction:Vector3,candidates:Array)->Dictionary:
	var selected:Dictionary={}
	var best:=INF
	for row in candidates:
		var d:=distance(origin,direction,row.bounds,row.transform)
		if d<best:
			best=d;selected=row
	return selected
