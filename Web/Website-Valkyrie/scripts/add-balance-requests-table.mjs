// Creates the BalanceRequest table (admin balance changes awaiting Founder
// approval). Run once before deploying that change:
//   npm run db:add-balance-requests        (Plesk "Run npm command": run db:add-balance-requests)
//
// DATABASE_URL comes from the environment (Plesk sets it for the app); a local
// .env is read too when there is one. Do not use `prisma db push`: the live
// database holds tables the bot owns that are not in schema.prisma, and it
// would drop them. Safe to re-run.
import { existsSync } from "node:fs"
import { PrismaClient } from "@prisma/client"

if (existsSync(".env")) {
    try { process.loadEnvFile(".env") } catch { /* older Node: rely on the environment */ }
}
if (!process.env.DATABASE_URL) {
    console.error("DATABASE_URL is not set. Add it in Plesk > Node.js > Custom environment variables, or to .env.")
    process.exit(1)
}

const prisma = new PrismaClient()

await prisma.$executeRawUnsafe(`
    CREATE TABLE IF NOT EXISTS \`BalanceRequest\` (
        \`id\` VARCHAR(191) NOT NULL,
        \`userId\` VARCHAR(191) NOT NULL,
        \`mode\` VARCHAR(191) NOT NULL,
        \`amount\` DOUBLE NOT NULL,
        \`note\` VARCHAR(200) NULL,
        \`requestedBy\` VARCHAR(191) NOT NULL,
        \`requestedByName\` VARCHAR(191) NULL,
        \`status\` VARCHAR(191) NOT NULL DEFAULT 'pending',
        \`decidedBy\` VARCHAR(191) NULL,
        \`decidedAt\` DATETIME(3) NULL,
        \`balanceBefore\` DOUBLE NULL,
        \`balanceAfter\` DOUBLE NULL,
        \`createdAt\` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
        PRIMARY KEY (\`id\`),
        INDEX \`BalanceRequest_status_createdAt_idx\` (\`status\`, \`createdAt\`),
        INDEX \`BalanceRequest_userId_idx\` (\`userId\`)
    ) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci
`)
console.log("BalanceRequest table is ready.")

await prisma.$disconnect()
