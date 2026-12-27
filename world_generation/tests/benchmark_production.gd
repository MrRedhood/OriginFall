extends SceneTree
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var data=Catalog.new()
	if not data.valid:quit(1);return
	for n in [100,1000,2048]:
		var e=Production.new(data)
		if not e.credit_external("oak_log",n*10,"fixture:inventory"):quit(1);return
		var start:=Time.get_ticks_usec()
		for i in range(n):
			if not e.start("split_oak_log","job:%05d"%i,"BLD-000133",["wood.basic"],2,"Stone Age","station:%05d"%i):quit(1);return
		var create_us:=Time.get_ticks_usec()-start
		start=Time.get_ticks_usec();var calls:Array[int]=[]
		while true:
			var t:=Time.get_ticks_usec()
			var result=e.advance_budget(2,64)
			calls.append(Time.get_ticks_usec()-t)
			if result.complete:break
		var work_us:=Time.get_ticks_usec()-start
		calls.sort()
		if e.available("green_firewood")!=n*8 or not e.audit().valid:quit(1);return
		start=Time.get_ticks_usec()
		var json:=JSON.stringify(e.snapshot())
		var save_us:=Time.get_ticks_usec()-start
		start=Time.get_ticks_usec()
		var restored=Production.new(data)
		if not restored.restore(JSON.parse_string(json)) or restored.snapshot()!=e.snapshot():quit(1);return
		var load_us:=Time.get_ticks_usec()-start
		print(JSON.stringify({"jobs":n,"budget":64,"calls":calls.size(),"create_ms":create_us/1000.0,"work_ms":work_us/1000.0,"p50_ms":calls[ceili(calls.size()*.50)-1]/1000.0,"p95_ms":calls[ceili(calls.size()*.95)-1]/1000.0,"max_ms":calls.back()/1000.0,"save_ms":save_us/1000.0,"load_ms":load_us/1000.0,"save_bytes":json.to_utf8_buffer().size(),"hash":json.sha256_text(),"green_firewood":e.available("green_firewood"),"audit":true}))
	quit(0)
