#include "originai.h"
#include "decision.h"
#include "cognition_v4.h"
// Linux i386 freestanding entry. No Android loader or Rust library is implied.
static_assert(sizeof(void*) == 4 && sizeof(OriginAIResultV1) == 52);
static_assert(sizeof(ContextV2) == 40 && sizeof(ChoiceV2) == 20);
extern "C" [[noreturn]] void _start() {
    ContextV2 v{};
    v.previous = 15;
    v.water = 10;
    v.directive = 2;
    using namespace originai_v4;
    Context ctx{};
    ctx.eligible[Water] = ctx.eligible[Food] = 1;
    const Choice result = originai_spatial_utility_v4(ctx);
    bool valid = result.goal == Water && result.runner_up == Food
        && originai_plan_v2(v).winner == 0
        && originai_decide_v1(3,0,80,15,2) == 1;
    asm volatile("int $0x80" : : "a"(1), "b"(valid ? 0 : 1) : "memory");
    __builtin_unreachable();
}
