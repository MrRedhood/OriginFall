#ifndef ORIGINFALL_WORK_PUBLIC_H
#define ORIGINFALL_WORK_PUBLIC_H
/* Canonical work proof, not the separate district workforce engine.
 * No profession assignment, invented workplace, salary or skill setter. */
#include "originai_v20.h"
#include <string.h>
#define WORK_RECIPE_COUNT 17u
typedef struct {
    uint32_t day,actor_present,skill,health,fatigue,age;
    int32_t x,y;
    uint64_t actor;
    OriginAIProficiencySummaryV20 summary;
    OriginAIWorkProfileV20 profile;
    uint32_t domains[WORK_RECIPE_COUNT];
} WorkPublicPage;
static uint32_t work_collect(OriginAIWorldV20 *w,uint64_t actor,WorkPublicPage *p){
    if(!w||!p)return ORIGINAI_V20_INVALID;
    memset(p,0,sizeof *p);
    OriginAIPopulationV20 pop;uint32_t st=originai_v20_population(w,&pop);
    if(st)return st;
    if(pop.pending_days)return ORIGINAI_V20_BUSY;
    p->day=pop.completed_day;
    st=originai_v20_proficiency_summary(w,&p->summary);
    for(unsigned i=0;!st&&i<WORK_RECIPE_COUNT;i++)st=originai_v20_recipe_domain(w,i,&p->domains[i]);
    if(st||!actor)return st;
    OriginAIEntityV20 e;st=originai_v20_entity(w,actor,&e);
    if(st==ORIGINAI_V20_INVALID)return ORIGINAI_V20_OK;
    if(st)return st;
    if(e.life!=ORIGINAI_V3_ALIVE||e.species_kind!=ORIGINAI_V3_HUMAN||e.age_years<18)return ORIGINAI_V20_OK;
    p->actor_present=1;p->actor=actor;p->skill=e.skill;p->health=e.health;p->fatigue=e.fatigue;p->age=e.age_years;p->x=e.x;p->y=e.y;
    return originai_v20_work_profile(w,actor,&p->profile);
}
#endif
