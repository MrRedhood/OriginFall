/* Explicit synthetic logistics fixture only. Actual gathered owned stock,
 * independent voluntary decisions and exact same public projection as game. */
#include "trade_public.h"
#include <stdio.h>
#include <stdlib.h>
#include <inttypes.h>
static unsigned checks;
#define CHECK(x) do{checks++;if(!(x)){fprintf(stderr,"TRADE fixture line %d: %s\n",__LINE__,#x);return 1;}}while(0)
static uint32_t advance(OriginAIWorldV20 *w,uint32_t days,uint32_t budget){
    OriginAIProgressV20 p;uint32_t st=originai_v20_advance(w,days,budget,&p);
    while(!st&&p.core.pending_days)st=originai_v20_advance(w,0,budget,&p);
    return st;
}
static OriginAIWorldV20 *clone(OriginAIWorldV20 *w){
    uint32_t n=0;if(originai_v20_save(w,0,NULL,0,&n))return NULL;
    uint8_t *bytes=malloc(n);if(!bytes)return NULL;
    OriginAIWorldV20 *copy=NULL;
    if(!originai_v20_save(w,0,bytes,n,&n))originai_v20_load(bytes,n,&copy);
    free(bytes);return copy;
}
static OriginAIWorldV20 *cargo_fixture(uint64_t seed,int distance,uint64_t *peer,uint64_t *source,uint64_t *dest){
    OriginAIWorldV20 *w=NULL;
    if(originai_v20_create(seed,ORIGINAI_V20_SYNTHETIC_REGION,1,&w))return NULL;
    OriginAIEntityV20 e;
    if(originai_v20_entity(w,1,&e)||originai_v20_establish(w,1,(const uint8_t*)"Source",6,source)||
       originai_v20_spawn_synthetic(w,1,0,30,e.x+distance,e.y,peer)||originai_v20_establish(w,*peer,(const uint8_t*)"Destination",11,dest)||
       originai_v20_gather(w,1,2,8))goto fail;
    for(uint32_t r=0;r<2;r++)if(originai_v20_gather(w,1,r,8)||originai_v20_gather(w,*peer,r,8))goto fail;
    return w;
fail:originai_v20_close(w);return NULL;
}
static OriginAIWorldV20 *barter_fixture(uint64_t *peer){
    OriginAIWorldV20 *w=NULL;
    if(originai_v20_create(1,ORIGINAI_V20_SYNTHETIC_REGION,1,&w))return NULL;
    OriginAIEntityV20 e;
    if(originai_v20_entity(w,1,&e)||originai_v20_spawn_synthetic(w,1,0,30,e.x,e.y,peer)||
       originai_v20_gather(w,1,2,3)||originai_v20_gather(w,*peer,3,3))goto fail;
    for(uint32_t r=0;r<2;r++)if(originai_v20_gather(w,1,r,6)||originai_v20_gather(w,*peer,r,6))goto fail;
    return w;
fail:originai_v20_close(w);return NULL;
}
int main(void){
    TradePublicPage p;uint64_t src,dest,peer,id;
    OriginAIWorldV20 *w=cargo_fixture(5,1,&peer,&src,&dest);
    CHECK(w&&trade_collect(w,1,peer,&p)==0&&p.occupied==2&&p.actor.raw[2]==8&&p.peer.raw[2]==0&&p.cargo_count==0);
    CHECK(originai_v20_offer_cargo(w,1,peer,2,8,&id)==0&&trade_collect(w,1,peer,&p)==0&&p.cargo[0].status==ORIGINAI_V20_CARGO_OUTBOUND&&p.actor.raw[2]==0&&p.totals.delivered[2]==0);
    OriginAISettlementV20 target;CHECK(originai_v20_settlement(w,dest,&target)==0&&target.stock[2]==0);
    uint8_t hash[64],again[64];CHECK(originai_v20_hash(w,hash)==0&&trade_collect(w,1,peer,&p)==0&&originai_v20_hash(w,again)==0&&memcmp(hash,again,64)==0);
    OriginAIWorldV20 *copy=clone(w),*cancel=clone(w);
    CHECK(copy&&cancel&&originai_v20_hash(copy,again)==0&&memcmp(hash,again,64)==0);
    CHECK(trade_cancel_cargo_exact(cancel,peer,id)==ORIGINAI_V20_INVALID&&trade_cancel_cargo_exact(cancel,1,id+1)!=0);
    CHECK(trade_cancel_cargo_exact(cancel,1,id)==0&&trade_collect(cancel,1,peer,&p)==0&&p.cargo[0].status==ORIGINAI_V20_CARGO_ABANDONED&&p.actor.raw[2]==8&&p.totals.delivered[2]==0);
    CHECK(trade_cancel_cargo_exact(cancel,1,id)!=0);
    originai_v20_close(cancel);
    CHECK(advance(w,1,4096)==0);
    OriginAIProgressV20 progress;CHECK(originai_v20_advance(copy,1,1,&progress)==0&&progress.core.pending_days>0&&trade_collect(copy,1,peer,&p)==ORIGINAI_V20_BUSY);
    CHECK(advance(copy,0,13)==0);
    CHECK(originai_v20_hash(w,hash)==0&&originai_v20_hash(copy,again)==0&&memcmp(hash,again,64)==0);
    CHECK(trade_collect(w,1,peer,&p)==0&&p.cargo[0].status==ORIGINAI_V20_CARGO_DELIVERED&&p.cargo[0].receiver_present&&p.cargo[0].ended_day==1&&p.totals.delivered[2]==8&&p.actor.raw[2]==0);
    CHECK(originai_v20_settlement(w,dest,&target)==0&&target.stock[2]==8);
    CHECK(originai_v20_set_cargo_autonomy(w,1)==0&&originai_v20_set_demand_cargo(w,1)==0&&trade_collect(w,1,peer,&p)==0&&p.auto_cargo.enabled&&p.demand.enabled);
    CHECK(originai_v20_set_cargo_autonomy(w,0)==0&&originai_v20_set_demand_cargo(w,0)==0&&trade_collect(w,1,peer,&p)==0&&!p.auto_cargo.enabled&&!p.demand.enabled&&p.totals.delivered[2]==8);
    printf("TRADE synthetic delivered 8 wood seed5 day1 hash=%.*s\n",64,hash);
    originai_v20_close(copy);originai_v20_close(w);
    w=cargo_fixture(11,1,&peer,&src,&dest);
    CHECK(w&&originai_v20_offer_cargo(w,1,peer,2,8,&id)==0&&advance(w,1,4096)==0&&trade_collect(w,1,peer,&p)==0&&p.cargo[0].status==ORIGINAI_V20_CARGO_RECEIVER_REFUSED&&p.cargo[0].receiver_present&&p.actor.raw[2]==8&&p.totals.delivered[2]==0);
    CHECK(originai_v20_settlement(w,dest,&target)==0&&target.stock[2]==0);
    originai_v20_close(w);
    w=cargo_fixture(1,1,&peer,&src,&dest);
    CHECK(w&&originai_v20_offer_cargo(w,1,peer,2,8,&id)==0&&trade_collect(w,1,peer,&p)==0&&p.cargo[0].status==ORIGINAI_V20_CARGO_CARRIER_REFUSED&&p.actor.raw[2]==8&&p.totals.delivered[2]==0);
    originai_v20_close(w);
    w=cargo_fixture(6,16,&peer,&src,&dest);
    CHECK(w&&originai_v20_offer_cargo(w,1,peer,2,8,&id)==0&&trade_collect(w,1,peer,&p)==0&&p.cargo[0].status==ORIGINAI_V20_CARGO_OUTBOUND&&p.cargo[0].route_steps==16);
    int32_t start_x=p.actor.x,start_y=p.actor.y;
    CHECK(advance(w,1,4096)==0&&trade_collect(w,1,peer,&p)==0&&p.cargo[0].status==ORIGINAI_V20_CARGO_OUTBOUND&&p.actor.x!=start_x&&p.actor.x!=p.peer.x&&p.totals.delivered[2]==0);
    int32_t intermediate_x=p.actor.x,intermediate_y=p.actor.y;
    cancel=clone(w);
    CHECK(cancel&&trade_cancel_cargo_exact(cancel,1,id)==0&&trade_collect(cancel,1,peer,&p)==0&&p.actor.x==intermediate_x&&p.actor.y==intermediate_y&&p.actor.raw[2]==8&&p.totals.delivered[2]==0);
    originai_v20_close(cancel);
    uint32_t route_day=1;
    while(route_day<12){
        CHECK(advance(w,1,4096)==0&&trade_collect(w,1,peer,&p)==0);
        route_day++;
        if(p.cargo[0].status!=ORIGINAI_V20_CARGO_OUTBOUND)break;
    }
    CHECK(route_day>1&&p.cargo[0].status==ORIGINAI_V20_CARGO_DELIVERED&&p.totals.delivered[2]==8&&p.cargo[0].end_x==start_x+16&&p.cargo[0].end_y==start_y);
    CHECK(originai_v20_hash(w,hash)==0);
    printf("TRADE synthetic delivered 16-step route seed6 day%u hash=%.*s\n",route_day,64,hash);
    originai_v20_close(w);
    w=barter_fixture(&peer);
    CHECK(w&&originai_v20_offer_barter(w,1,peer,0,2,1,0,3,1,&id)==0&&trade_collect(w,1,peer,&p)==0&&p.barter[0].status==ORIGINAI_V20_BARTER_PENDING&&p.actor.raw[2]==2&&p.peer.raw[3]==3);
    copy=clone(w);cancel=clone(w);CHECK(copy&&cancel);
    CHECK(originai_v20_cancel_barter(cancel,1,id)==0&&trade_collect(cancel,1,peer,&p)==0&&p.barter[0].status==ORIGINAI_V20_BARTER_CANCELLED&&p.actor.raw[2]==3&&p.peer.raw[3]==3);
    originai_v20_close(cancel);
    CHECK(advance(w,1,4096)==0&&advance(copy,1,1)==0&&originai_v20_hash(w,hash)==0&&originai_v20_hash(copy,again)==0&&memcmp(hash,again,64)==0);
    CHECK(trade_collect(w,1,peer,&p)==0&&p.barter[0].status==ORIGINAI_V20_BARTER_ACCEPTED&&p.actor.raw[2]==2&&p.actor.raw[3]==1&&p.peer.raw[2]==1&&p.peer.raw[3]==2);
    printf("TRADE synthetic reciprocal 1 wood/1 stone day1 hash=%.*s\n",64,hash);
    originai_v20_close(copy);originai_v20_close(w);
    w=barter_fixture(&peer);
    CHECK(w&&originai_v20_offer_barter(w,1,peer,0,2,1,0,3,3,&id)==0&&advance(w,1,4096)==0&&trade_collect(w,1,peer,&p)==0&&p.barter[0].status==ORIGINAI_V20_BARTER_RECEIVER_REFUSED&&p.actor.raw[2]==3&&p.peer.raw[3]==3);
    originai_v20_close(w);
    w=barter_fixture(&peer);
    CHECK(w&&originai_v20_offer_barter(w,1,peer,0,2,4,0,3,1,&id)==0&&trade_collect(w,1,peer,&p)==0&&p.barter[0].status==ORIGINAI_V20_BARTER_MAKER_REFUSED&&p.actor.raw[2]==3&&p.peer.raw[3]==3);
    originai_v20_close(w);
    printf("NATIVE TRADE FIXTURE checks=%u failures=0\n",checks);return 0;
}
