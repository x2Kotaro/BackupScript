
export default function ProductIndexLoading() {
    return (
        <>
            <main className="pt-20 pb-20 min-h-screen text-white">
                <div className="container mx-auto px-4 py-12 relative z-10">
                    <div className="text-center mb-12">
                        <div className="h-10 w-64 mx-auto rounded-full bg-white/[0.06] animate-pulse mb-4" />
                        <div className="h-3 w-80 mx-auto rounded-full bg-white/[0.04] animate-pulse" />
                    </div>
                    <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-5 max-w-7xl mx-auto">
                        {Array.from({ length: 8 }).map((_, i) => (
                            <div key={i} className="rounded-2xl border border-white/[0.06] bg-white/[0.02] p-3">
                                <div className="aspect-[16/9] rounded-xl bg-white/[0.04] animate-pulse" />
                                <div className="px-1 pt-4 pb-1">
                                    <div className="h-6 w-3/4 rounded-full bg-white/[0.06] animate-pulse" />
                                    <div className="h-4 w-4/5 rounded-full bg-white/[0.04] animate-pulse mt-2.5" />
                                </div>
                            </div>
                        ))}
                    </div>
                </div>
            </main>
        </>
    )
}
