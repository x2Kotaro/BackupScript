import type { Prisma, Product } from "@prisma/client";
import { isPremierType, type PlanInput } from "@/lib/license";

/** A refusal worded for the admin, as opposed to a bug. */
export class PlanError extends Error {}

/**
 * Makes a product's plans match the form: creates new rows, re-copies the shared
 * fields onto existing ones, and removes the rows no longer listed. Stock and
 * keys are never touched, so a plan keeps them through any edit.
 *
 * A row may also carry the id of a product sold separately so far; that product
 * becomes a plan with its keys intact.
 */
export async function syncProductPlans(tx: Prisma.TransactionClient, parent: Product, plans: PlanInput[]) {
    if (parent.parentId) throw new PlanError("ตัวเลือกย่อยมีตัวเลือกของตัวเองไม่ได้");

    const existing = await tx.product.findMany({
        where: { parentId: parent.id },
        select: { id: true, name: true, stock: true },
    });
    const existingIds = new Set(existing.map((p) => p.id));
    const keptIds = new Set(plans.map((p) => p.id));

    for (const plan of existing) {
        if (keptIds.has(plan.id)) continue;
        // Deleting a row deletes its keys, and those are codes already live in the bot.
        if (plan.stock > 0) {
            throw new PlanError(`"${plan.name}" ยังมีคีย์เหลือ ${plan.stock} ชิ้น — ลบคีย์ออกก่อนจึงจะเอาตัวเลือกนี้ออกได้`);
        }
        await tx.product.delete({ where: { id: plan.id } });
    }

    const isPremier = isPremierType(parent.licenseType);

    for (const plan of plans) {
        // Keys of a premier plan have to expire: see the note on Product.licenseType.
        if (isPremier && plan.days === null) throw new PlanError("Premier ขายแบบถาวรไม่ได้");

        if (plan.id && !existingIds.has(plan.id)) {
            const merged = await tx.product.findUnique({
                where: { id: plan.id },
                select: { id: true, name: true, mapName: true, parentId: true, _count: { select: { plans: true } } },
            });
            if (!merged || merged.id === parent.id || merged.parentId || merged._count.plans > 0) {
                throw new PlanError(`รวมสินค้า "${merged?.name ?? plan.id}" เข้ามาไม่ได้`);
            }
            // Its unsold keys were generated for its own map.
            if (merged.mapName !== parent.mapName) {
                throw new PlanError(`"${merged.name}" ผูกกับคนละแมพ จึงรวมเข้ามาไม่ได้`);
            }
        }

        const data = {
            name: `${parent.name} [${plan.duration}]`,
            slug: `${parent.slug}-${plan.days ?? "lifetime"}`,
            description: parent.description,
            image: parent.image,
            features: parent.features,
            terms: parent.terms,
            categoryId: parent.categoryId,
            status: parent.status,
            isVisible: parent.isVisible,
            mapName: parent.mapName,
            variant: parent.variant,
            licenseType: isPremier ? "premier" : plan.days === null ? "lifetime" : "monthly",
            durationDays: plan.days,
            duration: plan.duration,
            price: plan.price,
            originalPrice: plan.originalPrice,
            parentId: parent.id,
        };

        if (plan.id) await tx.product.update({ where: { id: plan.id }, data });
        else await tx.product.create({ data: { ...data, stock: 0 } });
    }
}
