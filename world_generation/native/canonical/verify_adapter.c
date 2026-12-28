/* Native-only regression: synthetic checkpoint cannot enter the canonical scene.
 * Run with an existing private temporary directory. No game data is touched. */
#include "session.h"
#include "originai_v20.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static void expect(CanonicalSession *s,const char *request,const char *needle){
    char *p=canonical_session_request(s,request,strlen(request));assert(p);assert(strstr(p,needle));canonical_response_free(p);
}
int main(int argc,char **argv){
    assert(argc==2);
    OriginAIWorldV20 *synthetic=NULL;
    assert(originai_v20_create(123,ORIGINAI_V20_SYNTHETIC_REGION,5,&synthetic)==0);
    OriginAICheckpointReportV20 report;
    assert(originai_v20_checkpoint_save(synthetic,(const uint8_t*)argv[1],(uint32_t)strlen(argv[1]),&report)==0);
    assert(originai_v20_close(synthetic)==0);
    CanonicalSession *session=canonical_session_create();assert(session);
    char request[4096];int n=snprintf(request,sizeof request,"load %s",argv[1]);assert(n>0&&(size_t)n<sizeof request);
    expect(session,request,"\"status\":12");
    expect(session,"state","\"ok\":false");
    expect(session,"start 123","\"humans\":5");
    expect(session,request,"\"ok\":false");
    expect(session,"state","\"scenario\":0");
    canonical_session_close(session);
    puts("CANONICAL_GATE synthetic checkpoint rejected; canonical session remains usable");
}
