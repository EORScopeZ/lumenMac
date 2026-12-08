#pragma once
#include <memory>
#include <cstdint>

typedef struct SharedES {
    uintptr_t padding0a[5];
    uintptr_t ScriptContext;
} SharedES;

typedef struct ExtraSpace
{
    ExtraSpace* next;
    uintptr_t padding0a;
    ExtraSpace* prev;
    struct SharedES *SharedExtraSpace;
    uintptr_t padding0b[8];
    uintptr_t identity;
    uintptr_t padding0c[2];
    uintptr_t capabilities;
    std::weak_ptr<uintptr_t> script;
    uintptr_t actor;
} ExtraSpace;
