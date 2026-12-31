extends RefCounted
# Construction consumes actual material stages and citizen labor only.
static func lines(total:Dictionary,stock,_coin:Dictionary,_blueprint:Dictionary)->PackedStringArray:
	var rows:=PackedStringArray()
	rows.append("Construction · materials and labor only")
	rows.append("Materials · all stages")
	var ids:=total.keys()
	ids.sort()
	for id in ids:
		var need:=int(total[id])
		var available:=int(stock.available(id))
		rows.append("%s ×%d · %d available%s"%[stock.resource(id).get("name",id),need,available," · %d short"%(need-available) if need>available else ""])
	return rows
