extends SceneTree
## Isolated actual typed production ledger. Not a complete world or physical
## device benchmark. Uses identical payload in separate old/new processes.
const Session=preload("res://game/scripts/independent_session.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var legacy:=OS.get_cmdline_user_args().has("--legacy")
	var ledger=Production.new(Catalog.new())
	if not ledger.credit_external("oak_log",100,"fixture:stream-logs"):quit(1);return
	for i in 10000:
		var id:="BUILDJOB-bench:%05d"%i
		if not ledger.start("split_oak_log",id,"BLD-000133",["wood.basic"],1,"Stone Age","fixture:stream-station") or not ledger.cancel(id):quit(1);return
	for i in 20000:
		var id:="fixture:stream-reservation:%05d"%i
		if not ledger.reserve_inputs({"oak_log":1},id) or not ledger.release_reservation(id):quit(1);return
	for i in ledger.receipt_capacity_remaining()-10000:
		if not ledger.credit_external("oak_branch",1,"fixture:stream-credit:%05d"%i):quit(1);return
	if not ledger.audit().valid:quit(1);return
	var data:Dictionary={"ledger":ledger.snapshot(),"note":"Explicit typed ledger benchmark: échappé \" \\ 🌍 घर\n".repeat(200)}
	var counts:Dictionary=ledger.ledger_capacity_counts()
	var payload:=JSON.stringify(data,"",true,true)
	# Old writer retained the detached entire data graph through writing.
	if not legacy:data.clear()
	var filename:="user://qa_save_envelope_benchmark.json"
	var mem_before:=OS.get_static_memory_usage();var peak_before:=OS.get_static_memory_peak_usage()
	var elapsed_begin:=Time.get_ticks_usec()
	var file=FileAccess.open(filename,FileAccess.WRITE)
	if file==null:quit(1);return
	var code:="ok"
	if legacy:
		if payload.to_utf8_buffer().size()>Session.MAX_PAYLOAD:quit(1);return
		var envelope:=JSON.stringify({"sha256":payload.sha256_text(),"payload":payload})
		if envelope.to_utf8_buffer().size()>Session.MAX_ENVELOPE:quit(1);return
		if not file.store_string(envelope):code="stage_write_failed"
		file.flush()
		if file.get_error()!=OK:code="stage_write_failed"
		file.close()
		data.clear();envelope=""
	else:
		var meta:=Session._save_payload_meta(payload)
		if meta.code!="ok":quit(1);return
		code=Session._write_payload_envelope(file,payload,meta.sha256)
		file.flush()
		if file.get_error()!=OK:code="stage_write_failed"
		file.close()
	var elapsed:=Time.get_ticks_usec()-elapsed_begin
	var peak_after:=OS.get_static_memory_peak_usage()
	if code!="ok":quit(1);return
	file=FileAccess.open(filename,FileAccess.READ)
	var file_size:int=file.get_length();file.close()
	print("SAVE_ENVELOPE_BENCHMARK ",JSON.stringify({"legacy":legacy,"receipts":counts.receipts,"jobs":counts.jobs,"payload_bytes":payload.to_utf8_buffer().size(),"file_bytes":file_size,"payload_sha256":payload.sha256_text(),"file_sha256":FileAccess.get_sha256(filename),"elapsed_us":elapsed,"static_before_bytes":mem_before,"static_peak_before_bytes":peak_before,"static_peak_after_bytes":peak_after},"",true,true))
	# Same historical envelope decoder, then actual typed stock restore.
	var read:=Session._read_verified_payload(filename)
	var restored=Production.new(ledger.catalog)
	var valid:bool=read.code=="payload" and restored.restore(read.data.ledger) and restored.audit().valid and restored.snapshot()==ledger.snapshot()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))
	print("SAVE_ENVELOPE_BENCHMARK verified=",valid)
	quit(0 if valid else 1)
