/* Explicit synthetic one-person work-practice fixture; all material
 * provisioning uses real gather/deposit, no skill/work/consent setter. */
#include "work_public.h"
#include <stdio.h>
#include <stdlib.h>
#include <inttypes.h>
static unsigned checks;
#define CHECK(x) do{checks++;if(!(x)){fprintf(stderr,"WORK fixture line %d: %s\n",__LINE__,#x);return 1;}}while(0)
static uint32_t advance(OriginAIWorldV20 *w,uint32_t days,uint32_t budget){
    OriginAIProgressV20 p;uint32_t st=originai_v20_advance(w,days,budget,&p);
    while(!st&&p.core.pending_days)st=originai_v20_advance(w,0,budget,&p);
    return st;
}
static void feed(OriginAIWorldV20 *w){
    OriginAIEntityV20 e;if(originai_v20_entity(w,1,&e))return;
    for(uint32_t r=0;r<2;r++)if(e.inventory[r]<8)originai_v20_gather(w,1,r,8);
}
static uint32_t post(OriginAIWorldV20 *w,uint64_t site,uint32_t recipe,uint64_t *job){
    OriginAIRecipeV20 r;uint32_t st=originai_v20_recipe(w,recipe,&r);
    for(unsigned i=0;!st&&i<6;i++)if(r.raw[i]){
        st=originai_v20_gather(w,1,i,r.raw[i]);if(!st)st=originai_v20_deposit(w,1,site,i,r.raw[i]);
    }
    if(!st)st=originai_v20_offer_processing(w,1,site,recipe,100,job);
    return st;
}
static uint32_t finish(OriginAIWorldV20 *w,uint64_t job,uint32_t budget){
    for(unsigned i=0;i<40;i++){
        OriginAIProcessingV20 j;uint32_t st=originai_v20_processing(w,job,&j);
        if(st||j.state==ORIGINAI_V20_PROCESS_CANCELLED)return 1;
        if(j.state==ORIGINAI_V20_PROCESS_COMPLETE)return 0;
        feed(w);
        if(advance(w,1,budget))return 1;
    }
    return 1;
}
static OriginAIWorldV20 *clone(OriginAIWorldV20 *w){
    uint32_t n=0;if(originai_v20_save(w,0,NULL,0,&n))return NULL;
    uint8_t *bytes=malloc(n);if(!bytes)return NULL;OriginAIWorldV20 *copy=NULL;
    if(!originai_v20_save(w,0,bytes,n,&n))originai_v20_load(bytes,n,&copy);
    free(bytes);return copy;
}
int main(void){
    OriginAIWorldV20 *w=NULL;uint64_t site=0,job=0;
    CHECK(originai_v20_create(1,ORIGINAI_V20_SYNTHETIC_REGION,1,&w)==0&&originai_v20_establish(w,1,(const uint8_t*)"Workshop",8,&site)==0);
    WorkPublicPage p;CHECK(work_collect(w,1,&p)==0&&!p.summary.enabled&&p.summary.profiles==0&&!p.profile.present);
    CHECK(originai_v20_set_work_proficiency(w,1)==0);
    feed(w);
    for(unsigned i=0;i<3;i++){
        CHECK(post(w,site,ORIGINAI_V20_RECIPE_TOOL,&job)==0&&finish(w,job,4096)==0);
    }
    CHECK(work_collect(w,1,&p)==0&&p.day==6&&p.profile.present&&p.profile.days[0]==6&&p.profile.work[0]==6&&p.summary.bonus[0]==0&&p.summary.profiles==1);
    feed(w);CHECK(advance(w,1,4096)==0&&post(w,site,ORIGINAI_V20_RECIPE_SPLIT_TIMBER,&job)==0);
    OriginAIGoodsV20 pre;CHECK(originai_v20_goods(w,site,&pre)==0);
    uint8_t hash[64],again[64];CHECK(originai_v20_hash(w,hash)==0&&work_collect(w,1,&p)==0&&originai_v20_hash(w,again)==0&&memcmp(hash,again,64)==0);
    OriginAIWorldV20 *generic=clone(w),*split=clone(w);
    CHECK(generic&&split&&originai_v20_hash(split,again)==0&&memcmp(hash,again,64)==0);
    CHECK(originai_v20_set_work_proficiency(generic,0)==0);
    CHECK(finish(w,job,4096)==0&&finish(generic,job,4096)==0);
    feed(split);OriginAIProgressV20 partial;
    CHECK(originai_v20_advance(split,1,1,&partial)==0&&partial.core.pending_days>0&&work_collect(split,1,&p)==ORIGINAI_V20_BUSY&&advance(split,0,13)==0&&finish(split,job,13)==0);
    CHECK(originai_v20_hash(w,hash)==0&&originai_v20_hash(split,again)==0&&memcmp(hash,again,64)==0);
    WorkPublicPage trained,untrained;
    CHECK(work_collect(w,1,&trained)==0&&work_collect(generic,1,&untrained)==0&&trained.day<untrained.day&&trained.profile.days[0]==7&&trained.profile.work[0]==8&&trained.profile.last_units==2&&trained.summary.bonus[0]==1&&untrained.profile.days[0]==6&&untrained.profile.work[0]==6);
    OriginAIGoodsV20 trained_goods,generic_goods;
    CHECK(originai_v20_goods(w,site,&trained_goods)==0&&originai_v20_goods(generic,site,&generic_goods)==0&&memcmp(trained_goods.amounts,generic_goods.amounts,sizeof trained_goods.amounts)==0&&trained_goods.amounts[1]==1&&trained_goods.tool_uses==generic_goods.tool_uses&&trained_goods.tool_uses+1==pre.tool_uses);
    OriginAIEconomyTotalsV20 t,g;CHECK(originai_v20_economy_totals(w,&t)==0&&originai_v20_economy_totals(generic,&g)==0&&memcmp(&t,&g,sizeof t)==0&&t.raw_processed[2]==5);
    CHECK(originai_v20_set_work_proficiency(w,0)==0&&work_collect(w,1,&p)==0&&!p.summary.enabled&&p.profile.days[0]==7&&p.profile.work[0]==8);
    printf("NATIVE WORK FIXTURE checks=%u failures=0 seed1 training_days=6 trained_day=%u generic_day=%u bonus=1 tool_uses=%u replay_hash=%.*s\n",checks,trained.day,untrained.day,trained_goods.tool_uses,64,hash);
    originai_v20_close(split);originai_v20_close(generic);originai_v20_close(w);return 0;
}
