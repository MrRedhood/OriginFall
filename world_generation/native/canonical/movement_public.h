/* Included after session JSON helpers. One ephemeral actual movement observer. */
#ifndef ORIGINFALL_NATIVE_MOVEMENT_PUBLIC_H
#define ORIGINFALL_NATIVE_MOVEMENT_PUBLIC_H
static void movement_watch(CanonicalSession *s,Json *j,char **a,int count){
#ifdef ORIGINAI_COMMITTED_MOVEMENT_V1
    uint64_t id;if(count!=2||!uint64_text(a[1],&id)){fail(j,1);return;}
    uint32_t st=originai_v20_observe_movement_v1(s->world,id);
    if(st){fail(j,st);return;}
    add(j,"{\"ok\":true,\"schema\":1,\"world_key\":\"native-canonical-%"PRIu64"\",\"id\":\"%"PRIu64"\"}",s->token,id);
#else
    (void)s;(void)a;(void)count;add(j,"{\"ok\":false,\"status\":1,\"supported\":false}");
#endif
}
static void movement_trace(CanonicalSession *s,Json *j,char **a,int count){
#ifdef ORIGINAI_COMMITTED_MOVEMENT_V1
    uint64_t id;if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}
    OriginAICommittedMovementV1 r;uint32_t st=originai_v20_committed_movement_v1(s->world,id,&r);
    if(st){fail(j,st);return;}
    if(r.id!=id||!r.count||r.count>ORIGINAI_COMMITTED_MOVEMENT_V1_MAX_CELLS){fail(j,2);return;}
    add(j,"{\"ok\":true,\"schema\":1,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"id\":\"%"PRIu64"\",\"cells\":[",s->token,r.day,id);
    for(uint32_t i=0;i<r.count;i++){add(j,"%s[%"PRId32",%"PRId32"]",i?",":"",r.cells[i].x,r.cells[i].y);}
    add(j,"]}");
#else
    (void)s;(void)a;(void)count;add(j,"{\"ok\":false,\"status\":1,\"supported\":false}");
#endif
}
#endif
