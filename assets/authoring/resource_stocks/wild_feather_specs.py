"""Exact visual identity only; no wildlife population or inventory logic."""
import os
from pathlib import Path
OUT=Path(__file__).resolve().parents[3]
QA=Path(os.environ.get("ORIGINFALL_WILD_FEATHER_QA_DIR",str(OUT/"qa/wild_feather_stock"))).resolve()
QA.mkdir(parents=True,exist_ok=True)
AID='PRS-000203'
RID='wild_bird_feather'
BASE='Wild_Bird_Feather_Stock'
NAME='Wild bird feather'
ICON='wild_bird_feather_stock_icon.png'
