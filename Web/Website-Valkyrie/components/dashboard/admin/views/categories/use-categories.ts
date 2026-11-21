import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { useAdmin } from '../../context/admin-context';
import { emptyCategoryForm } from '../../constants';
import { uploadAdminImage } from '../../lib/upload-image';
import type { CatalogController } from '../../hooks/use-catalog';

/** Category modal state and the create / edit / delete calls behind it. */
export function useCategories(catalog: CatalogController) {
    const { t, pushToast } = useAdmin();
    const { fetchDbCategories } = catalog;

    const [isCategoryModalOpen, setIsCategoryModalOpen] = React.useState(false);
    const [editingCategory, setEditingCategory] = React.useState<any | null>(null);
    const [categoryForm, setCategoryForm] = React.useState(emptyCategoryForm());
    const [uploadingImage, setUploadingImage] = React.useState(false);
    const categoryFileRef = React.useRef<HTMLInputElement>(null);

    const openNewCategory = () => {
        setEditingCategory(null);
        setCategoryForm(emptyCategoryForm());
        setIsCategoryModalOpen(true);
    };

    const openEditCategory = (cat: any) => {
        setEditingCategory(cat);
        setCategoryForm({ name: cat.name, description: cat.description || '', image: cat.image || '', status: cat.status });
        setIsCategoryModalOpen(true);
    };

    const handleImageUpload = async (file: File) => {
        setUploadingImage(true);
        try {
            const result = await uploadAdminImage(file, 'categories');
            if (!result.ok) {
                pushToast(result.tooLarge ? t.ui.errFileTooLarge : result.error || t.ui.errUploadImage, 'error');
                return;
            }
            setCategoryForm((prev) => ({ ...prev, image: result.url }));
            pushToast(t.ui.imageUploaded, 'success');
        } catch {
            pushToast(t.ui.errImageHandling, 'error');
        } finally {
            setUploadingImage(false);
        }
    };

    const handleSaveCategory = async (e: React.FormEvent) => {
        e.preventDefault();
        try {
            const url = editingCategory ? `/api/admin/categories/${encodeURIComponent(editingCategory.id)}` : '/api/admin/categories';
            const method = editingCategory ? 'PUT' : 'POST';
            const res = await fetch(url, { method, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(categoryForm) });
            if (res.ok) {
                pushToast(editingCategory ? t.ui.categoryUpdated : t.ui.categoryAdded, 'success');
                setIsCategoryModalOpen(false);
                setEditingCategory(null);
                setCategoryForm(emptyCategoryForm());
                await fetchDbCategories();
            } else {
                const d = await res.json();
                pushToast(d.error || t.ui.errGeneric, 'error');
            }
        } catch {
            pushToast(t.ui.errConnection, 'error');
        }
    };

    const handleDeleteCategory = async (id: string) => {
        if (!(await swalConfirm({ title: t.ui.confirmDeleteCategory, danger: true }))) return;
        try {
            const res = await fetch(`/api/admin/categories/${encodeURIComponent(id)}`, { method: 'DELETE' });
            if (res.ok) {
                pushToast(t.ui.categoryDeleted, 'success');
                fetchDbCategories();
            } else {
                const d = await res.json();
                pushToast(d.error || t.ui.errGeneric, 'error');
            }
        } catch {
            pushToast(t.ui.errGeneric, 'error');
        }
    };

    return {
        isCategoryModalOpen, setIsCategoryModalOpen,
        editingCategory, setEditingCategory,
        categoryForm, setCategoryForm,
        uploadingImage, categoryFileRef,
        openNewCategory, openEditCategory,
        handleImageUpload, handleSaveCategory, handleDeleteCategory,
    };
}

export type CategoriesController = ReturnType<typeof useCategories>;
