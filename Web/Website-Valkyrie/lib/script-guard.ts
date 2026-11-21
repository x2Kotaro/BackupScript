import { scriptOrigin } from "@/lib/script-ticket"

/**
 * ══ Launch guard ══
 *
 * Lua prepended by /api/raw to every licensed script it serves with a valid
 * ticket, so it runs before the script's own first line. It lets the body go
 * on only when both hold:
 *
 *   1. It was started by the loader. The loader calls the chunk as
 *      `chunk(ticket)` with the ticket it was just handed; the guard compares
 *      that argument with the ticket the body was served for. A dumped copy
 *      pasted into an executor gets no argument, so it ends here.
 *   2. The server still vouches for it. The guard sends its launch token (see
 *      issueLaunch in lib/script-ticket.ts) to /api/whitelist/launch. A copy
 *      replayed after the token's five minutes, or with the endpoint blocked,
 *      ends here too -- an unreachable server is a refusal, never a pass.
 *
 * Either way it stops silently: no warn, no kick, nothing for a cracker to grep
 * for. Everything sits in one `do` block so none of its locals count against
 * the 200-local limit of the script below it, and `...` is read at chunk level
 * because the wrap (lib/script-wrap.ts) forwards it through every layer.
 *
 * Plain Lua, like the body under it: someone reading the dump can cut it out.
 * It stops the dump being passed around and run as-is; against a reader it
 * needs the body obfuscated as well.
 */


export function launchGuard(slug: string, hwid: string | null | undefined, ticket: string, launch: string): string {
    const query = new URLSearchParams({ slug, hwid: (hwid || "").trim(), k: launch }).toString()
    const url = `${scriptOrigin()}/api/whitelist/launch?${query}`
    return [
        "do",
        "local vkArg=...",
        `if vkArg~=${JSON.stringify(ticket)} then return end`,
        `local vkUrl=${JSON.stringify(url)}`,
        "local vkReq=(syn and syn.request) or (http and http.request) or http_request or request",
        "local vkOk=false",
        "for vkTry=1,3 do",
        "local vkBody",
        "if vkReq then local s,r=pcall(vkReq,{Url=vkUrl,Method=\"GET\"}) if s and type(r)==\"table\" and type(r.Body)==\"string\" and r.Body~=\"\" then vkBody=r.Body end end",
        "if not vkBody then local s,r=pcall(function() return game:HttpGet(vkUrl) end) if s and type(r)==\"string\" and r~=\"\" then vkBody=r end end",
        "if vkBody then",
        "vkOk=string.find(vkBody,'\"valid\":true',1,true)~=nil",
        "local vkKs=string.match(vkBody,'\"k\":\"(%d+)\"')",
        "if vkKs then local vkK=tonumber(vkKs) local vkG=(getgenv and getgenv()) or _G vkG[string.char(0,0,114,116)]={vkK,(48271*(vkK%2147483647))%2147483647} end",
        "if vkOk then break end",
        "end",
        "if vkTry<3 then task.wait(vkTry*2) end",
        "end",
        "if not vkOk then return end",
        "end",
    ].join("\n")
}
