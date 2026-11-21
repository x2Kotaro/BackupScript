// Creates the KaitanBlock table (Roblox accounts an admin disconnected).
// Run once before deploying that change:
//   npm run db:add-kaitan-blocks           (Plesk "Run npm command": run db:add-kaitan-blocks
//                                           or: exec -- node scripts/add-kaitan-blocks-table.mjs)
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
    CREATE TABLE IF NOT EXISTS \`KaitanBlock\` (
        \`id\` VARCHAR(191) NOT NULL,
        \`robloxId\` VARCHAR(191) NOT NULL,
        \`ownerDiscordId\` VARCHAR(191) NULL,
        \`robloxName\` VARCHAR(191) NULL,
        \`reason\` VARCHAR(200) NULL,
        \`blockedBy\` VARCHAR(191) NOT NULL,
        \`blockedByName\` VARCHAR(191) NULL,
        \`expiresAt\` DATETIME(3) NULL,
        \`createdAt\` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
        PRIMARY KEY (\`id\`),
        UNIQUE INDEX \`KaitanBlock_robloxId_key\` (\`robloxId\`),
        INDEX \`KaitanBlock_expiresAt_idx\` (\`expiresAt\`)
    ) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci
`)
console.log("KaitanBlock table is ready.")

await prisma.$disconnect()
