/* Explicit synthetic native farm fixture, actual gather/deposit transactions.
 * Tests the same bounded projection as the game; no manual growth setter. */
#include "farm_public.h"
#include <stdio.h>
#include <stdlib.h>
#include <inttypes.h>
static unsigned checks;
#define CHECK(x) do{checks++;if(!(x)){fprintf(stderr,"FARM fixture line %d: %s\n",__LINE__,#x);return 1;}}while(0)
static uint32_t advance(OriginAIWorldV20 *w,uint32_t days,uint32_t budget){
    OriginAIProgressV20 p;uint32_t st=originai_v20_advance(w,days,budget,&p);
    while(!st&&p.core.pending_days)st=originai_v20_advance(w,0,budget,&p);
    return st;
}
static OriginAIWorldV20 *clone(OriginAIWorldV20 *w){
    uint32_t n=0;if(originai_v20_save(w,0,NULL,0,&n))return NULL;
    uint8_t *bytes=malloc(n);if(!bytes)return NULL;OriginAIWorldV20 *copy=NULL;
    if(!originai_v20_save(w,0,bytes,n,&n))originai_v20_load(bytes,n,&copy);
    free(bytes);return copy;
}
static uint32_t offer(OriginAIWorldV20 *w,uint64_t site,uint32_t recipe,uint64_t *id){
    for(unsigned day=0;day<60;day++){
        for(uint64_t a=1;a<=4;a++)if(!originai_v20_offer_processing(w,a,site,recipe,100,id))return 0;
        if(advance(w,1,4096))return 1;
    }
    return 1;
}
static uint32_t finish(OriginAIWorldV20 *w,uint64_t id,uint32_t budget){
    for(unsigned day=0;day<60;day++){
        OriginAIProcessingV20 p;
        if(originai_v20_processing(w,id,&p)||p.state==3)return 1;
        if(p.state==2)return 0;
        if(advance(w,1,budget))return 1;
    }
    return 1;
}
int main(void){
    OriginAIWorldV20 *w=NULL,*copy=NULL;
    uint64_t site=0,id=0;
    CHECK(originai_v20_create(1,ORIGINAI_V20_SYNTHETIC_REGION,4,&w)==0&&originai_v20_establish(w,1,(const uint8_t*)"Farm",4,&site)==0);
    for(uint64_t a=2;a<=4;a++){uint32_t accepted=0;CHECK(originai_v20_invite(w,site,a,&accepted)==0);}
    FarmPublicPage p;CHECK(farm_collect(w,site,&p)==0&&p.soil.supported&&p.soil.current==85&&!p.crop.present&&!p.soil_summary.enabled);
    CHECK(originai_v20_set_soil_care(w,1)==0&&originai_v20_gather(w,1,0,2)==0&&originai_v20_deposit(w,1,site,0,2)==0&&originai_v20_gather(w,1,1,40)==0&&originai_v20_deposit(w,1,site,1,40)==0);
    CHECK(farm_collect(w,site,&p)==0&&p.site.stock[0]==2&&p.site.stock[1]==40);
    CHECK(originai_v20_offer_processing(w,1,site,14,100,&id)!=0);
    CHECK(offer(w,site,12,&id)==0&&farm_collect(w,site,&p)==0&&p.site.stock[0]==0&&p.stock.amounts[12]==0);
    CHECK(finish(w,id,4096)==0&&farm_collect(w,site,&p)==0&&p.stock.amounts[12]==1&&!p.crop.present);
    CHECK(offer(w,site,13,&id)==0&&farm_collect(w,site,&p)==0&&p.stock.amounts[12]==0&&!p.crop.present);
    CHECK(finish(w,id,4096)==0&&farm_collect(w,site,&p)==0&&p.crop.present&&p.crop.growth==0&&p.crop.fertility==85&&p.totals.sown_seeds==1);
    uint8_t hash[64],again[64];
    CHECK(originai_v20_hash(w,hash)==0&&farm_collect(w,site,&p)==0&&originai_v20_hash(w,again)==0&&memcmp(hash,again,64)==0);
    copy=clone(w);CHECK(copy&&originai_v20_hash(copy,again)==0&&memcmp(hash,again,64)==0);
    OriginAIProgressV20 partial;CHECK(originai_v20_advance(copy,1,1,&partial)==0&&partial.core.pending_days>0&&farm_collect(copy,site,&p)==ORIGINAI_V20_BUSY&&advance(copy,0,17)==0);
    CHECK(advance(w,1,4096)==0);
    for(unsigned i=0;i<120;i++){
        CHECK(farm_collect(w,site,&p)==0&&p.crop.present);
        if(p.crop.ripe)break;
        CHECK(advance(w,1,4096)==0&&advance(copy,1,17)==0);
    }
    CHECK(p.crop.ripe&&p.crop.growth==20&&p.crop.yield_units==14&&p.crop.irrigated==2&&p.totals.irrigation_water==2);
    CHECK(originai_v20_hash(w,hash)==0&&originai_v20_hash(copy,again)==0&&memcmp(hash,again,64)==0);
    originai_v20_close(copy);
    uint32_t prior_food=p.site.stock[0];
    CHECK(offer(w,site,14,&id)==0&&finish(w,id,4096)==0&&farm_collect(w,site,&p)==0&&!p.crop.present&&p.totals.cultivated_food==14&&p.site.stock[0]>=prior_food+14&&p.soil.current==79&&p.soil.harvests==1);
    CHECK(originai_v20_hash(w,hash)==0);
    printf("FARM synthetic first harvest Day%u soil%u/%u food%"PRIu64" hash=%.*s\n",p.day,p.soil.current,p.soil.base,p.totals.cultivated_food,64,hash);
    OriginAIWorldV20 *fallow=clone(w),*frozen=clone(w);
    CHECK(fallow&&frozen&&originai_v20_set_soil_care(frozen,0)==0);
    CHECK(advance(fallow,30,4096)==0&&farm_collect(fallow,site,&p)==0&&p.soil.current==80&&p.soil.natural_recovered==1);
    CHECK(advance(frozen,30,4096)==0&&farm_collect(frozen,site,&p)==0&&p.soil.current==79&&p.soil.natural_recovered==0);
    CHECK(originai_v20_set_soil_care(frozen,1)==0&&farm_collect(frozen,site,&p)==0&&p.soil.current==79&&p.soil.natural_recovered==0);
    originai_v20_close(fallow);originai_v20_close(frozen);
    CHECK(offer(w,site,12,&id)==0&&finish(w,id,4096)==0&&offer(w,site,13,&id)==0&&finish(w,id,4096)==0&&farm_collect(w,site,&p)==0&&p.crop.present&&p.crop.fertility==79&&p.totals.sown_seeds==2);
    for(unsigned i=0;i<120;i++){
        CHECK(farm_collect(w,site,&p)==0&&p.crop.present);
        if(p.crop.ripe)break;
        CHECK(advance(w,1,4096)==0);
    }
    CHECK(p.crop.ripe&&p.crop.fertility==79);
    CHECK(offer(w,site,14,&id)==0&&finish(w,id,4096)==0&&farm_collect(w,site,&p)==0&&!p.crop.present&&p.soil.harvests==2&&p.soil.current<79&&p.totals.cultivated_food>14);
    CHECK(originai_v20_hash(w,hash)==0);
    printf("FARM synthetic second harvest Day%u soil%u/%u total food%"PRIu64" hash=%.*s\n",p.day,p.soil.current,p.soil.base,p.totals.cultivated_food,64,hash);
    originai_v20_close(w);
    /* Actual unsupported terrain: find a procedural mountainous/desert chunk
     * and create an explicitly synthetic adult there. No terrain setter. */
    CHECK(originai_v20_create(1,ORIGINAI_V20_SYNTHETIC_REGION,1,&w)==0);
    OriginAIChunkV20 chunk;uint64_t resident=0;int found=0;
    for(int y=-12;y<=12&&!found;y++)for(int x=-12;x<=12&&!found;x++){
        if(!originai_v20_chunk(w,x,y,&chunk)&&(chunk.terrain==4||chunk.terrain==8)){
            if(!originai_v20_spawn_synthetic(w,1,0,30,x*32+16,y*32+16,&resident)&&!originai_v20_establish(w,resident,(const uint8_t*)"Unsuitable",10,&site))found=1;
        }
    }
    CHECK(found&&farm_collect(w,site,&p)==0&&!p.soil.supported&&!p.crop.present);
    CHECK(originai_v20_offer_processing(w,resident,site,12,100,&id)!=0&&originai_v20_offer_processing(w,resident,site,13,100,&id)!=0);
    originai_v20_close(w);
    printf("NATIVE FARM FIXTURE checks=%u failures=0\n",checks);return 0;
}
