/* Developer-only real shared-world native snapshot fixture for renderer QA.
 * Never linked into the canonical game, no user world, no synthetic birth
 * or population creation in canonical gameplay. */
#define _POSIX_C_SOURCE 200809L
#include "originai_v20.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <inttypes.h>
#include <string.h>
#include <time.h>

static double seconds(void) {
    struct timespec ts;
    if(clock_gettime(CLOCK_MONOTONIC,&ts)!=0)exit(2);
    return (double)ts.tv_sec+(double)ts.tv_nsec/1000000000.0;
}
static void checked(uint32_t status, const char *operation) {
    if(status){fprintf(stderr,"Native population QA %s failed: %u\n",operation,status);exit(1);}
}
static void json_text(const uint8_t *bytes,size_t len) {
    putchar('"');
    for(size_t i=0;i<len;i++){
        unsigned char c=bytes[i];
        if(c=='"'||c=='\\'){putchar('\\');putchar(c);}
        else if(c<32)printf("\\u%04x",(unsigned)c);
        else putchar(c);
    }
    putchar('"');
}
int main(void){
    const uint32_t sizes[]={100,1000,10000};
    printf("{\"schema\":1,\"scope\":\"real shared-world synthetic native scenario; developer rendering benchmark only\",\"scenarios\":[");
    for(size_t i=0;i<sizeof sizes/sizeof sizes[0];i++){
        uint32_t n=sizes[i];
        OriginAIWorldV20 *w=NULL;
        double begin=seconds();
        checked(originai_v20_create(UINT64_C(20261227),ORIGINAI_V20_SYNTHETIC_REGION,n,&w),"create");
        double created=seconds()-begin;
        OriginAIPopulationV20 initial,final;
        checked(originai_v20_population(w,&initial),"initial population");
        if(initial.living_entities!=n||initial.total_records!=n||initial.pending_days) return 3;
        OriginAIProgressV20 p;
        begin=seconds();
        checked(originai_v20_advance(w,1,512,&p),"first budget");
        uint64_t work=p.core.work_used,calls=1;
        while(p.core.pending_days){
            checked(originai_v20_advance(w,0,512,&p),"resume budget");
            if(!p.core.work_used||++calls>1000000)return 4;
            work+=p.core.work_used;
        }
        double advanced=seconds()-begin;
        checked(originai_v20_population(w,&final),"final population");
        if(final.completed_day!=1||final.pending_days)return 5;
        uint8_t before[64],after[64];
        checked(originai_v20_hash(w,before),"hash before view");
        OriginAIViewRequestV20 q={0,-32,-32,64,64};
        OriginAICitizenViewRowV20 rows[100];
        OriginAIViewPageV20 page;
        begin=seconds();
        checked(originai_v20_citizen_view(w,&q,rows,100,&page),"bounded real page");
        double read_time=seconds()-begin;
        if(page.count>100||page.day!=1)return 6;
        checked(originai_v20_hash(w,after),"hash after view");
        if(memcmp(before,after,64))return 7;
        uint32_t save_size=0;
        checked(originai_v20_save(w,0,NULL,0,&save_size),"save size");
        if(!save_size)return 8;
        uint8_t *save=malloc(save_size);
        if(!save)return 9;
        uint32_t written=0;
        begin=seconds();
        checked(originai_v20_save(w,0,save,save_size,&written),"save");
        double save_seconds=seconds()-begin;
        if(written!=save_size)return 10;
        OriginAIWorldV20 *r=NULL;
        begin=seconds();
        checked(originai_v20_load(save,save_size,&r),"load");
        double load_seconds=seconds()-begin;
        free(save);
        checked(originai_v20_hash(r,after),"restored hash");
        if(memcmp(before,after,64))return 11;
        checked(originai_v20_close(r),"close restored");
        printf("%s{\"population_initial\":%"PRIu32",\"population_final\":%"PRIu32",\"living_humans\":%"PRIu32",\"population_records\":%"PRIu32",\"world_key\":\"synthetic-render-%"PRIu32"\",\"scenario\":1,\"day\":1,\"next\":\"%"PRIu64"\",\"native_hash\":",i?",":"",initial.living_entities,final.living_entities,final.living_humans,final.total_records,n,page.next);
        json_text(before,64);
        printf(",\"native_hash_read_only\":true,\"save_replay_exact\":true,\"native_create_s\":%.6f,\"native_step_s\":%.6f,\"native_view_s\":%.6f,\"native_save_s\":%.6f,\"native_load_s\":%.6f,\"native_save_bytes\":%"PRIu32",\"budget_calls\":%"PRIu64",\"work\":%"PRIu64",\"native_tiers\":[%u,%u,%u,%u,%u],\"rows\":[",created,advanced,read_time,save_seconds,load_seconds,save_size,calls,work,final.tiers[0],final.tiers[1],final.tiers[2],final.tiers[3],final.tiers[4]);
        unsigned wrote=0;
        for(uint32_t j=0;j<page.count;j++){
            OriginAICitizenViewRowV20 *a=&rows[j];OriginAIViewRowV20 *b=&a->base;
            if(!b->id)continue;
            if(a->name_len>80||a->founder!=0)return 12;
            printf("%s{\"id\":\"%"PRIu64"\",\"appearance_seed\":\"%"PRIu64"\",\"species\":%"PRIu32",\"detail\":%"PRIu32",\"founder\":%"PRIu32",\"life_stage\":%"PRIu32",\"body\":%"PRIu32",\"cell_x\":%"PRId32",\"cell_y\":%"PRId32",\"display_name\":",wrote++?",":"",b->id,a->appearance_seed,b->species,b->detail,a->founder,a->life_stage,a->presentation_body,b->x,b->y);
            json_text(a->name,a->name_len);putchar('}');
        }
        printf("],\"page_records\":%u}",wrote);
        checked(originai_v20_close(w),"close");
    }
    printf("]}\n");
    return 0;
}
