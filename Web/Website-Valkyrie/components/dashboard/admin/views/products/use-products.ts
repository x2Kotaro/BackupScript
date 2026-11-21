import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';
import { emptyProductForm } from '../../constants';
import { uploadAdminImage } from '../../lib/upload-image';
import type { CatalogController } from '../../hooks/use-catalog';

/** Product modal state and the create / edit / delete calls behind it. */
export function useProducts(catalog: CatalogController) {
    const { t, pushToast } = useAdmin();
    const { dbCategories, plansOf, fetchDbProducts, fetchDbCategories } = catalog;

    const [isProductModalOpen, setIsProductModalOpen] = React.useState(false);
    const [editingProduct, setEditingProduct] = React.useState<any | null>(null);
    const [productForm, setProductForm] = React.useState(emptyProductForm());
    const [uploadingImage, setUploadingImage] = React.useState(false);
    const productFileRef = React.useRef<HTMLInputElement>(null);

    const refresh = () => { fetchDbProducts(); fetchDbCategories(); };

    const openNewProduct = () => {
        setEditingProduct(null);
        setProductForm(emptyProductForm(dbCategories.length > 0 ? dbCategories[0].id : ''));
        setIsProductModalOpen(true);
    };

    const openEditProduct = (product: any) => {
        setEditingProduct(product);
        setProductForm({
            name: product.name, description: product.description || '', image: product.image || '',
            price: String(product.price), originalPrice: product.originalPrice ? String(product.originalPrice) : '',
            status: product.status, duration: product.duration || 'ถาวร',
            features: Array.isArray(product.features) ? product.features.join('\n') : '',
            terms: product.terms || '',
            categoryId: product.categoryId, isVisible: product.isVisible,
            mapName: product.mapName || '',
            variant: product.variant || '',
            licenseType: product.licenseType || 'lifetime',
            durationDays: product.durationDays != null ? String(product.durationDays) : '',
            plans: plansOf(product.id).map((plan: any) => ({
                id: plan.id,
                duration: plan.duration || 'ถาวร',
                price: String(plan.price),
                originalPrice: plan.originalPrice ? String(plan.originalPrice) : '',
            })),
        });
        setIsProductModalOpen(true);
    };

    const handleImageUpload = async (file: File) => {
        setUploadingImage(true);
        try {
            const result = await uploadAdminImage(file, 'products');
            if (!result.ok) {
                pushToast(result.tooLarge ? t.ui.errFileTooLarge : result.error || t.ui.errUploadImage, 'error');
                return;
            }
            setProductForm((prev) => ({ ...prev, image: result.url }));
            pushToast(t.ui.imageUploaded, 'success');
        } catch {
            pushToast(t.ui.errImageHandling, 'error');
        } finally {
            setUploadingImage(false);
        }
    };

    const handleSaveProduct = async (e: React.FormEvent) => {
        e.preventDefault();
        try {
            const payload = {
                ...productForm,
                features: productForm.features ? productForm.features.split('\n').filter(Boolean) : [],
            };
            const url = editingProduct ? `/api/admin/products/${encodeURIComponent(editingProduct.id)}` : '/api/admin/products';
            const method = editingProduct ? 'PUT' : 'POST';
            const res = await fetch(url, { method, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
            if (res.ok) {
                pushToast(editingProduct ? t.ui.productUpdated : t.ui.productAdded, 'success');
                setIsProductModalOpen(false);
                setEditingProduct(null);
                setProductForm(emptyProductForm());
                refresh();
            } else {
                const d = await res.json();
                pushToast(d.error || t.ui.errGeneric, 'error');
            }
        } catch {
            pushToast(t.ui.errGeneric, 'error');
        }
    };

    const handleDeleteProduct = async (id: string) => {
        if (!(await swalConfirm({ title: t.ui.confirmDeleteProduct, danger: true }))) return;
        try {
            const res = await fetch(`/api/admin/products/${encodeURIComponent(id)}`, { method: 'DELETE' });
            if (res.ok) {
                pushToast(t.ui.productDeleted, 'success');
                refresh();
            } else {
                const d = await res.json();
                pushToast(d.error || t.ui.errGeneric, 'error');
            }
        } catch {
            pushToast(t.ui.errGeneric, 'error');
        }
    };

    return {
        isProductModalOpen, setIsProductModalOpen,
        editingProduct, setEditingProduct,
        productForm, setProductForm,
        uploadingImage, productFileRef,
        openNewProduct, openEditProduct,
        handleImageUpload, handleSaveProduct, handleDeleteProduct,
    };
}

export type ProductsController = ReturnType<typeof useProducts>;
