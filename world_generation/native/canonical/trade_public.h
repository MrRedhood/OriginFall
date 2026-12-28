#ifndef ORIGINFALL_TRADE_PUBLIC_H
#define ORIGINFALL_TRADE_PUBLIC_H
/* Bounded public material transactions; no private motives, assigned work,
 * prices, market, contact-memory dump or independent resource owner. */
#include "originai_v20.h"
#include <string.h>
#define TRADE_RECENT_CAP 8u
typedef struct {
    uint64_t id;uint32_t present,age,health,raw[6],goods[15];
    int32_t x,y;
} TradeResident;
typedef struct {
    uint32_t day,occupied,barter_count,cargo_count,barter_rows,cargo_rows;
    OriginAIAutoBarterSummaryV20 auto_barter;
    OriginAICargoAutonomyV20 auto_cargo;
    OriginAIDemandCargoSummaryV20 demand;
    OriginAICargoTotalsV20 totals;
    TradeResident actor,peer;
    OriginAIBarterV20 barter[TRADE_RECENT_CAP];
    OriginAICargoV20 cargo[TRADE_RECENT_CAP];
} TradePublicPage;
static uint32_t trade_resident(OriginAIWorldV20 *w,uint64_t id,TradeResident *r){
    memset(r,0,sizeof *r);if(!id)return ORIGINAI_V20_OK;
    OriginAIEntityV20 e;uint32_t st=originai_v20_entity(w,id,&e);
    if(st==ORIGINAI_V20_INVALID)return ORIGINAI_V20_OK;
    if(st)return st;
    if(e.life!=ORIGINAI_V3_ALIVE||e.species_kind!=ORIGINAI_V3_HUMAN||e.age_years<18)return ORIGINAI_V20_OK;
    OriginAIGoodsV20 goods;st=originai_v20_personal_goods(w,id,&goods);
    if(st)return st;
    r->id=id;r->present=1;r->age=e.age_years;r->health=e.health;r->x=e.x;r->y=e.y;
    memcpy(r->raw,e.inventory,sizeof r->raw);memcpy(r->goods,goods.amounts,sizeof r->goods);
    return ORIGINAI_V20_OK;
}
static uint32_t trade_collect(OriginAIWorldV20 *w,uint64_t actor,uint64_t peer,TradePublicPage *out){
    if(!w||!out)return ORIGINAI_V20_INVALID;
    memset(out,0,sizeof *out);
    OriginAIPopulationV20 pop;uint32_t st=originai_v20_population(w,&pop);
    if(st)return st;
    if(pop.pending_days)return ORIGINAI_V20_BUSY;
    out->day=pop.completed_day;
    OriginAISettlementLifecycleCountsV20 counts;
    st=originai_v20_settlement_lifecycle_counts(w,&counts);
    if(st)return st;
    out->occupied=counts.occupied;
    if(!(st=originai_v20_barter_count(w,&out->barter_count)))st=originai_v20_cargo_count(w,&out->cargo_count);
    if(!st)st=originai_v20_auto_barter_summary(w,&out->auto_barter);
    if(!st)st=originai_v20_cargo_autonomy(w,&out->auto_cargo);
    if(!st)st=originai_v20_demand_cargo_summary(w,&out->demand);
    if(!st)st=originai_v20_cargo_totals(w,&out->totals);
    if(!st)st=trade_resident(w,actor,&out->actor);
    if(!st)st=trade_resident(w,peer,&out->peer);
    if(st)return st;
    out->barter_rows=out->barter_count<TRADE_RECENT_CAP?out->barter_count:TRADE_RECENT_CAP;
    out->cargo_rows=out->cargo_count<TRADE_RECENT_CAP?out->cargo_count:TRADE_RECENT_CAP;
    for(unsigned i=0;i<out->barter_rows;i++){
        uint64_t id=out->barter_count-i;st=originai_v20_barter(w,id,&out->barter[i]);
        if(st||out->barter[i].id!=id)return st?st:ORIGINAI_V20_INTERNAL;
    }
    for(unsigned i=0;i<out->cargo_rows;i++){
        uint64_t id=out->cargo_count-i;st=originai_v20_cargo(w,id,&out->cargo[i]);
        if(st||out->cargo[i].id!=id)return st?st:ORIGINAI_V20_INTERNAL;
    }
    return ORIGINAI_V20_OK;
}
/* Prevent accidentally cancelling a different outbound job for this actor. */
static uint32_t trade_cancel_cargo_exact(OriginAIWorldV20 *w,uint64_t actor,uint64_t id){
    OriginAICargoV20 c;uint32_t st=originai_v20_cargo(w,id,&c);
    if(st)return st;
    if(c.actor!=actor||c.status!=ORIGINAI_V20_CARGO_OUTBOUND)return ORIGINAI_V20_INVALID;
    return originai_v20_cancel_cargo(w,actor);
}
#endif
