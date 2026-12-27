extends SceneTree
const World=preload("res://planet_world.gd")
const Atlas=preload("res://planet_atlas_catalog.gd")
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var c:=Atlas.new()
	var t:=Time.get_ticks_usec()
	if not c.bind_world(w):quit(1);return
	var bind_usec:=Time.get_ticks_usec()-t
	var ocean_usec:=[]
	for i in range(1,4):
		t=Time.get_ticks_usec()
		var d:=c.detail("OCN-%04d"%i)
		if d.is_empty():quit(1);return
		ocean_usec.append(Time.get_ticks_usec()-t)
	var observations:Array[Dictionary]=[]
	for text in ["peak","deposit","forest","mardell","salt lake","nonexistent-text"]:
		var q:=c.begin_query(text)
		var elapsed:Array[int]=[]
		var total_usec:=0
		while not q.done:
			t=Time.get_ticks_usec()
			var state:=c.scan_step(q,Atlas.UI_CHUNK_LIMIT,Atlas.UI_TIME_LIMIT_USEC)
			var micro:=Time.get_ticks_usec()-t
			if not state.ok:quit(1);return
			elapsed.append(micro);total_usec+=micro
		elapsed.sort()
		t=Time.get_ticks_usec()
		var p:=c.page(q,0,24)
		var page_usec:=Time.get_ticks_usec()-t
		if not p.ok:quit(1);return
		observations.append({"query":text,"records_examined":q.end-q.start,"matching":p.total,"scan_chunks":elapsed.size(),"total_search_usec":total_usec,"chunk_p50_usec":elapsed[int(elapsed.size()*.50)],"chunk_p95_usec":elapsed[mini(elapsed.size()-1,int(elapsed.size()*.95))],"chunk_max_usec":elapsed.back(),"page_usec":page_usec,"packed_result_payload_bytes":q.matches.size()*4})
	print(JSON.stringify({"host_only":true,"bind_usec":bind_usec,"ocean_detail_usec":ocean_usec,"records":c.count(),"max_query_records_per_chunk":Atlas.UI_CHUNK_LIMIT,"ui_time_guard_usec":Atlas.UI_TIME_LIMIT_USEC,"max_page_rows":Atlas.MAX_PAGE_SIZE,"max_matching_index_payload_bytes":Atlas.TOTAL*4,"queries":observations}))
	quit(0)
