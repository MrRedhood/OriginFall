extends RefCounted
const Coin=preload("res://game/scripts/city_citizen_money.gd")

# The stock ledger excludes reservations. Use the unmodified blueprint for
# money and the selected, upgraded stages for quantities, just like placement.
static func lines(total:Dictionary,stock,coin:Dictionary,blueprint:Dictionary)->PackedStringArray:
	var rows:=PackedStringArray()
	if coin.get("active",false):
		var cost:=Coin.building_price(blueprint)
		var balance:=int(coin.get("public_balance",0))
		rows.append("OriginCoin · %d needed · %d available%s"%[cost,balance," · %d short"%(cost-balance) if cost>balance else ""])
	else:
		rows.append("OriginCoin · free until currency research, then %d"%Coin.building_price(blueprint))
	rows.append("Materials · all stages")
	var ids:=total.keys()
	ids.sort()
	for id in ids:
		var need:=int(total[id])
		var available:=int(stock.available(id))
		rows.append("%s ×%d · %d available%s"%[stock.resource(id).get("name",id),need,available," · %d short"%(need-available) if need>available else ""])
	return rows
