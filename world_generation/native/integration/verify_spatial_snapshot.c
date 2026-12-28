/* Host-only fixture for the read-only geographic/resource presentation gate.
 * Compile against the actual OriginAI v20 public header/library. No game's
 * authoritative state is imported or mutated; this creates a synthetic test
 * world, performs a controlled gather/deposit, then copies actual snapshots.
 */
#include "originai_v20.h"
#include <inttypes.h>
#include <stdio.h>
#include <string.h>
#define CHECK(q) do { if (!(q)) { fprintf(stderr,"snapshot fixture failed line %d\n",__LINE__); return 1; } } while(0)
static void array32(const uint32_t *v,size_t n) {
    putchar('['); for(size_t i=0;i<n;i++){if(i)putchar(',');printf("%" PRIu32,v[i]);}putchar(']');
}
static void stock(const char *scope,uint64_t id,const uint32_t raw[6],const uint32_t goods[15],uint32_t day) {
    printf("{\"scope\":\"%s\",\"owner_id\":\"%" PRIu64 "\",\"completed_day\":%" PRIu32 ",\"raw\":",scope,id,day);
    array32(raw,6);printf(",\"goods\":");array32(goods,15);putchar('}');
}
int main(void) {
    const uint64_t seed=42891;
    OriginAIWorldV20 *w=NULL;
    CHECK(originai_v20_create(seed,ORIGINAI_V20_SYNTHETIC_REGION,5,&w)==0);
    OriginAIEntityV20 actor;
    CHECK(originai_v20_entity(w,1,&actor)==0 && actor.life==ORIGINAI_V3_ALIVE);
    uint64_t settlement=0;
    const uint8_t site[]="Fixture";
    CHECK(originai_v20_establish(w,1,site,sizeof(site)-1,&settlement)==0);
    CHECK(originai_v20_gather(w,1,ORIGINAI_V3_WOOD,3)==0);
    CHECK(originai_v20_deposit(w,1,settlement,ORIGINAI_V3_WOOD,2)==0);
    OriginAIPopulationV20 population;
    CHECK(originai_v20_population(w,&population)==0 && population.pending_days==0 && population.completed_day==0);
    uint8_t before[64],after[64];
    CHECK(originai_v20_hash(w,before)==0);
    OriginAISettlementV20 s;
    OriginAIGoodsV20 person,shared;
    CHECK(originai_v20_entity(w,1,&actor)==0);
    CHECK(originai_v20_settlement(w,settlement,&s)==0);
    CHECK(originai_v20_personal_goods(w,1,&person)==0);
    CHECK(originai_v20_goods(w,settlement,&shared)==0);
    CHECK(actor.inventory[ORIGINAI_V3_WOOD]==1 && s.stock[ORIGINAI_V3_WOOD]==2);
    printf("{\"schema\":1,\"world_key\":\"synthetic-spatial-fixture-42891\",\"native_seed_u64\":\"%" PRIu64 "\",\"native_day\":%" PRIu32 ",\"before_hash\":\"%.*s\",\"stocks\":[",seed,population.completed_day,64,(const char*)before);
    stock("entity",actor.id,actor.inventory,person.amounts,population.completed_day);putchar(',');
    stock("settlement",s.id,s.stock,shared.amounts,population.completed_day);
    /* Select a bounded diagnostic page containing actual wet/blocked and dry
     * native chunks; selection is sparse, never a whole-world enumeration.
     * The capture is intentionally not a representative statistical sample.
     */
    OriginAIChunkV20 selected[25];
    unsigned used=1,dry=0,wet=0,queried=1;
    CHECK(originai_v20_chunk(w,0,0,&selected[0])==0);
    for(int y=-16;y<=16 && used<25;y++)for(int x=-16;x<=16 && used<25;x++){
        if(!x&&!y)continue;
        OriginAIChunkV20 c;
        CHECK(originai_v20_chunk(w,x,y,&c)==0 && c.x==x && c.y==y);
        queried++;
        if(c.travel_cost==0 && wet<12){ selected[used++]=c;wet++; }
        else if(c.travel_cost!=0 && dry<12){selected[used++]=c;dry++;}
    }
    CHECK(used==25 && wet==12 && dry==12 && queried<=1089);
    printf("],\"queried_chunks\":%u,\"chunks\":[",queried);
    for(unsigned i=0;i<used;i++){
        OriginAIChunkV20 c=selected[i];
        if(i)putchar(',');
        printf("{\"x\":%" PRId32 ",\"y\":%" PRId32 ",\"terrain\":%" PRIu32 ",\"travel_cost\":%" PRIu32 "}",c.x,c.y,c.terrain,c.travel_cost);
    }
    CHECK(originai_v20_hash(w,after)==0 && !memcmp(before,after,64));
    printf("],\"after_hash\":\"%.*s\"}\n",64,(const char*)after);
    CHECK(originai_v20_close(w)==0);
    return 0;
}
