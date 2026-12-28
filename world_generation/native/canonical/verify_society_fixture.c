/* Explicit synthetic QA, not a canonical checkpoint or playable game mode.
 * Directly tests the exact limited projection consumed by the game bridge. */
#include "society_public.h"
#include <stdio.h>
#include <inttypes.h>
#include <stdlib.h>
#define CHECK(x) do{checks++;if(!(x)){fprintf(stderr,"SOCIETY fixture line %d: %s\n",__LINE__,#x);return 1;}}while(0)
static unsigned checks;
static int advance(OriginAIWorldV20 *w,uint32_t days,uint32_t budget){
    OriginAIProgressV20 p;uint32_t st=originai_v20_advance(w,days,budget,&p);
    while(!st&&p.core.pending_days)st=originai_v20_advance(w,0,budget,&p);
    return (int)st;
}
static int same_family(const SocietyRecord *a,const SocietyRecord *b){
    return a->id==b->id&&a->age==b->age&&a->life==b->life&&a->stage==b->stage&&a->birth_present==b->birth_present&&a->birth_day==b->birth_day&&memcmp(a->parents,b->parents,sizeof a->parents)==0&&memcmp(a->guardians,b->guardians,sizeof a->guardians)==0&&a->guardian_count==b->guardian_count&&a->name_len==b->name_len&&memcmp(a->name,b->name,a->name_len)==0;
}
int main(void){
    OriginAIWorldV20 *w=NULL,*copy=NULL;
    CHECK(originai_v20_create(7,ORIGINAI_V20_SYNTHETIC_REGION,100,&w)==0);
    SocietyPublicPage page;
    CHECK(society_collect(w,1,20,&page)==0&&page.count==20&&page.next==21&&page.records==100&&page.humans==100&&page.births==0);
    CHECK(society_collect(w,101,20,&page)==0&&page.count==0&&page.next==0);
    CHECK(society_collect(w,102,20,&page)==ORIGINAI_V20_INVALID);
    CHECK(society_collect(w,1,21,&page)==ORIGINAI_V20_INVALID);
    CHECK(advance(w,305,4096)==0);
    CHECK(society_collect(w,81,20,&page)==0&&page.records==100&&page.births==0);
    OriginAIProgressV20 p;CHECK(originai_v20_advance(w,1,1,&p)==0&&p.core.pending_days>0);
    CHECK(society_collect(w,1,20,&page)==ORIGINAI_V20_BUSY);
    CHECK(advance(w,0,4096)==0);
    CHECK(society_collect(w,101,20,&page)==0&&page.count==1&&page.records==101&&page.births==1&&page.rows[0].age==0&&page.rows[0].stage==ORIGINAI_V20_INFANT&&page.rows[0].birth_present&&page.rows[0].birth_day==306);
    SocietyRecord newborn=page.rows[0];
    CHECK(newborn.parents[0]&&newborn.parents[1]&&newborn.parents[0]!=newborn.parents[1]&&newborn.guardian_count>0);
    uint32_t publicbirth=0;
    for(uint32_t i=0;i<page.event_count;i++){
        SocietyPublicEvent *e=&page.events[i];
        CHECK(e->kind==ORIGINAI_V20_EVENT_BIRTH||e->kind==ORIGINAI_V20_EVENT_LIFE_ENDED||e->kind==ORIGINAI_V20_EVENT_GUARDIAN_ACCEPTED);
        if(e->kind==ORIGINAI_V20_EVENT_BIRTH&&e->actor==newborn.id&&e->day==306)publicbirth=1;
    }
    CHECK(publicbirth);
    /* Explicit test-only enumeration over bounded pages; the UI never
     * turns a page histogram into a global demographic assertion. */
    uint32_t actual_living=0,actual_dead=0,actual_guardians=0,actual_retired=0,actual_rows=0;
    for(uint64_t cursor=1;cursor;){
        CHECK(society_collect(w,cursor,20,&page)==0&&page.count<=20);
        for(uint32_t i=0;i<page.count;i++){
            actual_rows++;
            switch(page.rows[i].life){
                case ORIGINAI_V3_ALIVE:actual_living++;break;
                case ORIGINAI_V3_DEAD:actual_dead++;break;
                case ORIGINAI_V3_GUARDIAN:actual_guardians++;break;
                case ORIGINAI_V3_RETIRED:actual_retired++;break;
                default:CHECK(0);
            }
        }
        cursor=page.next;
    }
    CHECK(actual_rows==101&&actual_living==page.living&&actual_dead>0&&actual_living+actual_dead+actual_guardians+actual_retired==101);
    uint8_t hash[64],again[64];CHECK(originai_v20_hash(w,hash)==0);
    CHECK(society_collect(w,newborn.parents[0],1,&page)==0&&page.rows[0].age>=18);
    CHECK(society_collect(w,newborn.parents[1],1,&page)==0&&page.rows[0].age>=18);
    CHECK(originai_v20_hash(w,again)==0&&memcmp(hash,again,64)==0);
    uint32_t needed=0;
    CHECK(originai_v20_save(w,ORIGINAI_V20_COMPACT,NULL,0,&needed)==0&&needed>0);
    uint8_t *bytes=malloc(needed);CHECK(bytes);
    CHECK(originai_v20_save(w,ORIGINAI_V20_COMPACT,bytes,needed,&needed)==0&&originai_v20_load(bytes,needed,&copy)==0);free(bytes);
    CHECK(originai_v20_hash(copy,again)==0&&memcmp(hash,again,64)==0);
    CHECK(society_collect(copy,newborn.id,1,&page)==0&&same_family(&newborn,&page.rows[0]));
    CHECK(advance(w,1,4096)==0&&advance(copy,1,13)==0);
    CHECK(originai_v20_hash(w,hash)==0&&originai_v20_hash(copy,again)==0&&memcmp(hash,again,64)==0);
    OriginAIEntityV20 adult;
    CHECK(originai_v20_entity(w,newborn.parents[0],&adult)==0&&adult.life==ORIGINAI_V3_ALIVE);
    CHECK(society_collect(w,adult.id,1,&page)==0);SocietyRecord parent=page.rows[0];
    /* Explicit relevance policy changes, not private state editing. */
    CHECK(originai_v20_interest(w,1,adult.x,adult.y,32,64,128,256)==0);
    CHECK(advance(w,1,4096)==0);
    CHECK(society_collect(w,adult.id,1,&page)==0&&same_family(&parent,&page.rows[0]));
    uint32_t tier_near=page.rows[0].lod;
    CHECK(originai_v20_interest(w,1,adult.x+1000,adult.y+1000,4,8,16,32)==0);
    CHECK(advance(w,1,4096)==0);
    CHECK(society_collect(w,adult.id,1,&page)==0&&same_family(&parent,&page.rows[0]));
    uint32_t tier_far=page.rows[0].lod;
    CHECK(tier_near<tier_far);
    CHECK(originai_v20_entity(w,adult.id,&adult)==0);
    CHECK(originai_v20_interest(w,1,adult.x,adult.y,32,64,128,256)==0);
    CHECK(advance(w,1,4096)==0);
    CHECK(society_collect(w,adult.id,1,&page)==0&&same_family(&parent,&page.rows[0])&&page.rows[0].lod==tier_near);
    CHECK(society_collect(w,newborn.id,1,&page)==0&&page.rows[0].birth_day==306&&memcmp(page.rows[0].parents,newborn.parents,sizeof newborn.parents)==0&&page.records>=101);
    printf("NATIVE SOCIETY FIXTURE checks=%u failures=0 seed=7 birth_day=306 child=%"PRIu64" parents=%"PRIu64",%"PRIu64" guardians=%u near_tier=%u far_tier=%u living=%u deceased=%u replay_hash=%.*s\n",checks,newborn.id,newborn.parents[0],newborn.parents[1],newborn.guardian_count,tier_near,tier_far,actual_living,actual_dead,64,hash);
    originai_v20_close(copy);originai_v20_close(w);return 0;
}
