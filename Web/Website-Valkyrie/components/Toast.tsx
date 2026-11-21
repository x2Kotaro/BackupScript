"use client";

import { createContext, useCallback, useContext, useMemo, useState, ReactNode } from "react";
import { AnimatePresence, motion } from "motion/react";
import { toastVariants } from "@/lib/motion";

type ToastType = "success" | "error" | "warning" | "info";

interface ConfirmAction {
  confirmText: string;
  cancelText: string;
  onConfirm: () => void | Promise<void>;
  onCancel?: () => void;
}

interface ToastItem {
  id: number;
  message: string;
  type: ToastType;
  duration?: number;
  confirm?: ConfirmAction;
}

interface PushToastOptions {
  duration?: number;
}

interface PushConfirmOptions {
  type?: ToastType;
  confirmText?: string;
  cancelText?: string;
  onCancel?: () => void;
}

interface ToastContextType {
  pushToast: (msg: string, type?: ToastType, options?: PushToastOptions) => void;
  pushConfirm: (
    msg: string,
    onConfirm: () => void | Promise<void>,
    options?: PushConfirmOptions
  ) => void;
}

const ToastContext = createContext<ToastContextType | null>(null);

export const useToast = () => {
  const context = useContext(ToastContext);
  if (!context) throw new Error("useToast must be used within a ToastProvider");
  return context;
};

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  // Memoized (they only use setToasts): consumers keep pushToast in effect deps,
  // and a new function on every toast re-ran those effects - a panel reloading
  // its saved data threw away unsaved edits each time a toast appeared.
  const removeToast = useCallback((id: number) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const pushToast = useCallback((
    message: string,
    type: ToastType = "info",
    options?: PushToastOptions
  ) => {
    const id = Date.now() + Math.floor(Math.random() * 10000);
    const duration = options?.duration ?? 4000;
    setToasts((prev) => [...prev, { id, message, type, duration }]);

    if (duration > 0) {
      setTimeout(() => {
        removeToast(id);
      }, duration);
    }
  }, [removeToast]);

  const pushConfirm = useCallback((
    message: string,
    onConfirm: () => void | Promise<void>,
    options?: PushConfirmOptions
  ) => {
    const id = Date.now() + Math.floor(Math.random() * 10000);
    setToasts((prev) => [
      ...prev,
      {
        id,
        message,
        type: options?.type ?? "warning",
        duration: 0,
        confirm: {
          onConfirm,
          onCancel: options?.onCancel,
          confirmText: options?.confirmText ?? "ยืนยัน",
          cancelText: options?.cancelText ?? "ยกเลิก",
        },
      },
    ]);
  }, []);

  const contextValue = useMemo(() => ({ pushToast, pushConfirm }), [pushToast, pushConfirm]);

  return (
    <ToastContext.Provider value={contextValue}>
      {children}

      {/* Toast Container */}
      <div className="fixed top-6 right-6 flex flex-col gap-4 z-[9999] pointer-events-none perspective-[1000px]">
        <AnimatePresence initial={false}>
        {toasts.map((toast) => {
          const config = {
            success: {
              bg: "bg-[#050505]/80",
              border: "border-[#39f320]/30",
              text: "text-white",
              accent: "#39f320",
              glow: "shadow-[0_0_30px_rgba(57,243,32,0.15)]",
              icon: (
                <path d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" />
              )
            },
            error: {
              bg: "bg-[#050505]/80",
              border: "border-red-500/30",
              text: "text-white",
              accent: "#ff4444",
              glow: "shadow-[0_0_30px_rgba(255,68,68,0.15)]",
              icon: (
                <path d="M10 14l2-2m0 0l2-2m-2 2l-2-2m2 2l2 2m7-2a9 9 0 11-18 0 9 9 0 0118 0z" />
              )
            },
            warning: {
              bg: "bg-[#050505]/80",
              border: "border-amber-500/30",
              text: "text-white",
              accent: "#fbbf24",
              glow: "shadow-[0_0_30px_rgba(251,191,36,0.15)]",
              icon: (
                <path d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
              )
            },
            info: {
              bg: "bg-[#050505]/80",
              border: "border-blue-500/30",
              text: "text-white",
              accent: "#3b82f6",
              glow: "shadow-[0_0_30px_rgba(59,130,246,0.15)]",
              icon: (
                <path d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
              )
            }
          }[toast.type];

          return (
            <motion.div
              key={toast.id}
              layout
              initial="hidden"
              animate="show"
              exit="exit"
              variants={toastVariants}
              className={`
                toast-item
                relative flex items-center gap-4 min-w-[320px] max-w-[450px]
                p-4 border rounded-2xl backdrop-blur-xl border-white/10
                pointer-events-auto overflow-hidden
                ${config.bg} ${config.border} ${config.glow}
              `}
            >
              <div className="flex-shrink-0 relative">
                <div
                  className="absolute inset-0 blur-md opacity-50"
                  style={{ backgroundColor: config.accent }}
                />
                <div
                  className="w-10 h-10 rounded-xl flex items-center justify-center relative border border-white/10"
                  style={{ backgroundColor: `${config.accent}20` }}
                >
                  <svg
                    className="w-6 h-6 outline-none"
                    fill="none"
                    stroke={config.accent}
                    strokeWidth={2}
                    viewBox="0 0 24 24"
                  >
                    {config.icon}
                  </svg>
                </div>
              </div>

              <div className="flex-1 pr-4">
                <div className="text-[14px] font-medium text-white tracking-wide uppercase opacity-50 mb-0.5">
                  {toast.type}
                </div>
                <div className="text-[15px] font-semibold text-white/90 leading-tight tracking-tight">
                  {toast.message}
                </div>
                {toast.confirm && (
                  <div className="mt-3 flex items-center gap-2">
                    <button
                      type="button"
                      className="btn-bubble-soft px-3.5 py-1.5 text-xs"
                      onClick={() => {
                        toast.confirm?.onCancel?.();
                        removeToast(toast.id);
                      }}
                    >
                      {toast.confirm.cancelText}
                    </button>
                    <button
                      type="button"
                      className="btn-bubble px-3.5 py-1.5 text-xs"
                      onClick={() => {
                        void Promise.resolve(toast.confirm?.onConfirm?.()).finally(() => {
                          removeToast(toast.id);
                        });
                      }}
                    >
                      {toast.confirm.confirmText}
                    </button>
                  </div>
                )}
              </div>

              {/* Progress Bar */}
              {!toast.confirm && (toast.duration ?? 0) > 0 && (
                <motion.div
                  className="absolute bottom-0 left-0 h-[3px] opacity-60"
                  style={{ backgroundColor: config.accent }}
                  initial={{ width: "100%" }}
                  animate={{ width: "0%" }}
                  transition={{ duration: (toast.duration ?? 0) / 1000, ease: "linear" }}
                />
              )}
            </motion.div>
          );
        })}
        </AnimatePresence>
      </div>

      {/* Enter/exit/progress are Framer Motion now (toastVariants in
          lib/motion.ts) — only the static shell styling is left here. */}
      <style dangerouslySetInnerHTML={{
        __html: `
        .perspective-1000 {
          perspective: 1000px;
        }

        .toast-item {
          box-shadow:
            0 10px 30px -10px rgba(0,0,0,0.5),
            inset 0 1px 1px 0 rgba(255,255,255,0.05);
        }
      `}} />
    </ToastContext.Provider>
  );
}
