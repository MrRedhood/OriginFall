#ifndef ORIGINFALL_SOCIETY_PUBLIC_H
#define ORIGINFALL_SOCIETY_PUBLIC_H
/* Bounded player-facing projection; intentionally does not copy private
 * relationship/consent/reproductive motives, pregnancy state or private
 * event kinds returned by the broader native ABI. */
#include "originai_v20.h"
#include <string.h>
#define SOCIETY_PAGE_CAP 20u
#define SOCIETY_HISTORY_CAP 8u
#define SOCIETY_HISTORY_WINDOW 32u
typedef struct {
    uint64_t id,parents[2],guardians[2];
    uint32_t species,detail,life,age,lod,stage,birth_present,birth_day,guardian_count,name_len;
    uint8_t name[81];
} SocietyRecord;
typedef struct {uint64_t actor,peer;uint32_t day,kind,life;} SocietyPublicEvent;
typedef struct {
    uint64_t first,next,births,life_ended,guardianships;
    uint32_t records,living,humans,day,tiers[5],count,event_count;
    SocietyRecord rows[SOCIETY_PAGE_CAP];
    SocietyPublicEvent events[SOCIETY_HISTORY_CAP];
} SocietyPublicPage;
static uint32_t society_collect(OriginAIWorldV20 *world,uint64_t first,uint32_t limit,SocietyPublicPage *out){
    if(!world||!out||!first||!limit||limit>SOCIETY_PAGE_CAP)return ORIGINAI_V20_INVALID;
    memset(out,0,sizeof *out);
    OriginAIPopulationV20 p;uint32_t st=originai_v20_population(world,&p);
    if(st)return st;
    if(p.pending_days)return ORIGINAI_V20_BUSY;
    if(p.next_entity_id!=(uint64_t)p.total_records+1||first>p.next_entity_id)return ORIGINAI_V20_INVALID;
    out->first=first;out->records=p.total_records;out->living=p.living_entities;out->humans=p.living_humans;out->day=p.completed_day;
    memcpy(out->tiers,p.tiers,sizeof out->tiers);
    uint64_t end=first+limit;if(end>p.next_entity_id)end=p.next_entity_id;
    out->next=end<p.next_entity_id?end:0;
    for(uint64_t id=first;id<end;id++){
        SocietyRecord *row=&out->rows[out->count++];
        OriginAIEntityV20 e;st=originai_v20_entity(world,id,&e);
        if(st||e.id!=id)return st?st:ORIGINAI_V20_INTERNAL;
        row->id=id;row->species=e.species_kind;row->detail=e.species_detail;row->life=e.life;row->age=e.age_years;row->lod=e.lod;
        st=originai_v20_display_name(world,id,row->name,sizeof row->name,&row->name_len);
        if(st||!row->name_len||row->name_len>80)return st?st:ORIGINAI_V20_INTERNAL;
        if(e.species_kind==ORIGINAI_V3_HUMAN){
            OriginAIHumanV20 h;st=originai_v20_human(world,id,&h);
            if(st||h.id!=id||h.age!=row->age||h.guardian_count>2)return st?st:ORIGINAI_V20_INTERNAL;
            row->stage=h.stage;row->birth_present=h.birth_present;row->birth_day=h.birth_day;
            row->guardian_count=h.guardian_count;memcpy(row->parents,h.parents,sizeof row->parents);memcpy(row->guardians,h.guardians,sizeof row->guardians);
        }
    }
    OriginAIFamilyEventsV20 summary;st=originai_v20_family_events(world,&summary);
    if(st)return st;
    out->births=summary.counts[ORIGINAI_V20_EVENT_BIRTH-1];
    out->life_ended=summary.counts[ORIGINAI_V20_EVENT_LIFE_ENDED-1];
    out->guardianships=summary.counts[ORIGINAI_V20_EVENT_GUARDIAN_ACCEPTED-1];
    unsigned scan=summary.retained>SOCIETY_HISTORY_WINDOW?SOCIETY_HISTORY_WINDOW:summary.retained;
    for(unsigned i=0;i<scan&&out->event_count<SOCIETY_HISTORY_CAP;i++){
        OriginAIFamilyEventV20 e;st=originai_v20_family_event(world,summary.newest_id-i,&e);
        if(st)return st;
        if(e.kind!=ORIGINAI_V20_EVENT_BIRTH&&e.kind!=ORIGINAI_V20_EVENT_LIFE_ENDED&&e.kind!=ORIGINAI_V20_EVENT_GUARDIAN_ACCEPTED)continue;
        SocietyPublicEvent *v=&out->events[out->event_count++];
        v->actor=e.actor;v->peer=e.peer;v->day=e.day;v->kind=e.kind;
        if(e.kind==ORIGINAI_V20_EVENT_LIFE_ENDED){
            OriginAIEntityV20 ended;st=originai_v20_entity(world,e.actor,&ended);
            if(st)return st;
            v->life=ended.life; /* distinguish Guardian from ordinary death */
        }
    }
    return ORIGINAI_V20_OK;
}
#endif
