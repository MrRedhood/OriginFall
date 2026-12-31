extends RefCounted
## One bounded, read-only inspection of two distinct planning owners.
## Actual delivered utilities, stock credits and service gating are not
## inferred from proposed capacity. No new save state or daily tick.
const Grid=preload("res://game/scripts/city_renewable_grid.gd")
const Sewer=preload("res://game/scripts/city_sewer_network.gd")

static func read(session,point:Array,day:int)->Dictionary:
	if session==null or not session.ready or not session.synchronized(day) or point.size()!=2:return {"ok":false,"reason":"Wait for a completed local city day."}
	if not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float) or not is_finite(float(point[0])) or not is_finite(float(point[1])) or not session.world.valid_location(point[0],point[1]):return {"ok":false,"reason":"Select a valid map location."}
	return {"ok":true,"day":day,"grid":Grid.view(session,point,day),"sewer":Sewer.planning_view(session,point,day)}

static func caption(report:Dictionary)->String:
	if not report.get("ok",false):return str(report.get("reason","Utility survey unavailable."))
	var grid:Dictionary=report.grid
	var sewer:Dictionary=report.sewer
	var lines:Array[String]=["Utility network survey · Day %d"%int(report.day),"ELECTRICITY · capacity planning only"]
	var power:=Grid.caption(grid)
	lines.append(power if not power.is_empty() else "No supported grid information at this location.")
	lines.append("WASTEWATER · readiness/prototype only")
	if sewer.is_empty():
		lines.append("No supported local route information.")
	else:
		lines.append(str(sewer.get("scope","No live sewer service.")))
		var names:={Sewer.TYPES[0]:"Bathhouse",Sewer.TYPES[1]:"Lift station",Sewer.TYPES[2]:"Treatment yard"}
		for kind in Sewer.TYPES:
			var row:Dictionary=sewer.nearby.get(kind,{})
			lines.append("%s: %s (%d nearby)"%[names[kind],"completed" if row.get("completed",false) else "no completed endpoint",int(row.get("nearby",0))])
		var route:Dictionary=sewer.get("route",{})
		lines.append("Route: "+str(route.get("reason","Potential bounded route; not installed")))
		lines.append("Actual available ceramic pipes: %d"%int(sewer.get("pipe_stock",0)))
		lines.append("Prototype limits: lift %d, raw %d, treated %d; transfer %d, treatment %d, outflow %d game units/day."%[sewer.lift_capacity,sewer.yard_capacity,sewer.finished_capacity,sewer.daily_transfer,sewer.daily_treatment,sewer.daily_outflow])
	lines.append("No delivered electricity, wastewater treatment, stock credit or service bonus is guaranteed by this inspection.")
	return "\n".join(lines)
