import { prisma } from "@/lib/prisma";

const RETENTION_DAYS = 30;

export async function cleanupSoldProductKeys(days: number = RETENTION_DAYS) {
  const cutoff = new Date(Date.now() - days * 24 * 60 * 60 * 1000);

  const result = await prisma.productKey.deleteMany({
    where: {
      status: "sold",
      soldAt: {
        not: null,
        lte: cutoff,
      },
    },
  });

  return {
    deletedCount: result.count,
    cutoff,
  };
}

