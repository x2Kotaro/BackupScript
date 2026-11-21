import React from 'react';
import { FileText, PlusCircle, Trash2, Edit } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { useScripts } from './use-scripts';
import { ScriptModal } from './script-modal';

export function ScriptsView() {
    const { t } = useAdmin();
    const scriptsCtrl = useScripts();
    const { scripts, setIsScriptModalOpen, setEditingScript, setScriptForm, handleDeleteScript, handleToggleScriptActive, openEditScript } = scriptsCtrl;

    return (
        <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-500">
            {/* Page Title */}
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-4">
                <div>
                    <h1 className="text-3xl font-semibold text-[var(--text-primary)] tracking-tight">{t.scripts.title}</h1>
                    <p className="text-[var(--text-secondary)] mt-1 text-sm">{t.scripts.subtitle}</p>
                </div>
                <div className="flex items-center gap-3">
                    <button
                        onClick={() => {
                            setEditingScript(null);
                            setScriptForm({ name: '', content: '', description: '', isPublic: true, isActive: true });
                            setIsScriptModalOpen(true);
                        }}
                        className="btn-bubble flex items-center gap-2 px-4 py-2 text-sm"
                    >
                        <div className="w-4 h-4 flex items-center justify-center"><PlusCircle className="w-4 h-4" /></div>
                        {t.scripts.upload}
                    </button>
                </div>
            </div>

            <div className="rounded-xl border border-[var(--border-color)] bg-[var(--bg-surface)] overflow-hidden flex flex-col">
                <div className="p-4 border-b border-[var(--border-color)] flex items-center justify-between gap-4">
                    <h3 className="text-[var(--text-primary)] font-semibold text-sm whitespace-nowrap">{t.scripts.uploadedScripts}</h3>
                </div>
                <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                        <thead>
                            <tr className="border-b border-[var(--border-color)] text-xs uppercase text-[var(--text-secondary)] font-semibold tracking-wide">
                                <th className="p-4 pl-6 w-16 text-center">Active</th>
                                <th className="p-4">Name</th>
                                <th className="p-4">Description</th>
                                <th className="p-4 text-center">Visibility</th>
                                <th className="p-4 text-center">{t.scripts.table.date}</th>
                                <th className="p-4 text-right pr-6">{t.scripts.table.actions}</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-[var(--border-color)]">
                            {scripts.length === 0 ? (
                                <tr>
                                    <td colSpan={6} className="p-8 text-center text-[var(--text-secondary)]">
                                        No scripts found. Create one to get started.
                                    </td>
                                </tr>
                            ) : (
                                scripts.map((script) => (
                                    <tr key={script.id} className={`group hover:bg-[var(--bg-surface-hover)] transition-colors ${!script.isActive ? 'opacity-60' : ''}`}>
                                        <td className="p-4 pl-6">
                                            <button
                                                onClick={() => handleToggleScriptActive(script)}
                                                className={`relative inline-flex h-6 w-11 items-center rounded-full transition-colors duration-300 focus:outline-none focus:ring-2 focus:ring-[var(--text-primary)]/20 ${script.isActive  // ใช้ property isActive ของไฟล์ใหม่
                                                    ? 'bg-[var(--text-primary)]'
                                                    : 'bg-[var(--border-color)] border border-[var(--border-color)]'
                                                    }`}
                                            >
                                                <span className="sr-only">Toggle status</span>
                                                <span
                                                    className={`inline-block h-4 w-4 transform rounded-full transition duration-300 ease-in-out ${script.isActive  // ใช้ property isActive ของไฟล์ใหม่
                                                        ? 'translate-x-6 bg-[var(--bg-surface)]'
                                                        : 'translate-x-1 bg-[#a1a1aa]'
                                                        }`}
                                                />
                                            </button>
                                        </td>
                                        <td className="p-4">
                                            <div className="font-semibold text-[var(--text-primary)]">{script.name}</div>
                                            <div className="text-xs text-[var(--text-secondary)] font-semibold tracking-wide">{script.slug}</div>
                                        </td>
                                        <td className="p-4">
                                            <div className="text-sm text-[var(--text-secondary)] truncate max-w-[200px]">{script.description || '-'}</div>
                                        </td>
                                        <td className="p-4 text-center">
                                            <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${script.isPublic
                                                ? 'bg-[var(--bo-tone-strong-bg)] text-[var(--text-primary)] border-[var(--bo-tone-strong-border)]'
                                                : 'bg-transparent text-[var(--text-muted)] border-dashed border-[var(--bo-tone-strong-border)]'
                                                }`}>
                                                {script.isPublic ? 'Public' : 'Private'}
                                            </span>
                                        </td>
                                        <td className="p-4 text-center text-xs text-[var(--text-secondary)]">
                                            {new Date(script.createdAt).toLocaleDateString()}
                                        </td>
                                        <td className="p-4 pr-6 text-right">
                                            <div className="flex items-center justify-end gap-2">
                                                <a
                                                    href={`/api/raw/${encodeURIComponent(script.slug)}`}
                                                    target="_blank"
                                                    rel="noopener noreferrer"
                                                    className="p-1.5 rounded hover:bg-[var(--bg-background)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors"
                                                    title="View Raw"
                                                >
                                                    <FileText className="w-4 h-4" />
                                                </a>
                                                <button
                                                    onClick={() => openEditScript(script)}
                                                    className="p-1.5 rounded hover:bg-[var(--bg-background)] text-[var(--text-secondary)] hover:text-[var(--bo-accent)] transition-colors cursor-pointer"
                                                    title="Edit"
                                                >
                                                    <Edit className="w-4 h-4" />
                                                </button>
                                                <button
                                                    onClick={() => handleDeleteScript(script.id)}
                                                    className="p-1.5 rounded hover:bg-[var(--bg-background)] text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors cursor-pointer"
                                                    title="Delete"
                                                >
                                                    <Trash2 className="w-4 h-4" />
                                                </button>
                                            </div>
                                        </td>
                                    </tr>
                                ))
                            )}
                        </tbody>
                    </table>
                </div>
            </div>
            <ScriptModal scriptsCtrl={scriptsCtrl} />
        </div>
    );
}
