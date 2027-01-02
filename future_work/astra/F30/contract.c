// Compile-only public header checks. No substitute definitions for Rust exports.
#include <stddef.h>
#include "originai.h"

#ifdef __cplusplus
#define CHECK(expr) static_assert(expr, #expr)
#define ALIGN alignof
#else
#define CHECK(expr) _Static_assert(expr, #expr)
#define ALIGN _Alignof
#endif

CHECK(sizeof(void *) == EXPECT_POINTER);
CHECK(ORIGINAI_ABI_VERSION == 1 && ORIGINAI_SESSION_VERSION == 2);
CHECK(sizeof(OriginAIResultV1) == 52);
CHECK(offsetof(OriginAIResultV1, state_hash) == 20);
CHECK(sizeof(OriginAIResultV2) == 56);
CHECK(offsetof(OriginAIResultV2, written) == 20);
CHECK(offsetof(OriginAIResultV2, state_hash) == 24);
CHECK(sizeof(OriginAISessionV2) == 1024);
CHECK(ALIGN(OriginAISessionV2) >= ALIGN(uint64_t));
CHECK(ORIGINAI_SAVE_CAPACITY == 131072u);

uint32_t (*abi)(void) = originai_abi_version;
OriginAIResultV1 (*simulate)(uint64_t,uint32_t,uint32_t,uint32_t,uint32_t) = originai_simulate_v1;
OriginAIResultV2 (*init_session)(OriginAISessionV2 *,uint64_t) = originai_init_v2;
OriginAIResultV2 (*order)(OriginAISessionV2 *,uint32_t,uint32_t,uint32_t) = originai_order_v2;
OriginAIResultV2 (*advance)(OriginAISessionV2 *,uint32_t,uint32_t) = originai_advance_v2;
OriginAIResultV2 (*save)(OriginAISessionV2 *,uint8_t *,uint32_t) = originai_save_v2;
OriginAIResultV2 (*load)(OriginAISessionV2 *,const uint8_t *,uint32_t) = originai_load_v2;
uint32_t (*close_session)(OriginAISessionV2 *) = originai_close_v2;
