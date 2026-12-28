#ifndef ORIGINFALL_CANONICAL_SESSION_H
#define ORIGINFALL_CANONICAL_SESSION_H
#include <stddef.h>
typedef struct CanonicalSession CanonicalSession;
CanonicalSession *canonical_session_create(void);
void canonical_session_close(CanonicalSession *);
char *canonical_session_request(CanonicalSession *,const char *,size_t);
char *canonical_session_request_local(CanonicalSession *,const char *,size_t);
void canonical_response_free(char *);
#endif
