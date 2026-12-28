"""Exact verified canonical seed stock reference identities, no game authority."""
import os
from pathlib import Path
OUT=Path(__file__).resolve().parents[3]
QA=Path(os.environ.get("ORIGINFALL_SEED_STOCK_QA_DIR",str(OUT/"qa/botanical_seed_stocks"))).resolve()
QA.mkdir(parents=True,exist_ok=True)
SPECS={
 'PRS-000201': {
   'resource_id':'nettle_seed','plant_id':'PLT-000042','name':'Nettle seed stock',
   'canonical_name':'Nettle seed','canonical_source':'Nettle; Nitrogen-rich temperate soils',
   'habitat':'Nitrogen-rich temperate soils','base':'Nettle_Seed_Stock',
   'icon':'nettle_seed_stock_icon.png','style':'nettle','seed':201773,
   'description':'A shallow rough-carved wooden gathering dish with a dense mound of tiny flattened oval tan and olive-brown seed forms, subtle lighter shell variations and real raised seed silhouettes.',
 },
 'PRS-000202': {
   'resource_id':'plantain_herb_seed','plant_id':'PLT-000061','name':'Plantain herb seed stock',
   'canonical_name':'Plantain herb seed','canonical_source':'Plantain herb; Temperate meadows',
   'habitat':'Temperate meadows','base':'Plantain_Herb_Seed_Stock',
   'icon':'plantain_herb_seed_stock_icon.png','style':'plantain','seed':202919,
   'description':'A modest folded flax-colored cloth with a separate mound of minute deep chestnut, dark-brown elongated seed forms and subtle longitudinal shell grooves; this is the herb Plantain, not banana fruit.',
 }
}
CANONICAL_USE='Herbal trade, aromatic goods, botanical research or manufacturing; no automatic medical benefit'
