import React from 'react';
import { swalConfirm } from '@/lib/swal';
import { scriptToBase64, scriptFromBase64, scriptSaveError } from '../../lib/script-codec';
import type { Script } from '../../types';
import { useAdmin } from '../../context/admin-context';

export function useScripts() {
    const { pushToast } = useAdmin();

    const [scripts, setScripts] = React.useState<Script[]>([]);
    const [isScriptModalOpen, setIsScriptModalOpen] = React.useState(false);
    const [editingScript, setEditingScript] = React.useState<Script | null>(null);
    const [scriptForm, setScriptForm] = React.useState({
        name: '',
        content: '',
        description: '',
        isPublic: true,
        isActive: true
    });

    const fetchScripts = async () => {
        try {
            const res = await fetch('/api/admin/scripts');
            if (res.ok) {
                const data = await res.json();
                setScripts(data);
            }
        } catch (error) {
            console.error("Failed to fetch scripts:", error);
            pushToast('Failed to fetch scripts', 'error');
        }
    };


    const scriptPayload = (form: typeof scriptForm) => {
        const { content, ...rest } = form;
        return JSON.stringify({ ...rest, contentB64: scriptToBase64(content) });
    };

    const handleCreateScript = async (e: React.FormEvent) => {
        e.preventDefault();
        try {
            const res = await fetch('/api/admin/scripts', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: scriptPayload(scriptForm)
            });
            if (res.ok) {
                pushToast('Script created successfully', 'success');
                setIsScriptModalOpen(false);
                fetchScripts();
                setScriptForm({ name: '', content: '', description: '', isPublic: true, isActive: true });
            } else {
                pushToast(await scriptSaveError(res, 'Failed to create script'), 'error');
            }
        } catch (error) {
            console.error("Failed to create script:", error);
            pushToast('Failed to create script', 'error');
        }
    };

    const handleUpdateScript = async (e: React.FormEvent) => {
        e.preventDefault();
        if (!editingScript) return;
        try {
            const res = await fetch(`/api/admin/scripts/${encodeURIComponent(editingScript.id)}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: scriptPayload(scriptForm)
            });
            if (res.ok) {
                pushToast('Script updated successfully', 'success');
                setIsScriptModalOpen(false);
                fetchScripts();
                setEditingScript(null);
                setScriptForm({ name: '', content: '', description: '', isPublic: true, isActive: true });
            } else {
                pushToast(await scriptSaveError(res, 'Failed to update script'), 'error');
            }
        } catch (error) {
            console.error("Failed to update script:", error);
            pushToast('Failed to update script', 'error');
        }
    };

    const handleDeleteScript = async (id: string) => {
        if (!(await swalConfirm({ title: "Are you sure you want to delete this script?", danger: true }))) return;
        try {
            const res = await fetch(`/api/admin/scripts/${encodeURIComponent(id)}`, {
                method: 'DELETE'
            });
            if (res.ok) {
                pushToast('Script deleted successfully', 'success');
                fetchScripts();
            } else {
                pushToast('Failed to delete script', 'error');
            }
        } catch (error) {
            console.error("Failed to delete script:", error);
            pushToast('Failed to delete script', 'error');
        }
    };

    const handleToggleScriptActive = async (script: Script) => {
        try {
            // Optimistic update
            const updatedScripts = scripts.map((s) => s.id === script.id ? { ...s, isActive: !s.isActive } : s);
            setScripts(updatedScripts);

            const res = await fetch(`/api/admin/scripts/${encodeURIComponent(script.id)}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ isActive: !script.isActive })
            });

            if (!res.ok) {
                // Revert on failure
                fetchScripts();
                pushToast('Failed to update script status', 'error');
            } else {
                pushToast(`Script set to ${!script.isActive ? 'Active' : 'Inactive'}`, 'success');
            }
        } catch (error) {
            console.error("Failed to toggle script active:", error);
            fetchScripts();
            pushToast('Failed to toggle script status', 'error');
        }
    };
    const openEditScript = (script: Script) => {
        setEditingScript(script);
        setScriptForm({
            name: script.name,
            // Stored as base64. Showing it raw meant an edit that only touched
            // the name saved the base64 back through the encoder a second
            // time, and the loader then served base64 instead of Lua.
            content: scriptFromBase64(script.content),
            description: script.description || '',
            isPublic: script.isPublic,
            isActive: script.isActive
        });
        setIsScriptModalOpen(true);
    };

    React.useEffect(() => {
        fetchScripts();
    }, []);

    return {
        scripts,
        setScripts,
        isScriptModalOpen,
        setIsScriptModalOpen,
        editingScript,
        setEditingScript,
        scriptForm,
        setScriptForm,
        fetchScripts,
        scriptPayload,
        handleCreateScript,
        handleUpdateScript,
        handleDeleteScript,
        handleToggleScriptActive,
        openEditScript,
    };
}

export type ScriptsController = ReturnType<typeof useScripts>;
