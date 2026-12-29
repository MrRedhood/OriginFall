extends SceneTree
## Run in the isolated staged project AFTER optimize_preview_texture_imports.py
## --verify-only. ResourceLoader opens the actual .etc2.ctex directly, not an
## editor remap that might choose S3TC on host. This is format/mipmap proof,
## not a physical GPU memory measurement.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2:
		printerr("ETC2_RESOURCE_QA needs input and output report paths.")
		quit(2)
		return
	var source:=FileAccess.open(args[0],FileAccess.READ)
	if source==null:
		printerr("Missing verified Python texture manifest.")
		quit(2)
		return
	var decoded:Variant=JSON.parse_string(source.get_as_text())
	if not decoded is Dictionary or decoded.get("phase")!="verified_actual_etc2_files" or not decoded.get("textures") is Array:
		printerr("Unexpected texture report schema.")
		quit(2)
		return
	var decoded_rows:Array=decoded.textures
	var results:Array[Dictionary]=[]
	var failures:Array[String]=[]
	var seen:Dictionary={}
	var allowed_formats:=[Image.FORMAT_ETC2_R11,Image.FORMAT_ETC2_R11S,Image.FORMAT_ETC2_RG11,Image.FORMAT_ETC2_RG11S,
		Image.FORMAT_ETC2_RGB8,Image.FORMAT_ETC2_RGBA8,Image.FORMAT_ETC2_RGB8A1,Image.FORMAT_ETC2_RA_AS_RG]
	for row in decoded_rows:
		if not row is Dictionary:
			failures.append("Malformed row")
			continue
		var archive_path:String=str(row.get("archive_required_path",""))
		if not archive_path.begins_with("assets/.godot/imported/") or not archive_path.ends_with(".etc2.ctex") or archive_path.contains("..") or seen.has(archive_path):
			failures.append("Invalid/duplicate compressed texture path: "+archive_path)
			continue
		seen[archive_path]=true
		var path:="res://"+archive_path.substr(7)
		var texture:=ResourceLoader.load(path,"CompressedTexture2D",ResourceLoader.CACHE_MODE_IGNORE) as CompressedTexture2D
		if texture==null:
			failures.append("Could not open actual ETC2 resource: "+path)
			continue
		var image:=texture.get_image()
		if image==null:
			failures.append("Could not inspect actual texture image: "+path)
			continue
		var format:=image.get_format()
		var w:=image.get_width()
		var h:=image.get_height()
		var expected_mips:=0
		var size:=maxi(w,h)
		while size>1:
			size>>=1
			expected_mips+=1
		var valid:=image.is_compressed() and allowed_formats.has(format) and image.get_mipmap_count()==expected_mips
		# Imported outer texture dimensions must be the exact authored values;
		# block-compression payload can pad internally.
		valid=valid and texture.get_width()==int(row.get("width",-1)) and texture.get_height()==int(row.get("height",-1))
		if not valid:
			failures.append("Unexpected format/mips/shape: %s format=%d mips=%d/%d shape=%dx%d" % [path,format,image.get_mipmap_count(),expected_mips,w,h])
		results.append({"path":archive_path,"format":format,"compressed":image.is_compressed(),"mipmap_count":image.get_mipmap_count(),
			"width":w,"height":h,"outer_width":texture.get_width(),"outer_height":texture.get_height(),"ctex_bytes":int(row.get("actual_etc2_ctex_bytes",0))})
		image=null
		texture=null
	var output:=FileAccess.open(args[1],FileAccess.WRITE)
	if output==null:
		printerr("Cannot write actual-resource ETC2 receipt.")
		quit(2)
		return
	output.store_string(JSON.stringify({"schema":1,"status":"pass" if failures.is_empty() and not results.is_empty() else "fail",
		"renderer":RenderingServer.get_current_rendering_method(),"actual_resources":results.size(),"failures":failures,
		"engine_version":Engine.get_version_info().string,"textures":results,
		"scope":"Actual Godot loaded ETC2 compressed image format and full mip chain; not physical Android memory residency."},"\t"))
	output.flush()
	for error in failures:
		printerr(error)
	print("ETC2_RESOURCE_QA textures=",results.size()," failures=",failures.size())
	quit(0 if failures.is_empty() and results.size()==decoded_rows.size() and not results.is_empty() else 1)
