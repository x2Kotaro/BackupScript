
/**
 * Shown the instant a category link is clicked, while the server renders the
 * real page. Without it the browser sits on the previous route for the whole
 * database round trip, which reads as the click not registering.
 */
export default function CategoryLoading() {
    return (
        <>
            <main className="pt-20 pb-20 min-h-screen text-white relative">
                <div className="container mx-auto px-4 py-12 max-w-6xl relative z-10">
                    <div className="text-center mb-12">
                        <div className="h-9 w-56 mx-auto rounded-full bg-white/[0.06] animate-pulse mb-4" />
                        <div className="h-3 w-72 mx-auto rounded-full bg-white/[0.04] animate-pulse" />
                    </div>
                    <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-5">
                        {Array.from({ length: 8 }).map((_, i) => (
                            <div key={i} className="rounded-3xl border border-white/[0.06] bg-white/[0.02] overflow-hidden">
                                <div className="h-40 bg-white/[0.03] animate-pulse" />
                                <div className="p-5 space-y-3">
                                    <div className="h-4 w-3/4 rounded-full bg-white/[0.06] animate-pulse" />
                                    <div className="h-7 w-1/2 rounded-full bg-white/[0.06] animate-pulse" />
                                    <div className="h-8 w-full rounded-lg bg-white/[0.04] animate-pulse" />
                                </div>
                            </div>
                        ))}
                    </div>
                </div>
            </main>
        </>
    )
}
