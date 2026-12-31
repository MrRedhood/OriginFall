extends RefCounted
## Synthetic test-only *historical schema1* opening-wallet boundary.
## Exercises retained old balances via the real migration reader; fresh
## trading-only currency in production never grants these accounts.
const Money=preload("res://game/scripts/city_citizen_money.gd")
static func restore(money,survival,careers,day:int)->bool:
	var accounts:Dictionary={};var treasury:=Money.TOTAL_CREDITS
	for person in survival.all_residents():
		var grant:int=money._opening(person,day,true)
		var row:Dictionary=money._new_account(grant)
		row.erase("tax_paid");row.erase("tax_carry");row.erase("last_tax")
		for role in Money.PAY:
			if not Money.PREVIOUS_PAY.has(role):row.paid.erase(role);row.due.erase(role)
		accounts[person.entity_id]=row;treasury-=grant
	var historical:Dictionary={"schema":1,"start_day":day,"last_day":day,"treasury":treasury,"accounts":accounts,"cases":{},"last_shifts":{},"last_totals":{}}
	return money.restore(historical,day,survival,careers)
