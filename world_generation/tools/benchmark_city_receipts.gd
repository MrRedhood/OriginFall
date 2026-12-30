extends SceneTree
## Development-only isolated ledger benchmark, not a city/Android workload.
## Every explicit QA source unit is conserved by actual external + consumed
## reservation receipts. Measure the existing limit without dropping history.
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var catalog=Catalog.new()
	var stock=Production.new(catalog)
	if not catalog.valid:printerr("Invalid current catalog");quit(1);return
	var before_memory:=OS.get_static_memory_usage()
	var begin:=Time.get_ticks_msec()
	var pairs:int=stock.MAX_RECEIPTS/2
	var completed:=0
	var duplicate_errors:=false
	var atomic_water_refused:=false
	for i in pairs:
		if not stock.credit_external("oak_branch",2 if i==0 else 1,"fixture:cap:source:"+str(i)):break
		if i==pairs-1:
			# Exactly one receipt remains, so atomic two-receipt rainwater
			# transfer must be refused with no inventory or ledger changes.
			var before_water:=stock.inventory_snapshot()
			atomic_water_refused=not stock.credit_external_reserved("rainwater",1,"utility:rain:123:manual:1","raw-water-tank:123:1") and stock.last_error.contains("receipt limit") and stock.inventory_snapshot()==before_water and stock.reservation("raw-water-tank:123:1").is_empty()
		if not stock.reserve_inputs({"oak_branch":1},"fixture:cap:consume:"+str(i)) or not stock.consume_reservation("fixture:cap:consume:"+str(i)):break
		if i==0:
			duplicate_errors=not stock.credit_external("oak_branch",1,"fixture:cap:source:0") and stock.last_error.contains("Duplicate") and not stock.reserve_inputs({"oak_branch":1},"fixture:cap:consume:0") and stock.last_error.contains("Duplicate")
		completed+=1
	var append_ms:=Time.get_ticks_msec()-begin
	var live_memory:=OS.get_static_memory_usage()
	var audit_start:=Time.get_ticks_msec()
	var valid:bool=stock.audit().valid
	var audit_ms:=Time.get_ticks_msec()-audit_start
	var stock_before:=stock.inventory_snapshot()
	var refused_external:bool=not stock.credit_external("oak_branch",1,"fixture:cap:overflow") and stock.last_error.contains("receipt limit")
	var refused_reserved:bool=not stock.reserve_inputs({"oak_branch":1},"fixture:cap:overflow-reservation") and stock.last_error.contains("receipt limit")
	var mutation_free:bool=stock.inventory_snapshot()==stock_before and stock.audit().valid
	var snapshot_start:=Time.get_ticks_msec()
	var payload:=JSON.stringify(stock.snapshot(),"",true,true)
	var serialize_ms:=Time.get_ticks_msec()-snapshot_start
	var bytes:=payload.to_utf8_buffer().size()
	var parse_start:=Time.get_ticks_msec()
	var data=JSON.parse_string(payload)
	var parsed_ms:=Time.get_ticks_msec()-parse_start
	var restored=Production.new(catalog)
	var restore_start:=Time.get_ticks_msec()
	var restored_ok:bool=data is Dictionary and restored.restore(data) and restored.audit().valid and restored.inventory_snapshot()==stock_before
	var restore_ms:=Time.get_ticks_msec()-restore_start
	var result:Dictionary={"engine":Engine.get_version_info().string,"os":OS.get_name(),"scope":"isolated development stock/consumption receipts; not physical Android or city workload","pairs":completed,"records":completed*2,"remaining_units":stock.available("oak_branch"),"append_ms":append_ms,"audit_ms":audit_ms,"serialize_ms":serialize_ms,"parse_ms":parsed_ms,"restore_and_audit_ms":restore_ms,"production_snapshot_bytes":bytes,"live_ledger_static_bytes_delta":live_memory-before_memory,"engine_static_bytes_after_restore":OS.get_static_memory_usage(),"duplicate_error_preserved":duplicate_errors,"one_slot_atomic_water_refused":atomic_water_refused,"cap_external_refused":refused_external,"cap_reservation_refused":refused_reserved,"mutation_free":mutation_free,"audit_valid":valid,"restore_valid":restored_ok,"state_sha256":payload.sha256_text()}
	print("CITY_RECEIPT_CAP_BENCHMARK ",JSON.stringify(result))
	quit(0 if completed==pairs and stock.available("oak_branch")==1 and valid and refused_external and refused_reserved and mutation_free and duplicate_errors and atomic_water_refused and restored_ok else 1)
