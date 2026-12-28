#ifndef ORIGINFALL_FARM_PUBLIC_H
#define ORIGINFALL_FARM_PUBLIC_H
/* Actual native generic crop and persistent soil receipts. No species-specific
 * catalog, extra plots, manual irrigation, direct harvest or stock injection. */
#include "originai_v20.h"
#include <string.h>
typedef struct {
    uint32_t day;
    OriginAISettlementV20 site;
    OriginAIGoodsV20 stock;
    OriginAICropV20 crop;
    OriginAISoilSiteV20 soil;
    OriginAISoilSummaryV20 soil_summary;
    OriginAIEconomyTotalsV20 totals;
    OriginAIRecipeV20 recipes[4]; /* 12,13,14,6 */
} FarmPublicPage;
static const uint32_t farm_recipe_ids[]={12,13,14,6};
static uint32_t farm_collect(OriginAIWorldV20 *w,uint64_t site,FarmPublicPage *p){
    if(!w||!p||!site)return ORIGINAI_V20_INVALID;
    memset(p,0,sizeof *p);
    OriginAIPopulationV20 pop;uint32_t st=originai_v20_population(w,&pop);
    if(st)return st;
    if(pop.pending_days)return ORIGINAI_V20_BUSY;
    p->day=pop.completed_day;
    st=originai_v20_settlement(w,site,&p->site);
    if(!st)st=originai_v20_goods(w,site,&p->stock);
    if(!st)st=originai_v20_crop(w,site,&p->crop);
    if(!st)st=originai_v20_soil_site(w,site,&p->soil);
    if(!st)st=originai_v20_soil_summary(w,&p->soil_summary);
    if(!st)st=originai_v20_economy_totals(w,&p->totals);
    for(unsigned i=0;!st&&i<4;i++)st=originai_v20_recipe(w,farm_recipe_ids[i],&p->recipes[i]);
    return st;
}
#endif
