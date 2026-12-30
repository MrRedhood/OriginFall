import json
from pathlib import Path
# Order is left-to-right, top-to-bottom in the supplied visual boards.
women=[
("emerald_wrap_dress","wrap",(15,75,48),30,"long01"),
("ivory_blouse_denim","casual",(232,218,190),25,"ponytail01"),
("red_gold_sari","sari",(126,18,30),44,"long01"),
("navy_business_suit","business",(20,33,61),31,"ponytail01"),
("yellow_floral_sundress","floral",(227,163,32),24,"long01"),
("plum_salwar_kameez","salwar",(87,35,69),48,"ponytail01"),
("black_ruched_dress","wrap",(20,18,22),26,"long01"),
("rust_jumpsuit","jumpsuit",(157,72,45),27,"ponytail01"),
("teal_gold_sari","sari",(15,82,92),42,"long01"),
("white_tee_olive_cargo","cargo",(230,226,214),25,"ponytail01"),
("blue_gold_lehenga","lehenga",(28,48,109),23,"long01"),
("coral_tiered_dress","tiered",(198,89,72),34,"long01"),
("brown_jacket_dark_denim","jacket",(103,61,39),32,"long01"),
("lavender_anarkali","anarkali",(147,110,167),28,"braid01"),
("burgundy_evening_gown","gown",(101,12,39),40,"long01"),
("denim_shirt_dress","shirt_dress",(45,77,111),26,"ponytail01"),
("mustard_gold_sari","sari",(194,130,21),49,"ponytail01"),
("sage_blouse_cream_pleats","pleated",(215,197,166),30,"long01"),
("red_business_suit","business",(154,24,37),35,"ponytail01"),
("midnight_beaded_evening_gown","gown",(23,31,77),37,"long01"),
]
elders=[
("navy_belted_wrap","wrap",(22,40,98),64,"bob02"),
("wine_one_shoulder_gown","gown",(116,17,39),68,"short03"),
("emerald_wrap","wrap",(14,76,48),61,"ponytail01"),
("champagne_satin_jumpsuit","jumpsuit",(204,177,137),66,"short03"),
("plum_velvet_dress","wrap",(75,16,53),70,"bob02"),
("black_formal_jumpsuit","jumpsuit",(24,23,24),62,"short02"),
("red_draped_headwrap_gown","headwrap",(127,23,38),69,"short04"),
("blue_chiffon_dress","tiered",(23,49,103),72,"bob01"),
("emerald_maxi_braid","gown",(12,83,53),63,"braid01"),
("teal_brooch_wrap","wrap",(17,87,96),67,"bob02"),
("purple_belted_jumpsuit","jumpsuit",(89,39,111),74,"ponytail01"),
("black_formal_gown","gown",(19,18,20),71,"long01"),
]
men=[
("doctor",29,"male_casualsuit06",(96,143,177),"male_elegantsuit01",(232,233,229)),
("chef",46,"male_casualsuit04",(103,36,45),"male_casualsuit01",(232,229,220)),
("firefighter",38,"male_casualsuit06",(28,29,31),"male_worksuit01",(133,97,54)),
("teacher",62,"male_casualsuit01",(213,194,148),"male_elegantsuit01",(83,68,56)),
("farmer",48,"male_casualsuit06",(206,205,189),"male_casualsuit01",(182,163,127)),
("pilot",27,"male_casualsuit06",(27,28,29),"male_elegantsuit01",(229,230,227)),
("mechanic",34,"male_casualsuit04",(151,134,100),"male_worksuit01",(30,59,92)),
("police_officer",39,"male_casualsuit06",(78,83,47),"male_elegantsuit01",(162,132,87)),
("construction_engineer",42,"male_casualsuit01",(68,83,100),"male_worksuit01",(45,66,91)),
("lawyer",55,"male_casualsuit01",(109,33,48),"male_elegantsuit01",(21,21,24))
]
out=[]
for grp,rows in [("F",women),("E",elders)]:
 for i,(name,style,col,age,hair) in enumerate(rows,1):
  out.append(dict(identity=f"NPC-{grp}{i:02}",id=f"OFST-NPC-{grp}{i:02}-A",sex="female",age=age,design=name,style=style,color=col,hair=hair,elder=grp=="E",seed=(100 if grp=="F" else 300)+i))
for i,(role,age,casual,cc,uniform,uc) in enumerate(men,1):
 for mode,style,col in [("casual",casual,cc),("work",uniform,uc)]:
  out.append(dict(identity=f"NPC-M{i:02}",id=f"OFST-NPC-M{i:02}-{mode.upper()}",sex="male",age=age,design=f"{role}_{mode}",style=style,color=col,role=role,outfit=mode,elder=age>=60,seed=500+i,hair=["short02","short04","short01","short03","short02","short01","short03","short04","short02","short03"][i-1]))
assert len(out)==52 and len({r["identity"] for r in out})==42 and len({r["id"] for r in out})==52
Path(__file__).with_name("npc_reference_roster.json").write_text(json.dumps(out,indent=2)+"\n")
