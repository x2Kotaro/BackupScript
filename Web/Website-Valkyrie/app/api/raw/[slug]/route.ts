
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { hasPermission } from "@/lib/permissions";
import { scriptAccess } from "@/lib/script-access";
import { issueLaunch, ticketsEnforced, verifyTicket } from "@/lib/script-ticket";
import { launchGuard } from "@/lib/script-guard";
import { sealBody } from "@/lib/script-seal";
import { obfLaunchGuard, obfOpenSlugs, obfSealBody, obfStubEnabled, obfuscateOpen } from "@/lib/script-obf";
import { scriptDataPrologue } from "@/lib/script-data";

import { scriptDecoy } from "@/lib/script-decoy";

export async function GET(
    req: Request,
    { params }: { params: Promise<{ slug: string }> }
) {
    const { slug } = await params;
    const userAgent = req.headers.get("user-agent") || "";
    const isRoblox = userAgent.includes("Roblox") || userAgent.includes("WinInet");

    // Check if current user is an admin or owner.
    //
    // Skipped entirely for Roblox executors: they carry no session cookie, so
    // the lookup can only ever return null, and this route is hit once per game
    // join — by far the highest-volume endpoint on the site.
    const session = isRoblox ? null : await getServerSession(authOptions);
    // `isAdmin` is set on the token at Discord sign-in, before the 2FA step, so
    // it alone let a staff account that never passed 2FA (or an admin without
    // the scripts permission) read every script in the clear. The preview needs
    // a finished admin session with the same "scripts" right as the editor API.
    const isAdmin = hasPermission(session, "scripts")
        && (session?.user as any)?.requires2FA !== true;

    try {
        const script = await prisma.script.findUnique({
            where: { slug },
        });

        if (!script) {
            const accessDeniedHtml = `
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Not Found - VALKYRIE HUB</title>
    <link href="https://fonts.googleapis.com/css2?family=Prompt:wght@400;600;700&display=swap" rel="stylesheet">
    <style>
        body { background: #000; color: #fff; font-family: 'Prompt', sans-serif; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; }
        h1 { color: #ff4d4d; }
    </style>
</head>
<body>
    <h1>ไม่พบสคริปต์ที่ระบุ</h1>
</body>
</html>`;
            return new NextResponse(accessDeniedHtml, { status: 404, headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" } });
        }

        // Admin/Owner can preview anything that exists. Everyone else needs the
        // script Public and Active, and then:
        //   * an open script (the loader, UI libraries) only needs the executor
        //     UA, because it runs before any key has been checked;
        //   * a licensed script needs a ticket from /api/whitelist/check, bound
        //     to its map and this HWID. The User-Agent proves nothing here --
        //     anyone can send "Roblox";
        //   * an unlisted script is treated as licensed with no map, so no
        //     ticket opens it. See lib/script-access.ts.
        const access = scriptAccess(slug);
        const paid = access.kind !== "open";
        const query = new URL(req.url).searchParams;
        const licensed = access.kind === "licensed"
            && verifyTicket(query.get("ticket"), access.map, query.get("hwid"));
        const live = script.isPublic && script.isActive;

        let canAccess: boolean;
        if (isAdmin) canAccess = true;
        else if (!live) canAccess = false;
        else if (!paid) canAccess = isRoblox;
        else if (licensed) canAccess = true;
        else if (!ticketsEnforced() && isRoblox) {
            // Rollout window: the old loader sends no ticket. Logged so the
            // switch to SCRIPT_TICKET_ENFORCE=1 can wait until this goes quiet.
            console.warn(`[raw] ${slug} served without a valid ticket (enforcement off)`);
            canAccess = true;
        } else {
            if (access.kind === "unlisted") {
                console.error(`[raw] ${slug} is in neither OPEN_SCRIPTS nor SCRIPT_MAPS (lib/script-access.ts); refused`);
            }
            canAccess = false;
        }

        // ui=1 can only reduce access to an inert UI snapshot. The decoy loader
        // uses it so its child request can never reach a real game body, even
        // during the legacy ticket rollout or with an admin cookie.
        if (!canAccess || query.get("ui") === "1") {
            const decoy = await scriptDecoy(slug, Buffer.from(script.content, "base64").toString("utf8"));
            return new NextResponse(decoy, {
                headers: {
                    "Content-Type": "text/plain; charset=utf-8",
                    "Cache-Control": "private, no-store",
                    Vary: "User-Agent, Cookie",
                    "X-Content-Type-Options": "nosniff",
                },
            });
        }

        // Return decoded raw text content
        let decodedContent = Buffer.from(script.content, 'base64').toString('utf-8');

        // A body served against a ticket starts with the launch guard, so a copy
        // dumped from memory runs nothing unless the loader starts it and the
        // site still vouches for it (lib/script-guard.ts). Only with a ticket:
        // the old loader, served during the rollout window, could never pass it.
        if (!isAdmin && licensed && access.kind === "licensed") {
            const ticket = query.get("ticket") as string;
            const launch = issueLaunch(access.map, query.get("hwid"));
            if (launch) {
                // SCRIPT_SEAL encrypts the body under a key the launch endpoint
                // only releases for a live, HWID-bound token, so deleting the
                // guard from a dump leaves ciphertext. SECURE BY DEFAULT: on
                // unless SCRIPT_SEAL=0 (the plaintext-guard rollout window is
                // over -- a static dump of an unsealed body is self-decrypting).
                // SCRIPT_OBF_STUB (obfStubEnabled, also default-on) swaps both
                // for the Clyde-obfuscated stub (lib/script-obf.ts): same
                // protocol, unreadable. SCRIPT_TICKET_SECRET must be set for a
                // launch to issue at all; without it this whole block is skipped.
                const seal = process.env.SCRIPT_SEAL !== "0";
                const hwid = query.get("hwid");
                if (obfStubEnabled()) {
                    decodedContent = seal
                        ? await obfSealBody(decodedContent, slug, hwid, ticket, launch)
                        : (await obfLaunchGuard(slug, hwid, ticket, launch)) + "\n" + decodedContent;
                } else {
                    decodedContent = seal
                        ? sealBody(decodedContent, slug, hwid, ticket, launch)
                        : launchGuard(slug, hwid, ticket, launch) + "\n" + decodedContent;
                }
                // Server-owned data (the measured IP, e.g. King Legacy's quest/
                // position tables) is NOT embedded: this only injects a short-lived
                // URL the hub fetches from /api/script-data at startup, so the data
                // bytes never ship in the file and getting them takes a live,
                // HWID-bound call the server controls (lib/script-data.ts).
                const dataPrologue = scriptDataPrologue(slug, hwid, launch);
                if (dataPrologue) decodedContent = dataPrologue + decodedContent;
            }
        }

        // Open scripts listed in SCRIPT_OBF_OPEN (the loader) go out VM-obfuscated,
        // built once per pushed version (lib/script-obf.ts). The admin preview is
        // obfuscated too: /api/raw must never hand back the readable loader to
        // anyone over the wire (the source stays readable in the repo / DB for
        // editing). The stored body is kept raw, so this is a single obf pass --
        // never pre-obfuscate the stored copy, or this would VM-wrap it twice.
        if (!paid && obfOpenSlugs().has(slug)) {
            decodedContent = await obfuscateOpen(slug, decodedContent);
        }

        // Wrap paid scripts in a per-request, self-decoding stub (different
        // bytes every fetch) with a watermark that ties a leaked copy to the
        // machine it was served to. Behind SCRIPT_WRAP so it can be switched on
        // after the ticket rollout.
        //
        // Applies to the admin/owner preview too: /api/raw must never hand back
        // readable source to anyone, so a leaked admin session cannot dump a
        // paid script in the clear. The preview shows the wrapper, not the Lua.

        // Cache the executor response at the edge. Script bodies are LongText and
        // this endpoint is fetched on every game join, so serving each one from
        // the function was the dominant script-side origin transfer.
        //
        // `Vary: User-Agent` is load-bearing, not an optimisation: access here is
        // decided by the User-Agent, so a cache keyed on the path alone could hand
        // a browser the copy stored for an executor and defeat the check above.
        // The admin preview stays uncached — it is the one case that depends on a
        // cookie, and a shared cache must never hold a per-cookie response.
        //
        // A paid script is never cached either: a shared cache would hand the
        // copy fetched with one buyer's ticket to anyone asking for the path,
        // which is exactly the hole the ticket closes.
        const cacheControl = isAdmin || paid
            ? "private, no-store"
            : "public, s-maxage=300, stale-while-revalidate=600";

        return new NextResponse(decodedContent, {
            headers: {
                "Content-Type": "text/plain; charset=utf-8",
                "Cache-Control": cacheControl,
                Vary: "User-Agent",
            },
        });
    } catch (error) {
        console.error("Error fetching raw script:", error);
        return new NextResponse("Internal Server Error", { status: 500 });
    }
}
