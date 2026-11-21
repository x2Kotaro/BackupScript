import React from 'react';
import { Wallet, TrendingUp, Zap, Shield, Clock, Mail, Calendar } from 'lucide-react';
import { useAdmin } from '../../context/admin-context';
import { useProfile } from './use-profile';

export function ProfileView() {
    const { session, t } = useAdmin();
    const profile = useProfile();
    const { activities, isLoadingActivities, userProfile, effectiveRole } = profile;

    return (
        <div className="max-w-6xl mx-auto space-y-8 animate-in fade-in slide-in-from-bottom-6 duration-700">
            <div className="flex flex-col md:flex-row items-center gap-8 bg-[var(--bg-surface)] p-8 rounded-2xl border border-[var(--border-color)] shadow-xl relative overflow-hidden group">
                <div className="absolute top-0 right-0 w-64 h-64 bg-[var(--text-primary)] opacity-[0.02] rounded-full blur-3xl -translate-y-1/2 translate-x-1/2"></div>
                <div className="relative group/avatar">
                    <div className="w-32 h-32 rounded-full bg-[var(--bg-background)] border-2 border-[var(--border-color)] flex items-center justify-center overflow-hidden shadow-inner group-hover:border-[var(--text-primary)] transition-colors duration-500">
                        {session?.user?.image ? (
                            <img src={session.user.image} alt="Profile" className="w-full h-full object-cover transition-transform duration-700 group-hover/avatar:scale-110" />
                        ) : (
                            <span className="text-4xl font-semibold text-[var(--text-primary)] uppercase">{session?.user?.name?.[0] || 'U'}</span>
                        )}
                    </div>
                    <div className="absolute -bottom-1 -right-1 bg-[var(--bo-accent)] text-[var(--bo-accent-contrast)] p-2 rounded-full border-4 border-[var(--bg-surface)] shadow-lg animate-pulse">
                        <Shield className="w-5 h-5" />
                    </div>
                </div>
                <div className="flex-1 text-center md:text-left">
                    <h1 className="text-4xl font-semibold text-[var(--text-primary)] tracking-tight mb-2 uppercase">{session?.user?.name || 'Unknown User'}</h1>
                    <div className="flex flex-wrap items-center justify-center md:justify-start gap-4">
                        <div className="flex items-center gap-2 text-[var(--text-secondary)] font-semibold">
                            <Mail className="w-4 h-4" />
                            <span>{session?.user?.email}</span>
                        </div>
                        <span className="px-3 py-1 rounded-full bg-[var(--bg-active)] border border-[var(--border-color)] text-[10px] font-semibold uppercase tracking-widest text-[var(--text-primary)]">{(t as any).profile.verified}</span>
                    </div>
                </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
                <div className="bg-[var(--bg-surface)] border border-[var(--border-color)] p-6 rounded-2xl shadow-sm hover:shadow-md transition-shadow relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-4">
                        <span className="text-[10px] font-semibold uppercase tracking-widest text-[var(--text-secondary)]">{(t as any).profile.stats.memberSince}</span>
                        <Calendar className="w-4 h-4 text-[var(--text-secondary)]" />
                    </div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] tracking-tight">
                        {userProfile ? new Date(userProfile.createdAt).toLocaleDateString([], { day: '2-digit', month: 'short', year: 'numeric' }) : '...'}
                    </div>
                    <div className="text-[10px] text-[var(--text-secondary)] mt-2 font-semibold uppercase tracking-tight">
                        Active for {Math.floor((new Date().getTime() - new Date(userProfile?.createdAt || new Date()).getTime()) / (1000 * 60 * 60 * 24))} {(t as any).profile.stats.activeDays}
                    </div>
                </div>
                <div className="bg-[var(--bg-surface)] border border-[var(--border-color)] p-6 rounded-2xl shadow-sm hover:shadow-md transition-shadow relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-4">
                        <span className="text-[10px] font-semibold uppercase tracking-widest text-[var(--text-secondary)]">{(t as any).profile.stats.balance}</span>
                        <Wallet className="w-4 h-4 text-[var(--text-secondary)]" />
                    </div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] tracking-tight">
                        ฿{userProfile?.balance?.toLocaleString() || '0.00'}
                    </div>
                    <div className="text-[10px] text-[var(--text-secondary)] mt-2 font-semibold uppercase tracking-tight">{(t as any).profile.stats.lifetime}: ฿{userProfile?.lifetimeDeposit?.toLocaleString() || '0'}</div>
                </div>
                <div className="bg-[var(--bg-surface)] border border-[var(--border-color)] p-6 rounded-2xl shadow-sm hover:shadow-md transition-shadow relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-4">
                        <span className="text-[10px] font-semibold uppercase tracking-widest text-[var(--text-secondary)]">{(t as any).profile.stats.orders}</span>
                        <TrendingUp className="w-4 h-4 text-[var(--text-secondary)]" />
                    </div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] tracking-tight">0 Purchases</div>
                    <div className="text-[10px] text-[var(--text-secondary)] mt-2 font-semibold uppercase tracking-tight">No orders yet</div>
                </div>
                <div className="bg-[var(--bg-surface)] border border-[var(--border-color)] p-6 rounded-2xl shadow-sm hover:shadow-md transition-shadow relative overflow-hidden group">
                    <div className="flex items-center justify-between mb-4">
                        <span className="text-[10px] font-semibold uppercase tracking-widest text-[var(--text-secondary)]">{(t as any).profile.stats.security}</span>
                        <Shield className="w-4 h-4 text-[var(--bo-accent)]" />
                    </div>
                    <div className="text-2xl font-semibold text-[var(--text-primary)] tracking-tight">
                        {(t as any).profile.stats.roles[effectiveRole]}
                    </div>
                    <div className="text-[10px] text-[var(--text-secondary)] mt-2 font-semibold uppercase tracking-tight">
                        {effectiveRole === 'owner' || effectiveRole === 'admin'
                            ? "Full System Access"
                            : effectiveRole === 'buyer'
                                ? "Verified Customer"
                                : "Standard Member"}
                    </div>
                </div>
            </div>

            <div className="space-y-8">
                <div className="bg-[var(--bg-surface)] border border-[var(--border-color)] rounded-2xl overflow-hidden shadow-sm">
                    <div className="px-6 py-4 border-b border-[var(--border-color)] bg-[var(--bg-background)]/30 flex items-center justify-between">
                        <h3 className="text-xs font-semibold uppercase tracking-widest text-[var(--text-secondary)] flex items-center gap-2">
                            <Clock className="w-4 h-4" />
                            {(t as any).profile.activity.title}
                        </h3>
                        <button className="text-[10px] font-semibold uppercase tracking-widest text-[var(--text-secondary)] hover:text-[var(--text-primary)] transition-colors cursor-pointer border-none bg-transparent">{(t as any).profile.activity.viewAll}</button>
                    </div>
                    <div className="divide-y divide-[var(--border-color)]/50">
                        {isLoadingActivities ? (
                            <div className="p-12 flex flex-col items-center justify-center gap-3">
                                <div className="w-6 h-6 border-2 border-[var(--text-secondary)] border-t-transparent rounded-full animate-spin"></div>
                                <p className="text-[10px] font-semibold uppercase tracking-widest text-[var(--text-secondary)]">Loading activities...</p>
                            </div>
                        ) : activities.length > 0 ? (
                            activities.map((act, i) => (
                                <div key={i} className="p-4 flex items-center gap-4 hover:bg-[var(--bg-active)]/30 transition-colors">
                                    <div className="p-2 rounded-lg bg-[var(--bg-background)] border border-[var(--border-color)] text-[var(--text-secondary)] flex items-center justify-center">
                                        {act.action === 'Login' ? (
                                            <img src="/images/design-mode/discord.svg" alt="Discord" className="w-4 h-4" />
                                        ) : (
                                            <Zap className="w-4 h-4" />
                                        )}
                                    </div>
                                    <div className="flex-1">
                                        <div className="text-sm font-semibold text-[var(--text-primary)]">{act.action}</div>
                                        <div className="text-[10px] text-[var(--text-secondary)] font-semibold">{act.details || (act.ip ? `IP: ${act.ip}` : 'No details')}</div>
                                    </div>
                                    <div className="text-[10px] font-semibold text-[var(--text-secondary)] uppercase tracking-tighter shrink-0">
                                        {new Date(act.timestamp).toLocaleString('th-TH', {
                                            day: '2-digit',
                                            month: 'short',
                                            year: 'numeric',
                                            hour: '2-digit',
                                            minute: '2-digit',
                                            second: '2-digit',
                                            hour12: false
                                        })}
                                    </div>
                                </div>
                            ))
                        ) : (
                            <div className="p-12 text-center">
                                <p className="text-[10px] font-semibold uppercase tracking-widest text-[var(--text-secondary)]">No recent activity</p>
                            </div>
                        )}
                    </div>
                </div>
            </div>
        </div>
    );
}
