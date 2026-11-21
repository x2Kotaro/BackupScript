import React from 'react';
import { FileText, X, Upload } from 'lucide-react';
import { ModalPortal } from '../../layout/modal-portal';
import { type ScriptsController } from './use-scripts';

export function ScriptModal({ scriptsCtrl }: { scriptsCtrl: ScriptsController }) {
    const { isScriptModalOpen, setIsScriptModalOpen, editingScript, scriptForm, setScriptForm, handleCreateScript, handleUpdateScript } = scriptsCtrl;

    if (!(isScriptModalOpen)) return null;

    return (
        <ModalPortal>
            <div className="fixed inset-0 z-[100] flex items-center justify-center p-4">
                <div className="absolute inset-0 bg-black/80 backdrop-blur-sm transition-opacity animate-in fade-in" onClick={() => setIsScriptModalOpen(false)}></div>
                <div className="relative bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl w-full max-w-lg overflow-hidden shadow-2xl animate-in fade-in zoom-in-95 duration-200">
                    <div className="p-6 border-b border-[var(--border-color)] flex items-center justify-between">
                        <h2 className="text-xl font-semibold text-[var(--text-primary)] flex items-center gap-2">
                            <FileText className="w-5 h-5 text-[var(--bo-accent)]" />
                            {editingScript ? 'Edit Script' : 'Add Script'}
                        </h2>
                        <button onClick={() => setIsScriptModalOpen(false)} className="text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors">
                            <X className="w-5 h-5" />
                        </button>
                    </div>
                    <form onSubmit={editingScript ? handleUpdateScript : handleCreateScript} className="p-6 space-y-4">
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">Name *</label>
                            <input
                                type="text"
                                required
                                value={scriptForm.name}
                                onChange={(e) => setScriptForm({ ...scriptForm, name: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                                placeholder="e.g. My Awesome Script"
                            />
                            {editingScript && <p className="text-[10px] text-[var(--text-secondary)] mt-1">Slug: {editingScript.slug}</p>}
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">Content *</label>
                            <textarea
                                required
                                value={scriptForm.content}
                                onChange={(e) => setScriptForm({ ...scriptForm, content: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] font-semibold tracking-wide focus:outline-none focus:border-[var(--bo-accent)] h-40 resize-none"
                                placeholder="Paste your script content here..."
                            />
                        </div>
                        <div>
                            <label className="block text-[10px] font-semibold text-[var(--text-secondary)] uppercase mb-1">Description</label>
                            <input
                                type="text"
                                value={scriptForm.description}
                                onChange={(e) => setScriptForm({ ...scriptForm, description: e.target.value })}
                                className="w-full bg-[var(--bg-background)] border border-[var(--border-color)] rounded py-2 px-3 text-sm text-[var(--text-primary)] focus:outline-none focus:border-[var(--bo-accent)] font-semibold"
                                placeholder="Brief description of the script"
                            />
                        </div>
                        <div className="flex items-center gap-3">
                            <input
                                type="checkbox"
                                id="scriptPublic"
                                checked={scriptForm.isPublic}
                                onChange={(e) => setScriptForm({ ...scriptForm, isPublic: e.target.checked })}
                                className="w-4 h-4 accent-[var(--bo-accent)]"
                            />
                            <label htmlFor="scriptPublic" className="text-sm text-[var(--text-primary)] font-semibold">Public (Accessible via raw link)</label>
                        </div>
                        <div className="flex items-center gap-3">
                            <input
                                type="checkbox"
                                id="scriptActive"
                                checked={scriptForm.isActive}
                                onChange={(e) => setScriptForm({ ...scriptForm, isActive: e.target.checked })}
                                className="w-4 h-4 accent-[var(--bo-accent)]"
                            />
                            <label htmlFor="scriptActive" className="text-sm text-[var(--text-primary)] font-semibold">Active</label>
                        </div>

                        {/* File Upload Input */}
                        <div className="pt-2">
                            <input
                                type="file"
                                accept=".txt,.lua,.js,.ts,.json"
                                className="hidden"
                                id="scriptFileUpload"
                                onChange={(e) => {
                                    const file = e.target.files?.[0];
                                    if (file) {
                                        const reader = new FileReader();
                                        reader.onload = (event) => {
                                            const text = event.target?.result as string;
                                            setScriptForm(prev => ({ ...prev, content: text }));
                                        };
                                        reader.readAsText(file);
                                    }
                                }}
                            />
                            <button
                                type="button"
                                onClick={() => document.getElementById('scriptFileUpload')?.click()}
                                className="w-full flex justify-center items-center gap-2 px-4 py-2 bg-[var(--bg-background)] hover:bg-[var(--bg-surface-hover)] border border-dashed border-[var(--border-color)] hover:border-[var(--bo-accent)] text-[var(--text-secondary)] hover:text-[var(--bo-accent)] rounded transition-all cursor-pointer text-sm font-semibold"
                            >
                                <Upload className="w-4 h-4" />
                                Upload File Content
                            </button>
                        </div>

                        <button
                            type="submit"
                            className="btn-bubble btn-bubble-block w-full py-3 mt-4 uppercase tracking-tight text-sm"
                        >
                            {editingScript ? 'Update Script' : 'Create Script'}
                        </button>
                    </form>
                </div>
            </div>
        </ModalPortal>
    );
}
