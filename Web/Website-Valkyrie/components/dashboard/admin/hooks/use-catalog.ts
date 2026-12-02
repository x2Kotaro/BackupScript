import React from 'react';

/**
 * Products, categories and bot maps as the admin API returns them. Each view
 * that needs the catalog loads its own copy on mount, so what it shows is
 * never older than the moment the view was opened.
 */
export function useCatalog({ withMaps = false }: { withMaps?: boolean } = {}) {
    const [dbProducts, setDbProducts] = React.useState<any[]>([]);
    const [dbCategories, setDbCategories] = React.useState<any[]>([]);
    const [botMaps, setBotMaps] = React.useState<{ mapName: string; placeId?: string | null }[]>([]);

    const lowStockItems = React.useMemo(
        () => dbProducts
            .filter((p: any) => p.stock > 0 && p.stock <= 5)
            .map((p: any) => ({ id: p.id as string, name: p.name as string, stockLeft: p.stock as number })),
        [dbProducts]
    );

    // Plans are full rows for restock and stock counts, but the product list and
    // the form treat them as part of their parent.
    const parentProducts = React.useMemo(() => dbProducts.filter((p: any) => !p.parentId), [dbProducts]);
    const plansOf = React.useCallback(
        (id?: string) => dbProducts.filter((p: any) => p.parentId === id),
        [dbProducts]
    );

    const fetchDbCategories = React.useCallback(async () => {
        try {
            const res = await fetch('/api/admin/categories');
            if (res.ok) setDbCategories(await res.json());
        } catch (err) { console.error('Failed to fetch categories', err); }
    }, []);

    const fetchDbProducts = React.useCallback(async () => {
        try {
            const res = await fetch('/api/admin/products');
            if (res.ok) setDbProducts(await res.json());
        } catch (err) { console.error('Failed to fetch products', err); }
    }, []);

    const fetchBotMaps = React.useCallback(async () => {
        try {
            const res = await fetch('/api/admin/maps');
            if (res.ok) setBotMaps(await res.json());
        } catch (err) { console.error('Failed to fetch maps', err); }
    }, []);

    React.useEffect(() => {
        fetchDbProducts();
        fetchDbCategories();
        if (withMaps) fetchBotMaps();
    }, [fetchDbProducts, fetchDbCategories, fetchBotMaps, withMaps]);

    return {
        dbProducts, dbCategories, botMaps,
        lowStockItems, parentProducts, plansOf,
        fetchDbProducts, fetchDbCategories, fetchBotMaps,
    };
}

export type CatalogController = ReturnType<typeof useCatalog>;
