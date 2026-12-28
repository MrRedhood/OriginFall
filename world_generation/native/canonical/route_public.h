/* Included after private session JSON helpers. No mutation or route search. */
#ifndef ORIGINFALL_NATIVE_ROUTE_PUBLIC_H
#define ORIGINFALL_NATIVE_ROUTE_PUBLIC_H
static void planned_route(CanonicalSession *s,Json *j,char **a,int count){
#ifdef ORIGINAI_PLANNED_ROUTE_V1
    uint64_t id;
    if(count!=2||!uint64_text(a[1],&id)||!id){fail(j,1);return;}
    OriginAIPlannedRouteV1 r;
    uint32_t st=originai_v20_planned_route_v1(s->world,id,&r);
    if(st){fail(j,st);return;}
    if(r.id!=id||r.reserved||r.has_destination>1||r.count>ORIGINAI_PLANNED_ROUTE_V1_MAX_CELLS||(r.count>0)!=(r.has_destination!=0)){fail(j,2);return;}
    add(j,"{\"ok\":true,\"schema\":1,\"world_key\":\"native-canonical-%"PRIu64"\",\"day\":%"PRIu32",\"id\":\"%"PRIu64"\",\"current\":[%"PRId32",%"PRId32"],\"destination\":",s->token,r.day,id,r.current_x,r.current_y);
    if(r.has_destination)add(j,"[%"PRId32",%"PRId32"]",r.destination_x,r.destination_y);else add(j,"null");
    add(j,",\"cells\":[");for(uint32_t i=0;i<r.count;i++)add(j,"%s[%"PRId32",%"PRId32"]",i?",":"",r.cells[i].x,r.cells[i].y);add(j,"]}");
#else
    (void)s;(void)a;(void)count;
    add(j,"{\"ok\":false,\"status\":1,\"supported\":false}");
#endif
}
#endif
