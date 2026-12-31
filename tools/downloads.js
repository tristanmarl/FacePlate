// Exact download counts of all apps on the signed-in Garmin developer account.
// Run it in the browser console on https://apps.garmin.com while signed in.
// It only reads. The interface is the store site's own, not a documented one.
await (async () => {
    const root = "/api/ciq-developerservices/developers";
    const get = async (path) => {
        const response = await fetch(root + path);
        if (!response.ok) {
            throw new Error("HTTP " + response.status + ", signed in?");
        }
        return response.json();
    };
    const { userId } = await get("");
    const apps = await get(`/${userId}/apps?locale=en_US`);
    const rows = await Promise.all(apps.map(async (app) => {
        const { appStatsModel: stats } = await get(`/${userId}/apps/${app.appId}?locale=en_US`);
        return {
            app: app.localizedAppName.split(":")[0],
            status: app.status + (app.betaApp ? " beta" : ""),
            downloads: stats?.downloadCount ?? "?",
            reviews: stats?.reviewCount ?? "?",
            rating: stats?.averageRating ?? "?",
        };
    }));
    rows.sort((a, b) => (Number(b.downloads) || 0) - (Number(a.downloads) || 0));
    console.table(rows);
    const total = rows.reduce((sum, row) => sum + (Number(row.downloads) || 0), 0);
    return rows.map((row) => Object.values(row).join(" | ")).join("\n") + "\ntotal " + total;
})()
