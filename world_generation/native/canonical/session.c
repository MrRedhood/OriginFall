/* Exclusive native-authoritative canonical world. No OriginFall ledger or geography. */
#include "session.h"
#include "originai_v20.h"
#include "society_public.h"
#include "trade_public.h"
#include "farm_public.h"
#include "work_public.h"
#include <errno.h>
#include <inttypes.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_RESPONSE (64u*1024u)
#define MAX_REQUEST 4096u
#define LOCAL_RECEIPT_MAX (256u*1024u)
#define PAGE_CAP 100u
#define CELL_LIMIT 20000000
#define CHUNK_LIMIT 625000
struct CanonicalSession {
    OriginAIWorldV20 *world;
    uint64_t token,next;
    OriginAIViewRequestV20 query;
};
typedef struct {char *str;size_t len;int bad;} Json;
static _Atomic uint32_t serial;
static void add(Json *j,const char *fmt,...){
    if(j->bad)return;
    va_list ap;va_start(ap,fmt);int count=vsnprintf(j->str+j->len,MAX_RESPONSE-j->len,fmt,ap);va_end(ap);
    if(count<0 || (size_t)count>=MAX_RESPONSE-j->len){j->bad=1;return;}
    j->len+=(size_t)count;
}
static void quoted(Json *j,const uint8_t *s,size_t n){
    add(j,"\"");
    for(size_t i=0;i<n;i++){unsigned c=s[i];if(c=='"' || c=='\\')add(j,"\\%c",c);
        else if(c<32)add(j,"\\u%04x",c);else add(j,"%c",c);}
    add(j,"\"");
}
static void fail(Json *j,uint32_t code){j->len=0;j->bad=0;add(j,"{\"ok\":false,\"status\":%"PRIu32"}",code);}
static int uint64_text(const char *s,uint64_t *out){
    if(!s || !*s || (*s=='0' && s[1]))return 0;
    uint64_t v=0;for(;*s;s++){if(*s<'0'||*s>'9')return 0;unsigned d=(unsigned)(*s-'0');if(v>(UINT64_MAX-d)/10)return 0;v=v*10+d;}*out=v;return 1;
}
static int signed_text(const char *s,int32_t lo,int32_t hi,int32_t *out){
    if(!s)return 0;
    int neg=*s=='-';if(neg)s++;uint64_t u;if(!uint64_text(s,&u)||u>INT32_MAX||(neg&&u==0))return 0;
    int64_t n=neg?-(int64_t)u:(int64_t)u;if(n<lo||n>hi)return 0;*out=(int32_t)n;return 1;
}
static int small(const char *s,uint32_t min,uint32_t max,uint32_t *out){uint64_t u;if(!uint64_text(s,&u)||u<min||u>max)return 0;*out=(uint32_t)u;return 1;}
static int tokens(char *s,char **args,int cap){
    int count=0;char *p=s;
    while(*p){if(count==cap||*p==' ')return -1;args[count++]=p;while(*p&&*p!=' ')p++;
        if(*p){*p++='\0';if(!*p)return -1;}}
    return count;
}
static void u32s(Json *j,const uint32_t *rows,size_t n){add(j,"[");for(size_t i=0;i<n;i++)add(j,"%s%"PRIu32,i?",":"",rows[i]);add(j,"]");}
static void u64s(Json *j,const uint64_t *rows,size_t n){add(j,"[");for(size_t i=0;i<n;i++)add(j,"%s\"%"PRIu64"\"",i?",":"",rows[i]);add(j,"]");}
static int canonical_founders(OriginAIWorldV20 *w){
    const char *names[]={"Om","Mira","Ananya","Kavya","Ishita"};uint32_t ages[]={18,28,23,25,30};
    for(uint64_t i=1;i<=5;i++){OriginAIEntityV20 e;
        if(originai_v20_entity(w,i,&e)||e.id!=i||e.species_kind!=1||e.species_detail!=0||e.name_len!=strlen(names[i-1])||memcmp(e.name_utf8,names[i-1],e.name_len)||e.age_years<ages[i-1])return 0;}
    return 1;
}
static int take_world(CanonicalSession *s,OriginAIWorldV20 *w){
    if(!canonical_founders(w)){originai_v20_close(w);return 0;}
    uint32_t old=atomic_load(&serial);
    do{if(old==UINT32_MAX){originai_v20_close(w);return 0;}}while(!atomic_compare_exchange_weak(&serial,&old,old+1));
    s->world=w;s->token=(uint64_t)old+1;s->next=0;return 1;
}
CanonicalSession *canonical_session_create(void){return calloc(1,sizeof(CanonicalSession));}
void canonical_session_close(CanonicalSession *s){if(s){if(s->world)originai_v20_close(s->world);free(s);}}
void canonical_response_free(char *p){free(p);}
/* Optional additive ABI. Existing v20 engines without the new header
 * continue to support the normal procedural canonical scene. */
static int local_source_hash(OriginAIWorldV20 *w,uint8_t out[64]){
#ifdef ORIGINAI_LOCAL_TERRAIN_V1
    uint32_t st=originai_v20_local_terrain_hash_v1(w,out);
    if(!st)return 1;
    return st==ORIGINAI_V20_INVALID?0:-1;
#else
    (void)w;(void)out;return 0;
#endif
}
static int hex_hash(const char *text){
    for(size_t i=0;i<64;i++)if(!((text[i]>='0'&&text[i]<='9')||(text[i]>='a'&&text[i]<='f')))return 0;
    return 1;
}
static void state(CanonicalSession *s,Json *j){
    OriginAIPopulationV20 p;OriginAIExecutionV20 execution;uint8_t hash[64];uint32_t st=originai_v20_population(s->world,&p);
    if(!st)st=originai_v20_execution(s->world,&execution);
    if(!st)st=originai_v20_hash(s->world,hash);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"scenario\":0,\"abi\":20,\"day\":%"PRIu32",\"pending_days\":%"PRIu32",\"living\":%"PRIu32",\"humans\":%"PRIu32",\"records\":%"PRIu32",\"game_over\":%s,\"tiers\":",s->token,p.completed_day,p.pending_days,p.living_entities,p.living_humans,p.total_records,p.game_over?"true":"false");u32s(j,p.tiers,5);add(j,",\"loaded_chunks\":%"PRIu32",\"chunk_cache_limit\":%"PRIu32",\"hash\":",execution.loaded_chunks,execution.chunk_cache_limit);quoted(j,hash,64);
    uint8_t source[64];int local=local_source_hash(s->world,source);
    if(local<0){fail(j,2);return;}
    add(j,",\"local_terrain_hash\":");if(local)quoted(j,source,64);else add(j,"null");
    add(j,"}");
}
static int idle_with_day(CanonicalSession *s,Json *j,uint32_t *day){
    OriginAIPopulationV20 p;uint32_t st=originai_v20_population(s->world,&p);
    if(st||p.pending_days){fail(j,st?st:ORIGINAI_V20_BUSY);return 0;}
    if(day)*day=p.completed_day;
    return 1;
}
static int idle(CanonicalSession *s,Json *j){return idle_with_day(s,j,NULL);}
#include "route_public.h"
#include "movement_public.h"
static void view(CanonicalSession *s,Json *j,char **a,int count){
    int32_t x,y;uint32_t w,h;uint64_t cursor;
    if(count!=6||!signed_text(a[1],-CELL_LIMIT,CELL_LIMIT-1,&x)||!signed_text(a[2],-CELL_LIMIT,CELL_LIMIT-1,&y)||!small(a[3],1,64,&w)||!small(a[4],1,64,&h)||!uint64_text(a[5],&cursor)||(int64_t)x+w>CELL_LIMIT||(int64_t)y+h>CELL_LIMIT){fail(j,1);return;}
    if(cursor && (cursor!=s->next||x!=s->query.x||y!=s->query.y||w!=s->query.width||h!=s->query.height)){fail(j,1);return;}
    OriginAIViewRequestV20 q={cursor,x,y,w,h};OriginAICitizenViewRowV20 rows[PAGE_CAP];OriginAIViewPageV20 p;
    uint32_t st=originai_v20_citizen_view(s->world,&q,rows,PAGE_CAP,&p);
    if(st){fail(j,st);return;}
    if(p.count>PAGE_CAP){fail(j,2);return;}
    s->query=q;s->next=p.next;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"scenario\":0,\"day\":%"PRIu32",\"next\":\"%"PRIu64"\",\"rows\":[",s->token,p.day,p.next);
    unsigned written=0;
    for(uint32_t i=0;i<p.count;i++){OriginAICitizenViewRowV20 *r=&rows[i];OriginAIViewRowV20 *b=&r->base;
        if(!b->id)continue;
        if(r->name_len>80){fail(j,2);return;}
        add(j,"%s{\"id\":\"%"PRIu64"\",\"appearance_seed\":\"%"PRIu64"\",\"species\":%"PRIu32",\"detail\":%"PRIu32",\"founder\":%"PRIu32",\"life_stage\":%"PRIu32",\"body\":%"PRIu32",\"cell_x\":%"PRId32",\"cell_y\":%"PRId32",\"age\":%"PRIu32",\"health\":%"PRIu32",\"fatigue\":%"PRIu32",\"goal\":%"PRIu32",\"plan_status\":%"PRIu32",\"purpose\":%"PRIu32",\"purpose_progress\":%"PRIu32",\"purpose_required\":%"PRIu32",\"purpose_review_day\":%"PRIu32",\"purpose_continuity\":%s,\"display_name\":",written++?",":"",b->id,r->appearance_seed,b->species,b->detail,r->founder,r->life_stage,r->presentation_body,b->x,b->y,b->age,b->health,b->fatigue,b->goal,b->status,b->purpose,b->progress,b->required,b->review_day,b->continuity?"true":"false");
        quoted(j,r->name,r->name_len);add(j,"}");
    }
    add(j,"]}");
}
static void chunk(CanonicalSession *s,Json *j,char **a,int count){
    int32_t x,y;
    if(count!=3||!signed_text(a[1],-CHUNK_LIMIT,CHUNK_LIMIT-1,&x)||!signed_text(a[2],-CHUNK_LIMIT,CHUNK_LIMIT-1,&y)){fail(j,1);return;}
    uint32_t day;if(!idle_with_day(s,j,&day))return;
    OriginAIChunkV20 c;uint32_t st=originai_v20_chunk(s->world,x,y,&c);if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"x\":%"PRId32",\"y\":%"PRId32",\"terrain\":%"PRIu32",\"travel_cost\":%"PRIu32",\"capacity\":",s->token,day,c.x,c.y,c.terrain,c.travel_cost);u64s(j,c.capacity,6);add(j,",\"available\":");u64s(j,c.available,6);
    /* Optional native storm inundation proxy, not rain/temperature or water
     * depth. Disabled/unavailable stays null, never fabricated zero weather. */
    uint32_t inundation=0;
    uint32_t hazard=originai_v20_inundation_at(s->world,x*32+16,y*32+16,day,&inundation);
    if(!hazard && inundation<=3)add(j,",\"storm_inundation\":%"PRIu32,inundation);
    else add(j,",\"storm_inundation\":null");
    add(j,"}");
}
static void weather_chunk(CanonicalSession *s,Json *j,char **a,int count){
    int32_t x,y;
    if(count!=3||!signed_text(a[1],-CHUNK_LIMIT,CHUNK_LIMIT-1,&x)||!signed_text(a[2],-CHUNK_LIMIT,CHUNK_LIMIT-1,&y)){fail(j,1);return;}
#ifdef ORIGINAI_COMPLETED_WEATHER_V1
    /* The getter already validates the completed idle day; do not call the
     * population API (which enumerates living tiers) or hash the world. */
    OriginAICompletedWeatherV20V1 w;uint32_t st=originai_v20_completed_weather_v1(s->world,x,y,&w);
    if(st){fail(j,st);return;}
    if(w.schema!=1||w.x!=x||w.y!=y||w.drought>1||w.storm>1){fail(j,2);return;}
    add(j,"{\"ok\":true,\"schema\":1,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"x\":%"PRId32",\"y\":%"PRId32",\"temperature_deci_c\":%"PRId32",\"rainfall_mm\":%"PRIu32",\"wind_kmh\":%"PRIu32",\"drought\":%s,\"storm\":%s,\"heat_exposure\":%"PRIu32",\"cold_exposure\":%"PRIu32"}",s->token,w.day,w.x,w.y,w.temperature_deci_c,w.rainfall_mm,w.wind_kmh,w.drought?"true":"false",w.storm?"true":"false",w.heat_exposure,w.cold_exposure);
#else
    (void)s;fail(j,1);
#endif
}
static void stats(CanonicalSession *s,Json *j,char **a,int count,int inspector){
    uint64_t id;if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}if(!idle(s,j))return;
    OriginAIEntityV20 e;OriginAIGoodsV20 g;OriginAIPopulationV20 p;uint8_t name[81];uint32_t len=0;
    uint32_t st=originai_v20_entity(s->world,id,&e);if(!st)st=originai_v20_personal_goods(s->world,id,&g);
    if(!st)st=originai_v20_display_name(s->world,id,name,sizeof name,&len);
    if(!st)st=originai_v20_population(s->world,&p);
    if(st||len>80){fail(j,st?st:2);return;}
    add(j,"{\"ok\":true,\"scope\":\"entity\",\"owner_id\":\"%"PRIu64"\",\"completed_day\":%"PRIu32",\"cell_x\":%"PRId32",\"cell_y\":%"PRId32",\"life\":%"PRIu32",\"age\":%"PRIu32",\"health\":%"PRIu32",\"name\":",id,p.completed_day,e.x,e.y,e.life,e.age_years,e.health);
    quoted(j,name,len);add(j,",\"raw\":");u32s(j,e.inventory,6);add(j,",\"goods\":");u32s(j,g.amounts,15);
    if(inspector){
        /* These are explicitly public canonical v20 records. Earlier ABI
         * detailed plan/need/lease readers reject this versioned handle. */
        OriginAIMedicalVitalsV20 m;OriginAIWorkProfileV20 w;
        st=originai_v20_medical_vitals(s->world,id,&m);
        if(!st)st=originai_v20_work_profile(s->world,id,&w);
        if(st||m.actor!=id||w.actor!=id||m.health!=e.health){fail(j,st?st:2);return;}
        add(j,",\"world_key\":\"native-canonical-%"PRIu64"\",\"fatigue\":%"PRIu32",\"skill\":%"PRIu32",\"medical_day\":%"PRIu32",\"injury\":%"PRIu32",\"illness\":%"PRIu32",\"injury_recovered\":%"PRIu32",\"illness_recovered\":%"PRIu32",\"medicine_used\":%s,\"destination\":",s->token,e.fatigue,e.skill,m.day,m.injury,m.illness,m.injury_recovered,m.illness_recovered,m.medicine_used?"true":"false");
        if(e.has_destination)add(j,"{\"x\":%"PRId32",\"y\":%"PRId32"}",e.destination_x,e.destination_y);
        else add(j,"null");
        add(j,",\"practice\":");
        if(w.present){
            add(j,"{\"last_job\":\"%"PRIu64"\",\"last_day\":%"PRIu32",\"last_domain\":%"PRIu32",\"last_units\":%"PRIu32",\"days\":",w.last_job,w.last_day,w.last_domain,w.last_units);
            u32s(j,w.days,5);add(j,",\"work\":");u32s(j,w.work,5);add(j,"}");
        }else add(j,"null");
        /* Inspect only the newest 20 retained jobs. A direct worker lease is
         * evidence of that request, never a claim about all occupations. */
        uint32_t total;st=originai_v20_processing_count(s->world,&total);
        if(st||total>20000u){fail(j,st?st:2);return;}
        uint32_t limit=total<20u?total:20u;
        OriginAIProcessingV20 active={0};
        for(uint32_t i=0;i<limit;i++){
            OriginAIProcessingV20 job;
            st=originai_v20_processing(s->world,total-i,&job);
            if(st){fail(j,st);return;}
            if(job.worker==id&&job.state==ORIGINAI_V20_PROCESS_OPEN){active=job;break;}
        }
        add(j,",\"processing_window\":%"PRIu32",\"processing_total\":%"PRIu32",\"active_processing\":",limit,total);
        if(active.id)add(j,"{\"id\":\"%"PRIu64"\",\"site\":\"%"PRIu64"\",\"recipe\":%"PRIu32",\"progress\":%"PRIu32",\"required\":%"PRIu32",\"lease_until\":%"PRIu32"}",active.id,active.settlement,active.recipe,active.progress,active.required,active.lease_until);
        else add(j,"null");
    }
    add(j,"}");
}
static void autonomy(CanonicalSession *s,Json *j,char **a,int count,int camp){
    if(!idle(s,j))return;
    if(count==2){
        uint32_t enabled;if(!small(a[1],0,1,&enabled)){fail(j,1);return;}
        uint32_t st=camp?originai_v20_set_camp_reserves(s->world,enabled):originai_v20_set_settlement_autonomy(s->world,enabled);
        if(st){fail(j,st);return;}s->next=0;
    }else if(count!=1){fail(j,1);return;}
    uint32_t enabled,reserves;OriginAISettlementLifecycleCountsV20 c;
    uint32_t st=originai_v20_settlement_autonomy(s->world,&enabled);
    if(!st)st=originai_v20_camp_reserves(s->world,&reserves);
    if(!st)st=originai_v20_settlement_lifecycle_counts(s->world,&c);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"autonomy\":%s,\"camp_reserves\":%s,\"occupied\":%"PRIu32",\"vacant\":%"PRIu32",\"abandoned\":%"PRIu32"}",enabled?"true":"false",reserves?"true":"false",c.occupied,c.vacant,c.abandoned);
}
/* Native settlements.rs validates retained IDs contiguous 1..next_id-1;
 * the lifecycle counts include occupied, vacant and abandoned sites.
 * Never enumerate or allocate the whole planet/population. */
static void settlement_page(CanonicalSession *s,Json *j,char **a,int count){
    uint32_t first,limit;if(count!=3||!small(a[1],1,10001,&first)||!small(a[2],1,50,&limit)){fail(j,1);return;}
    if(!idle(s,j))return;
    OriginAISettlementLifecycleCountsV20 c;OriginAIPopulationV20 p;
    uint32_t st=originai_v20_settlement_lifecycle_counts(s->world,&c);
    if(!st)st=originai_v20_population(s->world,&p);
    if(st){fail(j,st);return;}
    uint64_t total=(uint64_t)c.occupied+c.vacant+c.abandoned;
    if(total>10000u||first>total+1){fail(j,1);return;}
    uint64_t end=(uint64_t)first+limit;if(end>total+1)end=total+1;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"total\":%"PRIu64",\"next\":%"PRIu64",\"rows\":[",s->token,p.completed_day,total,end<=total?end:0);
    for(uint64_t id=first;id<end;id++){
        OriginAISettlementV20 site;OriginAISettlementLifecycleV20 l;OriginAIGoodsV20 g;
        st=originai_v20_settlement(s->world,id,&site);
        if(!st)st=originai_v20_settlement_lifecycle(s->world,id,&l);
        if(!st)st=originai_v20_goods(s->world,id,&g);
        if(st||site.id!=id||l.settlement!=id||site.name_len>80||site.member_count!=l.residents){fail(j,st?st:2);return;}
        add(j,"%s{\"id\":\"%"PRIu64"\",\"name\":",id==first?"":",",id);quoted(j,site.name_utf8,site.name_len);
        add(j,",\"cell_x\":%"PRId32",\"cell_y\":%"PRId32",\"members\":%"PRIu32",\"capacity\":%"PRIu32",\"lifecycle\":%"PRIu32",\"autonomous\":%s,\"founded_present\":%s,\"founded_day\":%"PRIu32",\"shelter\":%s,\"storage\":%s,\"project\":%"PRIu32",\"work\":%"PRIu32",\"required\":%"PRIu32",\"raw\":",site.x,site.y,site.member_count,site.capacity,l.status,l.autonomous_founder?"true":"false",l.founded_present?"true":"false",l.founded_day,site.shelter?"true":"false",site.storage?"true":"false",site.project_kind,site.project_work,site.project_required);
        u32s(j,site.stock,6);add(j,",\"goods\":");u32s(j,g.amounts,15);add(j,"}");
    }
    add(j,"]}");
}
static void build_proposal(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,site;uint32_t kind;
    if(count!=4||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&site)||!site||!small(a[3],1,2,&kind)){fail(j,1);return;}
    if(!idle(s,j))return;
    uint32_t st=originai_v20_build(s->world,actor,site,kind);s->next=0;
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"proposal\":%"PRIu32",\"settlement\":\"%"PRIu64"\"}",kind,site);
}
static void supply_proposal(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,site,task;uint32_t resource,amount,priority;
    if(count!=6||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&site)||!site||!small(a[3],0,5,&resource)||!small(a[4],1,1000,&amount)||!small(a[5],0,100,&priority)){fail(j,1);return;}
    if(!idle(s,j))return;
    uint32_t st=originai_v20_post_supply(s->world,actor,site,resource,amount,priority,&task);s->next=0;
    if(st){fail(j,st);return;}add(j,"{\"ok\":true,\"task\":\"%"PRIu64"\"}",task);
}
static void supply_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t id;uint32_t day;
    if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    OriginAISupplyTaskV20 t;uint32_t st=originai_v20_supply_task(s->world,id,&t);
    if(st||t.id!=id){fail(j,st?st:2);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"id\":\"%"PRIu64"\",\"site\":\"%"PRIu64"\",\"resource\":%"PRIu32",\"state\":%"PRIu32",\"priority\":%"PRIu32",\"required\":%"PRIu32",\"progress\":%"PRIu32",\"posted_day\":%"PRIu32",\"workers\":%"PRIu32"}",s->token,day,t.id,t.settlement,t.resource,t.state,t.priority,t.required,t.progress,t.posted_day,t.workers);
}
static void supply_cancel(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,task;uint32_t day;
    if(count!=3||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&task)||!task){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    /* The native owner validates that this is an open supply task and
     * that the selected actor is a living, co-located settlement member.
     * Already delivered stock stays owned by the settlement. */
    uint32_t st=originai_v20_cancel_supply(s->world,actor,task);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"task\":\"%"PRIu64"\"}",s->token,day,task);
}

/* Strategic agenda only: no direct expedition, labor or research assignment.
 * Read bounded recent global records (then filter to selected site), plus
 * returned local observations. No chunk-generation or resource grants. */
static void knowledge_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t site;uint32_t day,archives=0,expeditions=0,researches=0,effective=0;
    if(count!=2||!uint64_text(a[1],&site)||!site){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    OriginAIScienceAgendaV20 ag;OriginAISurveyTechnologyV20 tech;
    uint32_t st=originai_v20_science_agenda(s->world,site,&ag);
    if(!st)st=originai_v20_survey_technology(s->world,site,&tech);
    if(!st)st=originai_v20_effective_survey_days(s->world,site,day,&effective);
    if(!st)st=originai_v20_archive_count(s->world,site,&archives);
    if(!st)st=originai_v20_expedition_count(s->world,&expeditions);
    if(!st)st=originai_v20_research_count(s->world,&researches);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"site\":\"%"PRIu64"\",\"archive_count\":%u,\"global_expeditions\":%u,\"global_research\":%u,\"survey_days\":%u,\"agenda\":",s->token,day,site,archives,expeditions,researches,effective);
    if(ag.present)add(j,"{\"proposer\":\"%"PRIu64"\",\"x\":%d,\"y\":%d,\"resource\":%u,\"configured_day\":%u}",ag.proposer,ag.target_x,ag.target_y,ag.resource,ag.configured_day);
    else add(j,"null");
    add(j,",\"technology\":");
    if(tech.present)add(j,"{\"research\":\"%"PRIu64"\",\"learned_day\":%u,\"survey_days\":%u}",tech.research,tech.learned_day,tech.survey_days);
    else add(j,"null");
    add(j,",\"observations\":[");
    for(uint32_t i=archives>8?archives-8:0;i<archives;i++){
        OriginAIObservationV20 o;st=originai_v20_archive_observation(s->world,site,i,&o);
        if(st||!o.present||o.settlement!=site){fail(j,st?st:2);return;}
        add(j,"%s{\"expedition\":\"%"PRIu64"\",\"observer\":\"%"PRIu64"\",\"x\":%d,\"y\":%d,\"resource\":%u,\"terrain\":%u,\"day\":%u,\"available\":\"%"PRIu64"\",\"capacity\":\"%"PRIu64"\"}",i==(archives>8?archives-8:0)?"":",",o.expedition,o.observer,o.x,o.y,o.resource,o.terrain,o.day,o.available,o.capacity);
    }
    add(j,"],\"expeditions\":[");
    unsigned written=0;
    for(uint64_t id=expeditions>8?expeditions-7:1;id<=expeditions;id++){
        OriginAIExpeditionV20 e;st=originai_v20_expedition(s->world,id,&e);
        if(st||e.id!=id){fail(j,st?st:2);return;}
        if(e.settlement!=site)continue;
        add(j,"%s{\"id\":\"%"PRIu64"\",\"actor\":\"%"PRIu64"\",\"status\":%u,\"consent\":%u,\"resource\":%u,\"x\":%d,\"y\":%d,\"posted_day\":%u,\"route_steps\":%u,\"required\":%u,\"progress\":%u,\"food_used\":%u,\"water_used\":%u}",written++?",":"",id,e.actor,e.status,e.consent,e.resource,e.x,e.y,e.posted_day,e.route_steps,e.required_survey_days,e.survey_progress,e.food_used,e.water_used);
    }
    add(j,"],\"research\":[");written=0;
    for(uint64_t id=researches>8?researches-7:1;id<=researches;id++){
        OriginAIResearchV20 r;st=originai_v20_research(s->world,id,&r);
        if(st||r.id!=id){fail(j,st?st:2);return;}
        if(r.settlement!=site)continue;
        add(j,"%s{\"id\":\"%"PRIu64"\",\"status\":%u,\"progress\":%u,\"posted_day\":%u,\"refusals\":%u,\"lead\":\"%"PRIu64"\",\"reserved\":",written++?",":"",id,r.status,r.progress,r.posted_day,r.refusals,r.lead);
        u32s(j,r.reserved,6);add(j,"}");
    }
    add(j,"]}");
}
static void knowledge_agenda(CanonicalSession *s,Json *j,char **a,int count,int clear){
    uint64_t actor,site;int32_t x=0,y=0;uint32_t resource=0,day;
    if(count!=(clear?3:6)||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&site)||!site||
       (!clear&&(!signed_text(a[3],-CELL_LIMIT,CELL_LIMIT-1,&x)||!signed_text(a[4],-CELL_LIMIT,CELL_LIMIT-1,&y)||!small(a[5],0,5,&resource)))){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=clear?originai_v20_clear_science_agenda(s->world,actor,site):originai_v20_configure_science_agenda(s->world,actor,site,x,y,resource);
    if(st){fail(j,st);return;}
    s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"site\":\"%"PRIu64"\"}",s->token,day,site);
}

/* Only public fictional game health and voluntary sanitation service.
 * Recent global records are bounded and never treated as all local events. */
static void sanitation_row(Json *j,const OriginAISanitationV20 *r){
    add(j,"{\"id\":\"%"PRIu64"\",\"site\":\"%"PRIu64"\",\"proposer\":\"%"PRIu64"\",\"worker\":\"%"PRIu64"\",\"posted_day\":%u,\"status\":%u,\"refusals\":%u,\"ended_day\":",r->id,r->settlement,r->proposer,r->worker,r->posted_day,r->status,r->refusals);
    if(r->ended_present)add(j,"%u",r->ended_day);else add(j,"null");
    add(j,"}");
}
static void wellbeing_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t site,actor;uint32_t day,number=0;
    if(count!=3||!uint64_text(a[1],&site)||!site||!uint64_text(a[2],&actor)){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    OriginAISanitationServiceV20 service;OriginAIDiseasePopulationV20 disease;OriginAIMedicalAidSummaryV20 aid;
    OriginAIGoodsV20 goods;OriginAISettlementV20 settlement;
    uint32_t st=originai_v20_sanitation_service(s->world,site,&service);
    if(!st)st=originai_v20_sanitation_count(s->world,&number);
    if(!st)st=originai_v20_disease_population(s->world,&disease);
    if(!st)st=originai_v20_medical_aid_summary(s->world,&aid);
    if(!st)st=originai_v20_goods(s->world,site,&goods);
    if(!st)st=originai_v20_settlement(s->world,site,&settlement);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"site\":\"%"PRIu64"\",\"potable\":%u,\"medicine\":%u,\"service_today\":%s,\"service_next\":%s,\"reserved\":%u,\"global_spent\":\"%"PRIu64"\",\"global_jobs\":%u,\"global_aid\":\"%"PRIu64"\",\"global_disease\":",s->token,day,site,goods.amounts[13],settlement.stock[5],service.active?"true":"false",service.next_day_active?"true":"false",service.reserved,service.spent_total,number,aid.total);
    u32s(j,disease.stages,4);add(j,",\"resident\":");
    OriginAIEntityV20 e;OriginAIMedicalVitalsV20 v;OriginAIDiseaseV20 d;OriginAIMedicalDonorV20 donor;
    if(actor&&!originai_v20_entity(s->world,actor,&e)&&e.life==1&&e.species_kind==1&&!originai_v20_medical_vitals(s->world,actor,&v)&&!originai_v20_disease(s->world,actor,&d)&&!originai_v20_medical_donor(s->world,actor,&donor)){
        add(j,"{\"id\":\"%"PRIu64"\",\"stage\":%u,\"health\":%u,\"injury\":%u,\"illness\":%u,\"injury_recovered\":%u,\"illness_recovered\":%u,\"medicine_used\":%s,\"medical_day\":%u,\"donated\":\"%"PRIu64"\",\"medicine_owned\":%u}",actor,d.stage,v.health,v.injury,v.illness,v.injury_recovered,v.illness_recovered,v.medicine_used?"true":"false",v.day,donor.donated,e.inventory[5]);
    }else add(j,"null");
    add(j,",\"jobs\":[");unsigned written=0;
    for(uint64_t id=number>8?number-7:1;id<=number;id++){
        OriginAISanitationV20 r;st=originai_v20_sanitation(s->world,id,&r);
        if(st||r.id!=id){fail(j,st?st:2);return;}
        if(r.settlement!=site)continue;
        if(written++)add(j,",");
        sanitation_row(j,&r);
    }
    add(j,"],\"aid\":[");
    if(aid.retained){
        uint64_t start=aid.retained>8?aid.newest_event-7:aid.oldest_event;
        unsigned n=aid.retained>8?8:aid.retained;
        for(unsigned i=0;i<n;i++){
            OriginAIMedicalAidEventV20 r;st=originai_v20_medical_aid_event(s->world,start+i,&r);
            if(st||r.id!=start+i){fail(j,st?st:2);return;}
            add(j,"%s{\"id\":\"%"PRIu64"\",\"donor\":\"%"PRIu64"\",\"patient\":\"%"PRIu64"\",\"day\":%u,\"x\":%d,\"y\":%d}",i?",":"",r.id,r.donor,r.patient,r.day,r.x,r.y);
        }
    }add(j,"]}");
}
static void sanitation_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t id;uint32_t day;
    if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    OriginAISanitationV20 r;uint32_t st=originai_v20_sanitation(s->world,id,&r);
    if(st||r.id!=id){fail(j,st?st:2);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"job\":",s->token,day);sanitation_row(j,&r);add(j,"}");
}
static void sanitation_action(CanonicalSession *s,Json *j,char **a,int count,int cancel){
    uint64_t actor,id,job=0;uint32_t day;
    if(count!=3||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&id)||!id){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=cancel?originai_v20_cancel_sanitation(s->world,actor,id):originai_v20_offer_sanitation(s->world,actor,id,&job);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"job\":\"%"PRIu64"\"}",s->token,day,cancel?id:job);
}

/* Native construction at an existing settlement only. The v20 public
 * snapshot has no task worker/refusal or construction-history query. */
static void construction_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t id;uint32_t day;
    if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    OriginAISettlementV20 site;OriginAIConditionV20 conditions[2];
    uint32_t st=originai_v20_settlement(s->world,id,&site);
    for(uint32_t i=0;!st&&i<2;i++)st=originai_v20_condition(s->world,id,i+1,&conditions[i]);
    if(st||site.id!=id){fail(j,st?st:2);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"site\":\"%"PRIu64"\",\"x\":%d,\"y\":%d,\"capacity\":%u,\"members\":%u,\"project\":%u,\"work\":%u,\"required\":%u,\"raw\":",s->token,day,id,site.x,site.y,site.capacity,site.member_count,site.project_kind,site.project_work,site.project_required);
    u32s(j,site.stock,6);add(j,",\"conditions\":[");
    for(uint32_t i=0;i<2;i++){
        OriginAIConditionV20 *r=&conditions[i];
        unsigned built=i?site.storage:site.shelter;
        if((!built)!=(!r->present)){fail(j,2);return;}
        if(i)add(j,",");
        if(!r->present){add(j,"null");continue;}
        add(j,"{\"kind\":%u,\"built_day\":%u,\"durability\":%u,\"last_inspection\":%u,\"repairs\":%u,\"material\":",i+1,r->built_day,r->durability,r->last_inspection,r->repairs);
        u32s(j,r->material,6);add(j,"}");
    }
    add(j,"]}");
}
static void construction_cancel(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,id;uint32_t day;
    if(count!=3||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&id)||!id){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=originai_v20_cancel_build(s->world,actor,id);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"site\":\"%"PRIu64"\"}",s->token,day,id);
}

static void society_page(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t first;uint32_t limit;
    if(count!=3||!uint64_text(a[1],&first)||!first||!small(a[2],1,SOCIETY_PAGE_CAP,&limit)){fail(j,1);return;}
    SocietyPublicPage page;uint32_t st=society_collect(s->world,first,limit,&page);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"first\":\"%"PRIu64"\",\"next\":\"%"PRIu64"\",\"records\":%u,\"living\":%u,\"humans\":%u,\"births\":\"%"PRIu64"\",\"life_ended\":\"%"PRIu64"\",\"guardianships\":\"%"PRIu64"\",\"tiers\":",s->token,page.day,page.first,page.next,page.records,page.living,page.humans,page.births,page.life_ended,page.guardianships);
    u32s(j,page.tiers,5);add(j,",\"rows\":[");
    for(uint32_t i=0;i<page.count;i++){
        const SocietyRecord *r=&page.rows[i];
        add(j,"%s{\"id\":\"%"PRIu64"\",\"species\":%u,\"detail\":%u,\"life\":%u,\"age\":%u,\"lod\":%u,\"stage\":%u,\"name\":",i?",":"",r->id,r->species,r->detail,r->life,r->age,r->lod,r->stage);quoted(j,r->name,r->name_len);
        add(j,",\"birth_day\":");if(r->birth_present)add(j,"%u",r->birth_day);else add(j,"null");
        add(j,",\"parents\":");u64s(j,r->parents,2);add(j,",\"guardians\":");u64s(j,r->guardians,r->guardian_count);add(j,"}");
    }
    add(j,"],\"events\":[");
    for(uint32_t i=0;i<page.event_count;i++){
        const SocietyPublicEvent *e=&page.events[i];
        add(j,"%s{\"actor\":\"%"PRIu64"\",\"peer\":\"%"PRIu64"\",\"day\":%u,\"kind\":%u,\"life\":%u}",i?",":"",e->actor,e->peer,e->day,e->kind,e->life);
    }
    add(j,"]}");
}

static void trade_resident_json(Json *j,const TradeResident *r){
    if(!r->present){add(j,"null");return;}
    add(j,"{\"id\":\"%"PRIu64"\",\"age\":%u,\"health\":%u,\"x\":%d,\"y\":%d,\"raw\":",r->id,r->age,r->health,r->x,r->y);u32s(j,r->raw,6);
    add(j,",\"goods\":");u32s(j,r->goods,15);add(j,"}");
}
static void trade_barter_json(Json *j,const OriginAIBarterV20 *b){
    add(j,"{\"id\":\"%"PRIu64"\",\"maker\":\"%"PRIu64"\",\"receiver\":\"%"PRIu64"\",\"offered\":[%u,%u,%u],\"requested\":[%u,%u,%u],\"posted\":%u,\"expires\":%u,\"status\":%u,\"resolved\":",b->id,b->maker,b->receiver,b->offered.kind,b->offered.asset,b->offered.amount,b->requested.kind,b->requested.asset,b->requested.amount,b->posted_day,b->expires_day,b->status);
    if(b->resolved)add(j,"%u",b->resolved_day);else add(j,"null");add(j,"}");
}
static void trade_cargo_json(Json *j,const OriginAICargoV20 *c){
    add(j,"{\"id\":\"%"PRIu64"\",\"actor\":\"%"PRIu64"\",\"receiver\":\"%"PRIu64"\",\"source\":\"%"PRIu64"\",\"destination\":\"%"PRIu64"\",\"resource\":%u,\"amount\":%u,\"posted\":%u,\"route_steps\":%u,\"consent\":%u,\"status\":%u,\"receiver_present\":%s,\"ended\":",c->id,c->actor,c->receiver,c->source,c->destination,c->resource,c->amount,c->posted_day,c->route_steps,c->consent,c->status,c->receiver_present?"true":"false");
    if(c->ended_present)add(j,"%u,\"end_cell\":[%d,%d]",c->ended_day,c->end_x,c->end_y);
    else add(j,"null,\"end_cell\":null");
    add(j,"}");
}
static void trade_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,peer;
    if(count!=3||!uint64_text(a[1],&actor)||!uint64_text(a[2],&peer)){fail(j,1);return;}
    TradePublicPage p;uint32_t st=trade_collect(s->world,actor,peer,&p);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"occupied\":%u,\"barter_count\":%u,\"cargo_count\":%u,\"auto_barter\":%s,\"auto_cargo\":%s,\"demand_cargo\":%s,\"autonomous_barter_accepted\":%u,\"demand_delivered\":%u,\"credited\":",s->token,p.day,p.occupied,p.barter_count,p.cargo_count,p.auto_barter.enabled?"true":"false",p.auto_cargo.enabled?"true":"false",p.demand.enabled?"true":"false",p.auto_barter.accepted,p.demand.delivered);
    u64s(j,p.demand.credited,6);add(j,",\"delivered\":");u64s(j,p.totals.delivered,6);
    add(j,",\"actor\":");trade_resident_json(j,&p.actor);add(j,",\"peer\":");trade_resident_json(j,&p.peer);
    add(j,",\"barter\":[");for(unsigned i=0;i<p.barter_rows;i++){if(i)add(j,",");trade_barter_json(j,&p.barter[i]);}
    add(j,"],\"cargo\":[");for(unsigned i=0;i<p.cargo_rows;i++){if(i)add(j,",");trade_cargo_json(j,&p.cargo[i]);}
    add(j,"]}");
}
static void trade_lookup(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t id;uint32_t kind,day;
    if(count!=3||!small(a[1],0,1,&kind)||!uint64_text(a[2],&id)||!id){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    OriginAIBarterV20 b;OriginAICargoV20 c;uint32_t st=kind?originai_v20_cargo(s->world,id,&c):originai_v20_barter(s->world,id,&b);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"kind\":%u,\"record\":",s->token,day,kind);
    if(kind)trade_cargo_json(j,&c);else trade_barter_json(j,&b);add(j,"}");
}
static void trade_policy(CanonicalSession *s,Json *j,char **a,int count){
    uint32_t kind,on,day;
    if(count!=3||!small(a[1],0,2,&kind)||!small(a[2],0,1,&on)){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    if(kind&&on){
        OriginAISettlementLifecycleCountsV20 p;uint32_t st=originai_v20_settlement_lifecycle_counts(s->world,&p);
        if(st||p.occupied<2){fail(j,st?st:1);return;}
    }
    uint32_t st=kind==0?originai_v20_set_auto_barter(s->world,on):kind==1?originai_v20_set_cargo_autonomy(s->world,on):originai_v20_set_demand_cargo(s->world,on);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"kind\":%u,\"enabled\":%s}",s->token,day,kind,on?"true":"false");
}
static int trade_leg(char **a,uint32_t *kind,uint32_t *asset,uint32_t *amount){
    return small(a[0],0,1,kind)&&small(a[1],*kind?1:0,*kind?14:5,asset)&&small(a[2],1,100,amount);
}
static void trade_offer(CanonicalSession *s,Json *j,char **a,int count,int cargo){
    uint64_t actor,peer,id=0;uint32_t day,k1=0,k2=0,r1=0,r2=0,n1=0,n2=0;
    if(count!=(cargo?5:9)||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&peer)||!peer||actor==peer||
       (cargo?(!small(a[3],2,4,&r1)||!small(a[4],1,20,&n1)):(!trade_leg(a+3,&k1,&r1,&n1)||!trade_leg(a+6,&k2,&r2,&n2)||(k1==k2&&r1==r2)))){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=cargo?originai_v20_offer_cargo(s->world,actor,peer,r1,n1,&id):originai_v20_offer_barter(s->world,actor,peer,k1,r1,n1,k2,r2,n2,&id);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"kind\":%d,\"id\":\"%"PRIu64"\"}",s->token,day,cargo,id);
}
static void trade_cancel(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,id;uint32_t kind,day;
    if(count!=4||!small(a[1],0,1,&kind)||!uint64_text(a[2],&actor)||!actor||!uint64_text(a[3],&id)||!id){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=kind?trade_cancel_cargo_exact(s->world,actor,id):originai_v20_cancel_barter(s->world,actor,id);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"kind\":%u,\"id\":\"%"PRIu64"\"}",s->token,day,kind,id);
}

static void farm_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t id;
    if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}
    FarmPublicPage p;uint32_t st=farm_collect(s->world,id,&p);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"site\":\"%"PRIu64"\",\"raw\":",s->token,p.day,id);
    u32s(j,p.site.stock,6);add(j,",\"goods\":");u32s(j,p.stock.amounts,15);
    add(j,",\"soil_enabled\":%s,\"sown\":\"%"PRIu64"\",\"failed\":\"%"PRIu64"\",\"harvested\":\"%"PRIu64"\",\"irrigated_total\":\"%"PRIu64"\",\"crop\":",p.soil_summary.enabled?"true":"false",p.totals.sown_seeds,p.totals.failed_crops,p.totals.cultivated_food,p.totals.irrigation_water);
    OriginAICropV20 *c=&p.crop;
    if(c->present)add(j,"{\"planted_day\":%u,\"last_growth_day\":%u,\"growth\":%u,\"moisture\":%u,\"health\":%u,\"fertility\":%u,\"irrigated\":%u,\"dry_days\":%u,\"ripe\":%s,\"yield\":%u}",c->planted_day,c->last_growth_day,c->growth,c->moisture,c->health,c->fertility,c->irrigated,c->dry_days,c->ripe?"true":"false",c->yield_units);
    else add(j,"null");
    OriginAISoilSiteV20 *r=&p.soil;
    add(j,",\"soil\":{\"supported\":%s,\"present\":%s,\"base\":%u,\"current\":%u,\"harvests\":%u,\"amendments\":%u,\"depleted\":\"%"PRIu64"\",\"recovered\":\"%"PRIu64"\",\"compost_recovered\":\"%"PRIu64"\",\"last_harvest\":",r->supported?"true":"false",r->present?"true":"false",r->base,r->current,r->harvests,r->amendments,r->depleted,r->natural_recovered,r->compost_recovered);
    if(r->harvest_present)add(j,"%u",r->last_harvest_day);else add(j,"null");
    add(j,",\"fallow_anchor\":");if(r->fallow_present)add(j,"%u",r->fallow_anchor);else add(j,"null");
    add(j,",\"last_amend_day\":");if(r->amend_present)add(j,"%u",r->last_amend_day);else add(j,"null");
    add(j,",\"last_amender\":");if(r->amend_present)add(j,"\"%"PRIu64"\"",r->last_amender);else add(j,"null");
    add(j,",\"planted_fertility\":");if(r->plant_present)add(j,"%u",r->planted_fertility);else add(j,"null");
    add(j,"},\"recipes\":[");
    for(unsigned i=0;i<4;i++){
        OriginAIRecipeV20 *v=&p.recipes[i];
        add(j,"%s{\"id\":%u,\"labor\":%u,\"skill\":%u,\"tool\":%s,\"raw\":",i?",":"",farm_recipe_ids[i],v->labor,v->skill,v->needs_tool?"true":"false");u32s(j,v->raw,6);
        add(j,",\"input\":");u32s(j,v->input,15);add(j,",\"output\":");u32s(j,v->output,15);add(j,"}");
    }
    add(j,"]}");
}
static void soil_policy(CanonicalSession *s,Json *j,char **a,int count){
    uint32_t enabled,day;
    if(count!=2||!small(a[1],0,1,&enabled)){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=originai_v20_set_soil_care(s->world,enabled);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"enabled\":%s}",s->token,day,enabled?"true":"false");
}

static void work_status(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor;
    if(count!=2||!uint64_text(a[1],&actor)){fail(j,1);return;}
    WorkPublicPage p;uint32_t st=work_collect(s->world,actor,&p);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"enabled\":%s,\"profiles\":%u,\"threshold\":%u,\"days\":",s->token,p.day,p.summary.enabled?"true":"false",p.summary.profiles,ORIGINAI_V20_PRACTICE_THRESHOLD);
    u64s(j,p.summary.days,5);add(j,",\"work\":");u64s(j,p.summary.work,5);add(j,",\"bonus\":");u64s(j,p.summary.bonus,5);add(j,",\"domains\":");u32s(j,p.domains,WORK_RECIPE_COUNT);
    add(j,",\"resident\":");
    if(!p.actor_present)add(j,"null");
    else{
        add(j,"{\"id\":\"%"PRIu64"\",\"skill\":%u,\"health\":%u,\"fatigue\":%u,\"age\":%u,\"x\":%d,\"y\":%d,\"practice\":",p.actor,p.skill,p.health,p.fatigue,p.age,p.x,p.y);
        if(!p.profile.present)add(j,"null");
        else{
            add(j,"{\"last_job\":\"%"PRIu64"\",\"last_day\":%u,\"last_domain\":%u,\"last_units\":%u,\"days\":",p.profile.last_job,p.profile.last_day,p.profile.last_domain,p.profile.last_units);
            u32s(j,p.profile.days,5);add(j,",\"work\":");u32s(j,p.profile.work,5);add(j,"}");
        }
        add(j,"}");
    }
    add(j,"}");
}
static void work_policy(CanonicalSession *s,Json *j,char **a,int count){
    uint32_t enabled,day;
    if(count!=2||!small(a[1],0,1,&enabled)){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=originai_v20_set_work_proficiency(s->world,enabled);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%u,\"enabled\":%s}",s->token,day,enabled?"true":"false");
}

/* ABI20 indexed native recipes are distinct from OriginFall's manual catalog.
 * No recipe, stock, skill, consent or facility is created by this projection. */
#define RECIPE_COUNT 17u
#define PROCESSING_LIMIT 20000u
static void recipes(CanonicalSession *s,Json *j,int count){
    uint32_t day;if(count!=1){fail(j,1);return;}if(!idle_with_day(s,j,&day))return;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"rows\":[",s->token,day);
    for(uint32_t id=0;id<RECIPE_COUNT;id++){
        OriginAIRecipeV20 r;uint32_t st=originai_v20_recipe(s->world,id,&r);
        if(st){fail(j,st);return;}
        add(j,"%s{\"id\":%"PRIu32",\"labor\":%"PRIu32",\"skill\":%"PRIu32",\"needs_tool\":%s,\"special\":%s,\"raw\":",id?",":"",id,r.labor,r.skill,r.needs_tool?"true":"false",r.special?"true":"false");
        u32s(j,r.raw,6);add(j,",\"input\":");u32s(j,r.input,15);add(j,",\"output\":");u32s(j,r.output,15);add(j,"}");
    }
    add(j,"]}");
}
static void production_site(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t id;uint32_t day;
    if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}if(!idle_with_day(s,j,&day))return;
    OriginAISettlementV20 site;OriginAIGoodsV20 goods;OriginAIConditionV20 shelter,storage;OriginAICropV20 crop;OriginAIUtilityV20 utility;OriginAIChunkV20 terrain;
    uint32_t st=originai_v20_settlement(s->world,id,&site);
    if(!st)st=originai_v20_goods(s->world,id,&goods);
    if(!st)st=originai_v20_condition(s->world,id,1,&shelter);
    if(!st)st=originai_v20_condition(s->world,id,2,&storage);
    if(!st)st=originai_v20_crop(s->world,id,&crop);
    if(!st)st=originai_v20_utilities(s->world,id,&utility);
    if(!st)st=originai_v20_chunk(s->world,(site.x<0?(site.x-31)/32:site.x/32),(site.y<0?(site.y-31)/32:site.y/32),&terrain);
    if(st||site.id!=id){fail(j,st?st:2);return;}
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"id\":\"%"PRIu64"\",\"members\":%"PRIu32",\"cell_x\":%"PRId32",\"cell_y\":%"PRId32",\"capacity\":%"PRIu32",\"terrain\":%"PRIu32",\"tool_uses\":%"PRIu32",\"shelter_present\":%s,\"shelter_durability\":%"PRIu32",\"storage_present\":%s,\"storage_durability\":%"PRIu32",\"crop_present\":%s,\"crop_ripe\":%s,\"crop_yield\":%"PRIu32",\"heat_jobs\":%"PRIu32",\"last_heat_day\":%"PRIu32",\"raw\":",s->token,day,id,site.member_count,site.x,site.y,site.capacity,terrain.terrain,goods.tool_uses,shelter.present?"true":"false",shelter.durability,storage.present?"true":"false",storage.durability,crop.present?"true":"false",crop.ripe?"true":"false",crop.yield_units,utility.heat_jobs,utility.last_heat_day);
    u32s(j,site.stock,6);add(j,",\"goods\":");u32s(j,goods.amounts,15);add(j,"}");
}
static void processing_row(Json *j,const OriginAIProcessingV20 *p){
    add(j,"{\"id\":\"%"PRIu64"\",\"site\":\"%"PRIu64"\",\"worker\":\"%"PRIu64"\",\"recipe\":%"PRIu32",\"state\":%"PRIu32",\"priority\":%"PRIu32",\"posted_day\":%"PRIu32",\"progress\":%"PRIu32",\"required\":%"PRIu32",\"lease_until\":%"PRIu32",\"refusals\":%"PRIu32",\"releases\":%"PRIu32",\"result_units\":%"PRIu32",\"raw\":",p->id,p->settlement,p->worker,p->recipe,p->state,p->priority,p->posted_day,p->progress,p->required,p->lease_until,p->refusals,p->releases,p->result_units);
    u32s(j,p->raw,6);add(j,",\"goods\":");u32s(j,p->goods,15);add(j,"}");
}
static void processing_page(CanonicalSession *s,Json *j,char **a,int count){
    uint32_t first,limit,total,day;
    if(count!=3||!small(a[1],0,PROCESSING_LIMIT+1,&first)||!small(a[2],1,20,&limit)){fail(j,1);return;}
    if(!idle_with_day(s,j,&day))return;
    uint32_t st=originai_v20_processing_count(s->world,&total);
    if(st||total>PROCESSING_LIMIT){fail(j,st?st:2);return;}
    /* Start 0 selects latest page. Retained native IDs are contiguous. */
    if(!first)first=total>=limit?total-limit+1:1;
    if(first>total+1){fail(j,1);return;}
    uint32_t end=first+limit;if(end>total+1)end=total+1;
    add(j,"{\"ok\":true,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"first\":%"PRIu32",\"total\":%"PRIu32",\"next\":%"PRIu32",\"rows\":[",s->token,day,first,total,end<=total?end:0);
    for(uint32_t id=first;id<end;id++){
        OriginAIProcessingV20 p;st=originai_v20_processing(s->world,id,&p);
        if(st||p.id!=id){fail(j,st?st:2);return;}
        if(id!=first)add(j,",");
        processing_row(j,&p);
    }
    add(j,"]}");
}
static void processing_offer(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,site,id;uint32_t recipe,priority;
    if(count!=5||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&site)||!site||!small(a[3],0,RECIPE_COUNT-1,&recipe)||!small(a[4],0,100,&priority)){fail(j,1);return;}
    if(!idle(s,j))return;
    uint32_t st=originai_v20_offer_processing(s->world,actor,site,recipe,priority,&id);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"job\":\"%"PRIu64"\"}",id);
}
static void processing_cancel(CanonicalSession *s,Json *j,char **a,int count){
    uint64_t actor,id;
    if(count!=3||!uint64_text(a[1],&actor)||!actor||!uint64_text(a[2],&id)||!id){fail(j,1);return;}
    if(!idle(s,j))return;
    uint32_t st=originai_v20_cancel_processing(s->world,actor,id);
    if(st){fail(j,st);return;}s->next=0;
    add(j,"{\"ok\":true,\"job\":\"%"PRIu64"\"}",id);
}

static void checkpoint(CanonicalSession *s,Json *j,const char *path,int load,const char *expected){
    size_t n=strlen(path);if(n<1||n>2048||path[0]!='/'||strchr(path,'\r')||strchr(path,'\n')){fail(j,1);return;}
    OriginAICheckpointReportV20 r;uint32_t st;
    if(load){if(s->world){fail(j,1);return;}OriginAIWorldV20 *w=NULL;st=originai_v20_checkpoint_load((const uint8_t*)path,(uint32_t)n,&w,&r);
        if(!st){
            uint8_t digest[64];int local=local_source_hash(w,digest);
            if(local<0||(expected?(local!=1||memcmp(digest,expected,64)!=0):local!=0)){originai_v20_close(w);fail(j,1);return;}
            if(!take_world(s,w)){fail(j,ORIGINAI_V20_NOT_CANONICAL);return;}
        }}
    else {if(!s->world){fail(j,1);return;}
        uint8_t digest[64];int local=local_source_hash(s->world,digest);
        if(local<0||(expected?(local!=1||memcmp(digest,expected,64)!=0):local!=0)){fail(j,1);return;}
        st=originai_v20_checkpoint_save(s->world,(const uint8_t*)path,(uint32_t)n,&r);}
    if(st){fail(j,st);return;}if(!r.selected_present){fail(j,2);return;}
    add(j,"{\"ok\":true,\"generation\":\"%"PRIu64"\",\"day\":%"PRIu32",\"pending_days\":%"PRIu32",\"invalid_peer\":%s,\"hash\":",r.selected.generation,r.selected.completed_day,r.selected.pending_days,r.invalid_peer?"true":"false");
    quoted(j,r.selected.state_hash,64);add(j,"}");
}
char *canonical_session_request(CanonicalSession *s,const char *input,size_t len){
    char *out=malloc(MAX_RESPONSE);if(!out)return NULL;Json j={out,0,0};
    if(!s||!input||!len||len>MAX_REQUEST||memchr(input,0,len)){fail(&j,1);return out;}
    char text[MAX_REQUEST+1];memcpy(text,input,len);text[len]='\0';
    if(!strncmp(text,"save ",5)){checkpoint(s,&j,text+5,0,NULL);goto done;}
    if(!strncmp(text,"load ",5)){checkpoint(s,&j,text+5,1,NULL);goto done;}
    if(!strncmp(text,"save_local ",11)||!strncmp(text,"load_local ",11)){
        char *arg=text+11;size_t available=strlen(arg);
        if(available<66||arg[64]!=' '||!hex_hash(arg)){fail(&j,1);goto done;}
        checkpoint(s,&j,arg+65,text[0]=='l',arg);goto done;
    }
    if(!strcmp(text,"terrain_contract")){
#ifdef ORIGINAI_LOCAL_TERRAIN_V1
#ifdef ORIGINAI_V20_HAS_LOCAL_TERRAIN_EXPANSION_V2
        add(&j,"{\"ok\":true,\"schema\":1,\"expansion\":2}");
#else
        add(&j,"{\"ok\":true,\"schema\":1}");
#endif
#else
        add(&j,"{\"ok\":true,\"schema\":0}");
#endif
        goto done;
    }
    if(!strcmp(text,"weather_contract")){
#ifdef ORIGINAI_COMPLETED_WEATHER_V1
        add(&j,"{\"ok\":true,\"schema\":1}");
#else
        add(&j,"{\"ok\":true,\"schema\":0}");
#endif
        goto done;
    }
    char *a[9];int n=tokens(text,a,9);if(n<=0){fail(&j,1);goto done;}
    if(!strcmp(a[0],"start")){
        uint64_t seed;if(n!=2||s->world||!uint64_text(a[1],&seed)||originai_v20_version()!=20){fail(&j,1);goto done;}
        OriginAIWorldV20 *w=NULL;uint32_t st=originai_v20_create(seed,ORIGINAI_V20_CANONICAL,5,&w);
        if(st||!take_world(s,w)){fail(&j,st?st:12);goto done;}state(s,&j);
    }else if(!s->world){fail(&j,1);}
    else if(!strcmp(a[0],"state")&&n==1){state(s,&j);}
    else if(!strcmp(a[0],"view")){view(s,&j,a,n);}
    else if(!strcmp(a[0],"chunk")){chunk(s,&j,a,n);}
    else if(!strcmp(a[0],"weather")){weather_chunk(s,&j,a,n);}
    else if(!strcmp(a[0],"stats")){stats(s,&j,a,n,0);}
    else if(!strcmp(a[0],"resident")){stats(s,&j,a,n,1);}
    else if(!strcmp(a[0],"autonomy")){autonomy(s,&j,a,n,0);}
    else if(!strcmp(a[0],"camp")){autonomy(s,&j,a,n,1);}
    else if(!strcmp(a[0],"settlements")){settlement_page(s,&j,a,n);}
    else if(!strcmp(a[0],"build")){build_proposal(s,&j,a,n);}
    else if(!strcmp(a[0],"supply")){supply_proposal(s,&j,a,n);}
    else if(!strcmp(a[0],"supply_status")){supply_status(s,&j,a,n);}
    else if(!strcmp(a[0],"supply_cancel")){supply_cancel(s,&j,a,n);}
    else if(!strcmp(a[0],"knowledge_status")){knowledge_status(s,&j,a,n);}
    else if(!strcmp(a[0],"knowledge_configure")){knowledge_agenda(s,&j,a,n,0);}
    else if(!strcmp(a[0],"knowledge_clear")){knowledge_agenda(s,&j,a,n,1);}
    else if(!strcmp(a[0],"wellbeing_status")){wellbeing_status(s,&j,a,n);}
    else if(!strcmp(a[0],"sanitation_status")){sanitation_status(s,&j,a,n);}
    else if(!strcmp(a[0],"sanitation_offer")){sanitation_action(s,&j,a,n,0);}
    else if(!strcmp(a[0],"sanitation_cancel")){sanitation_action(s,&j,a,n,1);}
    else if(!strcmp(a[0],"construction_status")){construction_status(s,&j,a,n);}
    else if(!strcmp(a[0],"construction_cancel")){construction_cancel(s,&j,a,n);}
    else if(!strcmp(a[0],"society_page")){society_page(s,&j,a,n);}
    else if(!strcmp(a[0],"trade_status")){trade_status(s,&j,a,n);}
    else if(!strcmp(a[0],"trade_lookup")){trade_lookup(s,&j,a,n);}
    else if(!strcmp(a[0],"trade_policy")){trade_policy(s,&j,a,n);}
    else if(!strcmp(a[0],"barter_offer")){trade_offer(s,&j,a,n,0);}
    else if(!strcmp(a[0],"cargo_offer")){trade_offer(s,&j,a,n,1);}
    else if(!strcmp(a[0],"trade_cancel")){trade_cancel(s,&j,a,n);}
    else if(!strcmp(a[0],"farm_status")){farm_status(s,&j,a,n);}
    else if(!strcmp(a[0],"soil_policy")){soil_policy(s,&j,a,n);}
    else if(!strcmp(a[0],"work_status")){work_status(s,&j,a,n);}
    else if(!strcmp(a[0],"work_policy")){work_policy(s,&j,a,n);}
    else if(!strcmp(a[0],"recipes")){recipes(s,&j,n);}
    else if(!strcmp(a[0],"production_site")){production_site(s,&j,a,n);}
    else if(!strcmp(a[0],"processing_page")){processing_page(s,&j,a,n);}
    else if(!strcmp(a[0],"processing_offer")){processing_offer(s,&j,a,n);}
    else if(!strcmp(a[0],"processing_cancel")){processing_cancel(s,&j,a,n);}
    else if(!strcmp(a[0],"step")){
        uint32_t days,budget;OriginAIPopulationV20 p;uint32_t st=originai_v20_population(s->world,&p);
        if(n!=3||st||!small(a[1],0,1,&days)||!small(a[2],1,512,&budget)||(days&&p.pending_days)||(!days&&!p.pending_days)){fail(&j,st?st:1);goto done;}
        OriginAIProgressV20 r;st=originai_v20_advance(s->world,days,budget,&r);s->next=0;
        if(st){fail(&j,st);goto done;}
        add(&j,"{\"ok\":true,\"day\":%"PRIu32",\"pending_days\":%"PRIu32",\"work\":%"PRIu32",\"births\":%"PRIu32"}",r.core.completed_day,r.core.pending_days,r.core.work_used,r.births);
    }else if(!strcmp(a[0],"planned_route")){planned_route(s,&j,a,n);
    }else if(!strcmp(a[0],"movement_watch")){movement_watch(s,&j,a,n);
    }else if(!strcmp(a[0],"movement_trace")){movement_trace(s,&j,a,n);
    }else if(!strcmp(a[0],"offer")){
        uint64_t id;int32_t x,y;uint32_t reply;
        if(n!=4||!uint64_text(a[1],&id)||!id||!signed_text(a[2],-CELL_LIMIT,CELL_LIMIT-1,&x)||!signed_text(a[3],-CELL_LIMIT,CELL_LIMIT-1,&y)){fail(&j,1);goto done;}
        if(!idle(s,&j))goto done;
        OriginAIEntityV20 actor;uint32_t st=originai_v20_entity(s->world,id,&actor);
        if(st){fail(&j,st);goto done;}
        /* Limited strategic suggestion radius. The actual native route still
         * decides acceptance, terrain costs and arrival. */
        int64_t dx=(int64_t)x-actor.x,dy=(int64_t)y-actor.y;
        if((dx<0?-dx:dx)+(dy<0?-dy:dy)>64){fail(&j,1);goto done;}
        st=originai_v20_offer_travel(s->world,id,x,y,&reply);s->next=0;
        if(st){fail(&j,st);goto done;}add(&j,"{\"ok\":true,\"reply\":%"PRIu32"}",reply);
    }else fail(&j,1);
done:
    if(j.bad)fail(&j,ORIGINAI_V20_CAPACITY);
    return out;
}

char *canonical_session_request_local(CanonicalSession *s,const char *input,size_t len){
    char *out=malloc(MAX_RESPONSE);if(!out)return NULL;Json j={out,0,0};
#ifdef ORIGINAI_LOCAL_TERRAIN_V1
#ifdef ORIGINAI_V20_HAS_LOCAL_TERRAIN_EXPANSION_V2
    if(s&&s->world&&input&&len>72u&&len<=LOCAL_RECEIPT_MAX+72u&&!memchr(input,0,len)&&!memcmp(input,"extend:",7)&&input[71]=='\n'){
        char prior[65];memcpy(prior,input+7,64);prior[64]='\0';
        if(!hex_hash(prior)){fail(&j,1);return out;}
        uint32_t st=originai_v20_extend_local_terrain_v2(s->world,(const uint8_t*)prior,(const uint8_t*)(input+72),(uint32_t)(len-72u));
        if(st){fail(&j,st);return out;}
        state(s,&j);if(j.bad)fail(&j,2);
        return out;
    }
#endif
    if(!s||s->world||!input||len<3||len>LOCAL_RECEIPT_MAX+21u||memchr(input,0,len)){fail(&j,1);return out;}
    const char *separator=memchr(input,'\n',len);
    if(!separator||separator==input||(size_t)(separator-input)>20u){fail(&j,1);return out;}
    char seed_text[21];size_t seed_len=(size_t)(separator-input);memcpy(seed_text,input,seed_len);seed_text[seed_len]='\0';
    uint64_t seed;size_t bytes=len-seed_len-1u;
    if(!uint64_text(seed_text,&seed)||!bytes||bytes>LOCAL_RECEIPT_MAX){fail(&j,1);return out;}
    OriginAIWorldV20 *w=NULL;uint32_t st=originai_v20_create_local_terrain_v1(seed,(const uint8_t*)(separator+1),(uint32_t)bytes,&w);
    if(st||!take_world(s,w)){fail(&j,st?st:12);return out;}state(s,&j);
    if(j.bad)fail(&j,2);
#else
    (void)s;(void)input;(void)len;fail(&j,1);
#endif
    return out;
}
