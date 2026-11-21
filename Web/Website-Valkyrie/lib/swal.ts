import Swal from "sweetalert2";

// Themed SweetAlert2 — matches the site's black/white theme with a clean white
// button. Shared by every page so confirms and alerts look the same everywhere
// instead of the browser's native window.confirm / window.alert dialogs.
export const swal = Swal.mixin({
    background: "#0c0d0e",
    color: "#e5e7eb",
    buttonsStyling: false,
    showClass: { popup: "animate-in fade-in zoom-in-95 duration-200" },
    customClass: {
        popup: "rounded-3xl border border-white/10 shadow-2xl shadow-black/60",
        title: "text-white text-xl font-medium",
        htmlContainer: "text-gray-400 text-sm",
        actions: "gap-2",
        confirmButton: "btn-bubble text-sm px-6 py-2.5",
        cancelButton: "btn-bubble-soft text-sm px-6 py-2.5",
    },
});

type ConfirmOptions = {
    title: string;
    text?: string;
    confirmText?: string;
    cancelText?: string;
    /** Warning icon for destructive actions. */
    danger?: boolean;
};

/** Drop-in replacement for `window.confirm`: returns true if the user confirms. */
export async function swalConfirm(opts: ConfirmOptions | string): Promise<boolean> {
    const o = typeof opts === "string" ? { title: opts } : opts;
    const res = await swal.fire({
        title: o.title,
        text: o.text,
        icon: o.danger ? "warning" : "question",
        showCancelButton: true,
        confirmButtonText: o.confirmText ?? "ยืนยัน",
        cancelButtonText: o.cancelText ?? "ยกเลิก",
        customClass: o.danger
            ? {
                  popup: "rounded-3xl border border-white/10 shadow-2xl shadow-black/60",
                  title: "text-white text-xl font-medium",
                  htmlContainer: "text-gray-400 text-sm",
                  actions: "gap-2",
                  confirmButton: "btn-bubble text-sm px-6 py-2.5",
                  cancelButton: "btn-bubble-soft text-sm px-6 py-2.5",
              }
            : undefined,
    });
    return res.isConfirmed;
}

/** Drop-in replacement for `window.alert`. */
export async function swalAlert(title: string, text?: string, icon: "success" | "error" | "info" | "warning" = "info") {
    await swal.fire({ title, text, icon, confirmButtonText: "ตกลง" });
}
