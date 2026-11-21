
export default function ProductDetailLoading() {
    return (
        <>
            <main className="pt-20 pb-20 min-h-screen text-white">
                <div className="container mx-auto px-4 py-8 max-w-6xl relative z-10">
                    <div className="h-3 w-64 rounded-full bg-white/[0.05] animate-pulse mb-8" />

                    <div className="grid grid-cols-1 lg:grid-cols-2 gap-10">
                        <div className="aspect-square rounded-2xl bg-white/[0.04] border border-white/[0.06] animate-pulse" />

                        <div className="flex flex-col gap-6">
                            <div className="flex gap-2">
                                <div className="h-6 w-24 rounded-full bg-white/[0.05] animate-pulse" />
                                <div className="h-6 w-20 rounded-full bg-white/[0.05] animate-pulse" />
                            </div>
                            <div className="h-9 w-3/4 rounded-full bg-white/[0.06] animate-pulse" />
                            <div className="h-28 rounded-2xl bg-white/[0.03] border border-white/[0.06] animate-pulse" />
                            <div className="h-40 rounded-2xl bg-white/[0.03] border border-white/[0.06] animate-pulse" />
                            <div className="h-12 rounded-2xl bg-white/[0.06] animate-pulse" />
                        </div>
                    </div>
                </div>
            </main>
        </>
    )
}
