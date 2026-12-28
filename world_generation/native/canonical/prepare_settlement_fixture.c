/* Test-only setup: creates a genuine canonical native camp to exercise
 * supply and construction. Never linked into the game or exposed in UI.
 * No inventory is injected and invitations retain native acceptance. */
#include "originai_v20.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
int main(int argc,char **argv){
    assert(argc==2);
    OriginAIWorldV20 *w=NULL;uint64_t site;
    assert(originai_v20_create(20261227,ORIGINAI_V20_CANONICAL,5,&w)==0);
    assert(originai_v20_establish(w,1,(const uint8_t*)"QA Camp",7,&site)==0&&site==1);
    for(uint64_t i=2;i<=5;i++){uint32_t accepted=0;assert(originai_v20_invite(w,site,i,&accepted)==0&&accepted==1);}
    OriginAISettlementV20 s;assert(originai_v20_settlement(w,site,&s)==0&&s.member_count==5&&!s.shelter);
    for(unsigned i=0;i<6;i++)assert(s.stock[i]==0);
    OriginAICheckpointReportV20 report;
    assert(originai_v20_checkpoint_save(w,(const uint8_t*)argv[1],(uint32_t)strlen(argv[1]),&report)==0);
    assert(originai_v20_close(w)==0);
    puts("TEST_ONLY_NATIVE_CAMP established using actual API, 5 voluntary members, no stock");
}
