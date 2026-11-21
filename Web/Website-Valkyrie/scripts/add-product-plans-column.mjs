// Adds Product.parentId for product plans. Run once before deploying that change:
//   node --env-file=.env scripts/add-product-plans-column.mjs
//
// Do not use `prisma db push` for this: the live database holds tables the bot
// owns that are not in schema.prisma (community_xp, key_admins, ...), and it
// would drop them. Safe to re-run; old code simply ignores the new column.
import { PrismaClient } from "@prisma/client"

const prisma = new PrismaClient()

const [{ count }] = await prisma.$queryRaw`
    SELECT COUNT(*) AS count FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'Product' AND COLUMN_NAME = 'parentId'
`

if (Number(count) > 0) {
    console.log("Product.parentId already exists; nothing to do.")
} else {
    await prisma.$executeRawUnsafe("ALTER TABLE `Product` ADD COLUMN `parentId` VARCHAR(191) NULL")
    await prisma.$executeRawUnsafe("CREATE INDEX `Product_parentId_idx` ON `Product`(`parentId`)")
    await prisma.$executeRawUnsafe(
        "ALTER TABLE `Product` ADD CONSTRAINT `Product_parentId_fkey` FOREIGN KEY (`parentId`) REFERENCES `Product`(`id`) ON DELETE CASCADE ON UPDATE CASCADE"
    )
    console.log("Added Product.parentId.")
}

await prisma.$disconnect()
