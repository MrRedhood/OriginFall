extends RefCounted
## One bounded, read-only inspection of two distinct planning owners.
## Actual delivered utilities, stock credits and service gating are not
## inferred from proposed capacity. No new save state or daily tick.
const Grid=preload("res://game/scripts/city_renewable_grid.gd")
const Sewer=preload("res://game/scripts/city_sewer_network.gd")

static func read(session,point:Array,day:int)->Dictionary:
	if session==null or not session.ready or not session.synchronized(day) or point.size()!=2:return {"ok":false,"reason":"Wait for a completed local city day."}
	if not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float) or not is_finite(float(point[0])) or not is_finite(float(point[1])) or not session.world.valid_location(point[0],point[1]):return {"ok":false,"reason":"Select a valid map location."}
	var installed:Dictionary={}
	if session.commissioned_power!=null and not session.commissioned_power.route.is_empty():
		var hub:Dictionary=session.construction.get_instance(str(session.commissioned_power.route.hub))
		if not hub.is_empty() and session.world.distance_m(point[0],point[1],float(hub.lat),float(hub.lon))<=512.0:
			installed=session.commissioned_power.view(str(hub.id))
	return {"ok":true,"day":day,"grid":Grid.view(session,point,day),"sewer":Sewer.planning_view(session,point,day),"commissioned_power":installed}

static func caption(report:Dictionary)->String:
	if not report.get("ok",false):return str(report.get("reason","Utility survey unavailable."))
	var grid:Dictionary=report.grid
	var sewer:Dictionary=report.sewer
	var lines:Array[String]=["Utility network survey · Day %d"%int(report.day),"ELECTRICITY · capacity planning only"]
	var power:=Grid.caption(grid)
	lines.append(power if not power.is_empty() else "No supported grid information at this location.")
	var installed:Dictionary=report.get("commissioned_power",{})
	if installed.get("ok",false):
		var state:="retired" if installed.retired else "history full; service paused" if installed.exhausted else "commissioned"
		lines.append("ACTUAL LOCAL FEEDER · "+state)
		var record:Dictionary=installed.record
		if not record.is_empty():lines.append("Recorded day %d: generated %d · delivered %d · losses %d · reserve now %d"%[int(record.day),int(record.generation),int(record.delivered),int(record.feeder_loss)+int(record.wire_loss),int(installed.reserve)])
		else:lines.append("Paid installation complete. No recorded workday delivery yet.")
		lines.append("Only the connected sawmill receives actual game energy; select the transformer for repair/retirement controls.")
	lines.append("WASTEWATER · route availability")
	if sewer.is_empty():
		lines.append("No supported local route information.")
	else:
		lines.append(str(sewer.get("scope","No live sewer service.")))
		var names:={Sewer.TYPES[0]:"Bathhouse",Sewer.TYPES[1]:"Lift station",Sewer.TYPES[2]:"Treatment yard"}
		for kind in Sewer.TYPES:
			var row:Dictionary=sewer.nearby.get(kind,{})
			lines.append("%s: %s (%d nearby)"%[names[kind],"completed" if row.get("completed",false) else "no completed endpoint",int(row.get("nearby",0))])
		var route:Dictionary=sewer.get("route",{})
		lines.append("Route: "+str(route.get("reason","Local route within reach")))
		lines.append("Actual available ceramic pipes: %d"%int(sewer.get("pipe_stock",0)))
		lines.append("Network limits: lift %d, raw %d, treated %d; transfer %d, treatment %d, outflow %d game units/day."%[sewer.lift_capacity,sewer.yard_capacity,sewer.finished_capacity,sewer.daily_transfer,sewer.daily_treatment,sewer.daily_outflow])
	lines.append("No delivered electricity, wastewater treatment, stock credit or service bonus is guaranteed by this inspection.")
	return "\n".join(lines)
