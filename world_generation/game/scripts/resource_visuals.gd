class_name OriginFallResourceVisuals
extends RefCounted
## Exact canonical asset/resource icon view, no stock mutation or implicit
## ownership. Only verified material-specific mappings are returned.
const DATA="res://game/data/resource_icon_bindings.json"
const ROOT="res://game/resource_icons/"
var index:Dictionary={}
var _cache:Dictionary={}
var order:Array[String]=[]
func _init()->void:
	var v=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if v is Dictionary and v.get("schema")==1:index=v

func _texture(row:Dictionary)->Texture2D:
	if row.is_empty():return null
	var name:String=row.get("pack","")
	if not index.get("packs",{}).has(name) or name.get_file()!=name:return null
	if not _cache.has(name):
		if not ResourceLoader.exists(ROOT+name):return null
		var texture:=ResourceLoader.load(ROOT+name,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		if texture==null:return null
		while order.size()>=2:_cache.erase(order.pop_front())
		_cache[name]=texture
	order.erase(name);order.append(name)
	var rect:Array=row.get("rect",[])
	if rect.size()!=4:return null
	var region:=Rect2(float(rect[0]),float(rect[1]),float(rect[2]),float(rect[3]))
	var img:Texture2D=_cache[name]
	if region.size.x<=0 or region.size.y<=0 or not Rect2(Vector2.ZERO,img.get_size()).encloses(region):return null
	var result:=AtlasTexture.new();result.atlas=img;result.region=region;return result

func asset_icon(id:String)->Texture2D:
	id=preload("res://game/scripts/campus_catalog.gd").visual_id(id)
	return _texture(index.get("assets",{}).get(id,{}))

func resource_icon(id:String)->Texture2D:
	return _texture(index.get("resources",{}).get(id,{}))

func resource_visual(id:String)->Dictionary:
	return index.get("resources",{}).get(id,{}).duplicate(true)
