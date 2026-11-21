"use client";

import React, { useState } from 'react';
import { useSession } from 'next-auth/react';
import { useToast } from '@/components/Toast';
import { Shield, Loader2 } from 'lucide-react';
import { Navbar } from '@/components/navbar';
import { MovingGlow } from '@/components/motion/moving-glow';
import { RiseIn } from '@/components/motion';

export default function TwoFactorVerification() {
    const [code, setCode] = useState('');
    const [isLoading, setIsLoading] = useState(false);
    const { update } = useSession();
    const { pushToast } = useToast();

    const handleVerify = async (e: React.FormEvent) => {
        e.preventDefault();
        if (code.length < 6) {
            pushToast('กรุณากรอกรหัส 6 หลัก', 'error');
            return;
        }

        setIsLoading(true);
        try {
            const res = await fetch('/api/admin/2fa/verify', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ code })
            });

            if (res.ok) {
                pushToast('ยืนยันตัวตนสำเร็จ!', 'success');
                await update({ twoFactorVerified: true });
                window.location.reload();
            } else {
                const data = await res.json();
                pushToast(data.error || 'รหัสไม่ถูกต้อง', 'error');
            }
        } catch (error) {
            pushToast('เกิดข้อผิดพลาดในการเชื่อมต่อ', 'error');
        } finally {
            setIsLoading(false);
        }
    };

    return (
        <div className="backoffice min-h-screen text-white relative overflow-x-hidden">
            <MovingGlow />
            <Navbar />

            <main className="relative z-10 flex items-center justify-center" style={{ minHeight: 'calc(100vh - 64px)', marginTop: '64px' }}>
                <RiseIn className="w-full max-w-md bg-[#090a0d] border border-[#21222c] rounded-2xl p-8 shadow-2xl relative overflow-hidden mx-4">
                    <div className="absolute top-0 right-0 p-12 bg-[var(--bo-tone-faint-bg)] rounded-full blur-3xl -translate-y-1/2 translate-x-1/2 pointer-events-none" />

                    <div className="flex flex-col items-center mb-8 relative z-10">
                        <div className="w-16 h-16 rounded-2xl bg-[var(--bo-tone-soft-bg)] flex items-center justify-center mb-4 border border-[var(--bo-tone-soft-border)]">
                            <Shield className="w-8 h-8 text-[var(--bo-accent)]" />
                        </div>
                        <h2 className="text-2xl font-semibold text-white tracking-tight">ยืนยันตัวตน 2FA</h2>
                        <p className="text-[#a1a1aa] text-center mt-2 text-sm">
                            กรอกรหัส 6 หลักจาก Google Authenticator เพื่อเข้าสู่ระบบ
                        </p>
                    </div>

                    <form onSubmit={handleVerify} className="relative z-10">
                        <div className="mb-6">
                            <label className="block text-sm font-semibold text-[#e4e4e7] mb-2">
                                รหัสยืนยัน 6 หลัก
                            </label>
                            <input
                                type="text"
                                value={code}
                                onChange={(e) => setCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
                                className="w-full bg-[#111214] border border-[#27272a] rounded-xl px-4 py-3 text-white text-center text-2xl tracking-widest focus:outline-none focus:border-[var(--bo-focus-border)] transition-colors"
                                placeholder="000000"
                                autoComplete="off"
                                autoFocus
                            />
                        </div>

                        <button
                            type="submit"
                            disabled={isLoading || code.length < 6}
                            className="btn-bubble btn-bubble-block w-full py-3 px-4 text-sm flex items-center justify-center gap-2"
                        >
                            {isLoading ? <Loader2 className="w-5 h-5 animate-spin" /> : 'ยืนยัน'}
                        </button>
                    </form>
                </RiseIn>
            </main>
        </div>
    );
}