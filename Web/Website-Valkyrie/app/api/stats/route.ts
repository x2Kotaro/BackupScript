import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

/**
 * Public counters for the landing page's stats row.
 *
 * `customers` counts distinct users with at least one successful purchase —
 * real people who actually bought, not registrations — so the number on the
 * page is one nobody has to defend. It is a `groupBy`, not `findMany({
 * distinct })`: Prisma applies `distinct` in the query engine, which would
 * pull every purchase row across the wire just to count the unique ids.
 *
 * `months` counts whole months since launch. The page turns it into "เดือน"
 * while it is under a year and "ปี" after that, so the label ages by itself
 * and nothing here needs editing on an anniversary.
 *
 * Polled by every visitor, so it returns two integers and nothing else, and is
 * cached at the edge for an hour: these values move slowly and a stale minute
 * is invisible.
 */

// Site launch — 1 August 2026, as a Bangkok wall-clock date.
const LAUNCH_YEAR = 2026;
const LAUNCH_MONTH = 8; // 1-based
const LAUNCH_DAY = 1;

const BANGKOK_OFFSET_MS = 7 * 60 * 60 * 1000;

/**
 * Whole months elapsed, measured on the Bangkok calendar.
 *
 * The getters are the UTC ones on purpose: production runs in UTC, so
 * `getMonth()` on a Bangkok-midnight date reports the *previous* day's month
 * for the first seven hours of every day. Shifting the instant and then
 * reading it in UTC gives the same answer on a laptop in +07 and on a UTC
 * server.
 */
function wholeMonthsSinceLaunch(now: Date): number {
  const bkk = new Date(now.getTime() + BANGKOK_OFFSET_MS);

  let months =
    (bkk.getUTCFullYear() - LAUNCH_YEAR) * 12 +
    (bkk.getUTCMonth() + 1 - LAUNCH_MONTH);

  // Not a full month yet if we have not reached the same day-of-month.
  if (bkk.getUTCDate() < LAUNCH_DAY) months -= 1;

  return Math.max(0, months);
}

export async function GET() {
  try {
    const buyers = await prisma.transaction.groupBy({
      by: ["userId"],
      where: { type: "purchase", status: "success" },
    });

    return NextResponse.json(
      {
        customers: buyers.length,
        months: wholeMonthsSinceLaunch(new Date()),
      },
      { headers: { "Cache-Control": "public, s-maxage=3600, stale-while-revalidate=86400" } },
    );
  } catch (error) {
    console.error("Error fetching site stats:", error);
    return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
  }
}
