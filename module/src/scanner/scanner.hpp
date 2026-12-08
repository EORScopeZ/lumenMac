#pragma once
#include <cstdint>
#include <cstring>
#include <optional>
#include <string_view>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>

// ---------------------------------------------------------------------------
// Pattern scanner — finds functions in the Roblox binary by byte signature.
//
// Patterns use hex bytes separated by spaces; '?' is a wildcard byte.
// Example: "48 8B 05 ? ? ? ? 48 85 C0"
//
// Usage:
//   auto addr = Scanner::find("48 89 5C 24 ? 55 56 57");
//   if (addr) Offsets::Print_ = *addr;
// ---------------------------------------------------------------------------

namespace Scanner
{
    // Returns the base address and size of the __TEXT,__text section.
    static std::pair<uintptr_t, size_t> GetTextSection()
    {
        const mach_header_64 *hdr = reinterpret_cast<const mach_header_64 *>(
            _dyld_get_image_header(0));
        uintptr_t base = reinterpret_cast<uintptr_t>(hdr);
        uintptr_t slide = _dyld_get_image_vmaddr_slide(0);

        const load_command *cmd = reinterpret_cast<const load_command *>(hdr + 1);
        for (uint32_t i = 0; i < hdr->ncmds; ++i)
        {
            if (cmd->cmd == LC_SEGMENT_64)
            {
                const segment_command_64 *seg =
                    reinterpret_cast<const segment_command_64 *>(cmd);
                if (strncmp(seg->segname, "__TEXT", 6) == 0)
                {
                    const section_64 *sec =
                        reinterpret_cast<const section_64 *>(seg + 1);
                    for (uint32_t j = 0; j < seg->nsects; ++j, ++sec)
                    {
                        if (strncmp(sec->sectname, "__text", 6) == 0)
                            return { slide + sec->addr, sec->size };
                    }
                }
            }
            cmd = reinterpret_cast<const load_command *>(
                reinterpret_cast<const char *>(cmd) + cmd->cmdsize);
        }
        return { 0, 0 };
    }

    // Parse a pattern string into bytes and mask.
    struct Pattern
    {
        uint8_t  bytes[256];
        bool     mask[256];
        size_t   len = 0;

        static Pattern parse(const char *pat)
        {
            Pattern p{};
            const char *s = pat;
            while (*s)
            {
                while (*s == ' ') ++s;
                if (!*s) break;
                if (*s == '?')
                {
                    p.bytes[p.len] = 0;
                    p.mask[p.len]  = false;
                    ++p.len;
                    ++s;
                    if (*s == '?') ++s;
                }
                else
                {
                    auto hex = [](char c) -> uint8_t {
                        if (c >= '0' && c <= '9') return c - '0';
                        if (c >= 'a' && c <= 'f') return c - 'a' + 10;
                        if (c >= 'A' && c <= 'F') return c - 'A' + 10;
                        return 0;
                    };
                    p.bytes[p.len] = (hex(s[0]) << 4) | hex(s[1]);
                    p.mask[p.len]  = true;
                    ++p.len;
                    s += 2;
                }
            }
            return p;
        }
    };

    // Scan for a pattern and return its address, or nullopt.
    static std::optional<uintptr_t> find(const char *pattern, int occurrence = 1)
    {
        auto [base, size] = GetTextSection();
        if (!base || !size) return std::nullopt;

        Pattern p = Pattern::parse(pattern);
        if (!p.len) return std::nullopt;

        const uint8_t *data  = reinterpret_cast<const uint8_t *>(base);
        const uint8_t *end   = data + size - p.len;
        int            found = 0;

        for (const uint8_t *cur = data; cur < end; ++cur)
        {
            bool match = true;
            for (size_t i = 0; i < p.len; ++i)
            {
                if (p.mask[i] && cur[i] != p.bytes[i])
                {
                    match = false;
                    break;
                }
            }
            if (match && ++found == occurrence)
                return reinterpret_cast<uintptr_t>(cur);
        }
        return std::nullopt;
    }

    // Resolve a RIP-relative offset at `addr + offset` (for x86 — not needed on
    // arm64, but kept for reference).  On arm64 use ResolveADRP instead.
    static uintptr_t ResolveRIP(uintptr_t addr, int offset = 3, int instrLen = 7)
    {
        int32_t rel = *reinterpret_cast<int32_t *>(addr + offset);
        return addr + instrLen + rel;
    }

    // Resolve an ADRP + ADD or ADRP + LDR pair on arm64.
    // `addr` points to the ADRP instruction.
    static uintptr_t ResolveADRP(uintptr_t addr)
    {
        uint32_t adrp = *reinterpret_cast<uint32_t *>(addr);
        uint32_t next = *reinterpret_cast<uint32_t *>(addr + 4);

        // ADRP: bits[23:5] = immhi, bits[30:29] = immlo
        int64_t immhi = static_cast<int64_t>((adrp >> 5) & 0x7FFFF);
        int64_t immlo = (adrp >> 29) & 0x3;
        // sign-extend immhi (19 bits)
        if (immhi & 0x40000) immhi |= ~0x7FFFFLL;
        int64_t page_offset = ((immhi << 2) | immlo) << 12;
        uintptr_t page = (addr & ~0xFFFULL) + page_offset;

        // ADD Xn, Xm, #imm12
        uint32_t imm12 = (next >> 10) & 0xFFF;
        bool isLDR = (next & 0x3B000000) == 0x39000000;
        if (isLDR)
        {
            // LDR: shift by size field
            uint32_t size = (next >> 30) & 0x3;
            imm12 <<= size;
        }
        return page + imm12;
    }

    // -----------------------------------------------------------------------
    // Patterns for Roblox arm64 — derived from known function landmarks.
    // Update these byte sequences when Roblox updates break them.
    //
    // Format: space-separated hex bytes, '?' = wildcard.
    // -----------------------------------------------------------------------
    namespace Patterns
    {
        // WaitingHybridScriptsJob::step — unique prologue near the
        // "WaitingHybridScriptsJob" string reference.
        // Scan for the string ref then walk back to function start.
        constexpr const char *whsj =
            "F6 57 BC A9 F4 4F 01 A9 FD 7B 02 A9 FD 83 00 91 "
            "? ? ? ? ? ? ? ? ? ? ? ? ? ? ? ? "
            "F3 03 01 AA";

        // TeleportSucceeded — near "[FLog::GameJoinUtil] Default handler, teleport succeeded."
        constexpr const char *TeleportSucceeded =
            "FF 83 01 D1 F6 57 04 A9 F4 4F 05 A9 FD 7B 06 A9 "
            "FD 83 01 91 ? ? ? ? ? ? ? ? ? ? ? ?";

        // LuauBytecodeCheck — near luau_load, bytecode validation
        constexpr const char *LuauBytecodeCheck =
            "FF 43 01 D1 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 "
            "FD 03 01 91 ? ? ? ? ? ? ? ? 93 03 00 AA";

        // LuauTimestampCheck — just before LuauBytecodeCheck in luau_load
        constexpr const char *LuauTimestampCheck =
            "FF 03 01 D1 FD 7B 03 A9 FD C3 00 91 ? ? ? ? ? ? "
            "? ? ? ? ? ? ? ? ? ? ? ? ? ? ? ?";

        // DTCFlag — near "AverageFPS" string, returns int
        constexpr const char *DTCFlag =
            "08 00 80 52 C0 03 5F D6";

        // AssignLuaCallback
        constexpr const char *AssignLuaCallback =
            "FF C3 01 D1 F4 4F 04 A9 F6 57 03 A9 FD 7B 05 A9 "
            "FD 43 01 91 F3 03 02 AA ? ? ? ? ? ? ? ?";

        // Print — near "Current identity is %d"
        constexpr const char *Print =
            "FF 83 00 D1 F4 4F 01 A9 FD 7B 02 A9 FD 83 00 91 "
            "? ? ? ? ? ? ? ? ? ? ? ? F3 03 00 AA";

        // LuauLoad
        constexpr const char *LuauLoad =
            "FF C3 02 D1 F4 4F 06 A9 F6 57 05 A9 F8 5F 04 A9 "
            "FA 67 03 A9 FD 7B 07 A9 FD C3 01 91";

        // IdentityPropagator
        constexpr const char *IdentityPropagator =
            "F4 4F BE A9 FD 7B BF A9 FD 03 BF 91 F3 03 00 AA "
            "? ? ? ? ? ? ? ? ? ? ? ? ? ? ? ? 68 02 40 F9";

        // IdentityToCapabilities
        constexpr const char *IdentityToCapabilities =
            "08 00 40 B9 09 01 80 D2 ? ? ? ? 29 01 09 8B "
            "C0 03 5F D6";

        // GetProperty
        constexpr const char *GetProperty =
            "FF 83 01 D1 F4 4F 04 A9 F6 57 03 A9 FD 7B 05 A9 "
            "FD 43 01 91 ? ? ? ? ? ? ? ? F3 03 00 AA F4 03 01 AA";

        // TaskScheduler — global pointer, resolve via ADRP
        constexpr const char *TaskSchedulerRef =
            "? ? ? ? ? ? ? ? 08 00 40 F9 ? ? ? ? "
            "E8 03 00 F9 ? ? ? ? ? ? ? ? ? ? ? ?";

        // GetObject
        constexpr const char *GetObject =
            "FF 83 00 D1 F4 4F 01 A9 FD 7B 02 A9 FD 83 00 91 "
            "F3 03 00 AA F4 03 01 AA ? ? ? ? ? ? ? ?";

        // PushInstance
        constexpr const char *PushInstance =
            "FF 43 02 D1 F4 4F 05 A9 F6 57 04 A9 F8 5F 03 A9 "
            "FD 7B 06 A9 FD 83 01 91 F3 03 00 AA F4 03 01 AA";

        // UpdaterFunction — near "checkforUpdate(): No adapter set"
        constexpr const char *UpdaterFunction =
            "FF 83 00 D1 F4 4F 01 A9 FD 7B 02 A9 FD 83 00 91 "
            "? ? ? ? ? ? ? ? ? ? ? ? 13 00 40 F9";
    }

    // -----------------------------------------------------------------------
    // Run all scans and populate Offsets.  Call once at dylib load time.
    // -----------------------------------------------------------------------
    static void Resolve()
    {
        auto patch = [](std::optional<uintptr_t> result, uintptr_t &dest,
                        const char *name) {
            if (result) {
                dest = *result;
            }
            // If not found, dest stays 0 — the if-guards in hooks.hpp
            // will skip that hook rather than crashing.
        };

        patch(find(Patterns::whsj),               Offsets::whsj,                "whsj");
        patch(find(Patterns::TeleportSucceeded),   Offsets::TeleportSucceeded,   "TeleportSucceeded");
        patch(find(Patterns::LuauBytecodeCheck),   Offsets::LuauBytecodeCheck,   "LuauBytecodeCheck");
        patch(find(Patterns::LuauTimestampCheck),  Offsets::LuauTimestampCheck,  "LuauTimestampCheck");
        patch(find(Patterns::DTCFlag),             Offsets::DTCFlag,             "DTCFlag");
        patch(find(Patterns::AssignLuaCallback),   Offsets::AssignLuaCallback,   "AssignLuaCallback");
        patch(find(Patterns::Print),               Offsets::Print_,              "Print");
        patch(find(Patterns::LuauLoad),            Offsets::LuauLoad_,           "LuauLoad");
        patch(find(Patterns::IdentityPropagator),  Offsets::IdentityPropagator_, "IdentityPropagator");
        patch(find(Patterns::IdentityToCapabilities), Offsets::IdentityToCapabilities_, "IdentityToCapabilities");
        patch(find(Patterns::GetObject),           Offsets::GetObject_,          "GetObject");
        patch(find(Patterns::PushInstance),        Offsets::PushInstance_,       "PushInstance");
        patch(find(Patterns::UpdaterFunction),     Offsets::UpdaterFunction,     "UpdaterFunction");
        patch(find(Patterns::GetProperty),         Offsets::GetProperty_,        "GetProperty");

        // TaskScheduler is a global pointer — resolve the ADRP that loads it
        auto tsRef = find(Patterns::TaskSchedulerRef);
        if (tsRef) Offsets::TaskScheduler = ResolveADRP(*tsRef);

        // Re-sync the function pointer wrappers that derive from the raw addresses
        Offsets::PushInstance  = reinterpret_cast<void (*)(lua_State *, uintptr_t *)>(Offsets::PushInstance_);
        Offsets::PushInstance2 = reinterpret_cast<void (*)(lua_State *, void *)>(Offsets::PushInstance_);
        Offsets::PushInstance3 = reinterpret_cast<void (*)(lua_State *, std::shared_ptr<uintptr_t>)>(Offsets::PushInstance_);
        Offsets::Print         = reinterpret_cast<void (*)(int, const char *, ...)>(Offsets::Print_);
        Offsets::LuauLoad      = reinterpret_cast<int (*)(lua_State *, const char *, const char *, size_t, int)>(Offsets::LuauLoad_);
        Offsets::IdentityPropagator    = reinterpret_cast<uintptr_t (*)(lua_State *)>(Offsets::IdentityPropagator_);
        Offsets::IdentityToCapabilities = reinterpret_cast<uintptr_t (*)(uint32_t *)>(Offsets::IdentityToCapabilities_);
        Offsets::GetObject     = reinterpret_cast<std::__shared_weak_count *(*)(Structures::ObjectRef *, Structures::WeakObjectRef *)>(Offsets::GetObject_);
        Offsets::GetProperty   = reinterpret_cast<uintptr_t (*)(const char *)>(Offsets::GetProperty_);
    }
}
