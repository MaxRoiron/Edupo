import { test, expect } from '@playwright/test';

function deferred() {
    let resolve!: () => void;
    const promise = new Promise<void>((done) => {
        resolve = done;
    });
    return { promise, resolve };
}

function cards(offset = 0, label = 'logement', status = 'pending') {
    return Array.from({ length: 25 }, (_, index) => ({
        id: offset + index + 1,
        title: `Êtes-vous favorable au ${label} ${offset + index + 1} ?`,
        description: 'Résumé pédagogique de la mesure.',
        status,
        category: 'Logement',
        vote_date: null,
        published_at: null,
        scrutin_id: null,
        official_title: null,
        short_title: null,
        source_url: null,
        description_source_url: null,
        updated_at: '',
    }));
}

test('a partial import refreshes available cards and keeps the warning', async ({ page }) => {
    const collection = deferred();
    let refreshed = false;
    await page.route('**/api/laws**', async (route) => {
        const url = new URL(route.request().url());
        if (url.pathname.endsWith('/sync')) {
            await collection.promise;
            refreshed = true;
            return route.fulfill({ json: { status: 'partial', records: 1 } });
        }
        return route.fulfill({
            json: cards(0, refreshed ? 'logement actualisé' : 'logement initial'),
        });
    });
    try {
        await page.goto('/');
        await expect(page.locator('main h3').first()).toContainText('logement initial');
        collection.resolve();
        await expect(page.locator('main h3').first()).toContainText('logement actualisé');
        await expect(page.getByRole('status')).toContainText('Mise à jour incomplète');
    } finally {
        collection.resolve();
    }
});

test('first cards and search work before a slow collection finishes', async ({ page }) => {
    const collection = deferred();
    let collections = 0;
    await page.route('**/api/laws**', async (route) => {
        const url = new URL(route.request().url());
        if (url.pathname.endsWith('/sync')) {
            collections++;
            await collection.promise;
            return route.fulfill({ json: { status: 'cached' } });
        }
        return route.fulfill({ json: cards(0, url.searchParams.get('q') || 'logement') });
    });
    try {
        await page.goto('/');
        await expect(page.locator('main h3').first()).toHaveText(
            'Êtes-vous favorable au logement 1 ?'
        );
        expect(collections).toBe(1);
        await page.getByRole('button', { name: 'En cours d’examen', exact: true }).click();
        await expect(page.locator('main h3')).toHaveCount(25);
        await page.getByRole('searchbox').fill('étudiant');
        await expect(page.locator('main h3').first()).toHaveText(
            'Êtes-vous favorable au étudiant 1 ?'
        );
        expect(collections).toBe(1); // Search must not launch another collection.
    } finally {
        collection.resolve();
    }
});

test('background completion preserves pagination and browsing position', async ({ page }) => {
    const collection = deferred();
    const offsets: number[] = [];
    await page.route('**/api/laws**', async (route) => {
        const url = new URL(route.request().url());
        if (url.pathname.endsWith('/sync')) {
            await collection.promise;
            return route.fulfill({ json: { status: 'ok', updated: 1 } });
        }
        const offset = Number(url.searchParams.get('offset'));
        offsets.push(offset);
        return route.fulfill({ json: cards(offset) });
    });
    try {
        await page.goto('/');
        await expect(page.locator('main h3')).toHaveCount(25);
        await page.getByRole('button', { name: 'Charger la suite' }).click();
        await expect(page.locator('main h3')).toHaveCount(50);
        const position = await page.evaluate(() => window.scrollY);
        collection.resolve();
        await expect(page.getByRole('button', { name: /De nouvelles informations/ })).toBeVisible();
        await expect(page.locator('main h3')).toHaveCount(50);
        expect(offsets).toEqual([0, 25]);
        expect(await page.evaluate(() => window.scrollY)).toBe(position);
        // Cards outside the viewport can skip layout and painting.
        expect(
            await page
                .locator('main a[href^="/laws/"]')
                .first()
                .evaluate((element) => getComputedStyle(element).contentVisibility)
        ).toBe('auto');
    } finally {
        collection.resolve();
    }
});

test('a cached tab remains readable when revalidation is slow and then fails', async ({ page }) => {
    const revalidation = deferred();
    let pendingReads = 0;
    await page.route('**/api/laws**', async (route) => {
        const url = new URL(route.request().url());
        if (url.pathname.endsWith('/sync')) return route.fulfill({ json: { status: 'cached' } });
        if (url.searchParams.get('group') === 'pending' && ++pendingReads === 2) {
            await revalidation.promise;
            return route.fulfill({ status: 503, json: { detail: 'offline' } });
        }
        return route.fulfill({
            json: cards(0, url.searchParams.get('group') === 'pending' ? 'logement' : 'texte voté'),
        });
    });
    try {
        await page.goto('/');
        await expect(page.locator('main h3').first()).toContainText('logement');
        await page.getByRole('button', { name: 'Déjà votés', exact: true }).click();
        await expect(page.locator('main h3').first()).toContainText('texte voté');
        await page.getByRole('button', { name: 'En cours d’examen', exact: true }).click();
        await expect(page.locator('main h3').first()).toContainText('logement');
        revalidation.resolve();
        await expect(page.locator('main').getByRole('alert')).toContainText(
            'Connexion au serveur impossible'
        );
        await expect(page.locator('main h3')).toHaveCount(25);
    } finally {
        revalidation.resolve();
    }
});

test('a late response from an old search cannot replace current results', async ({ page }) => {
    const slow = deferred();
    const started = deferred();
    await page.route('**/api/laws**', async (route) => {
        const url = new URL(route.request().url());
        if (url.pathname.endsWith('/sync')) return route.fulfill({ json: { status: 'cached' } });
        const query = url.searchParams.get('q') || 'logement';
        if (query === 'ancien') {
            started.resolve();
            await slow.promise;
        }
        return route.fulfill({ json: cards(0, query) });
    });
    try {
        await page.goto('/');
        await expect(page.locator('main h3')).toHaveCount(25);
        await page.getByRole('searchbox').fill('ancien');
        await started.promise;
        await page.getByRole('searchbox').fill('nouveau');
        await expect(page.locator('main h3').first()).toContainText('nouveau');
        slow.resolve();
        await expect(page.locator('main h3').first()).toContainText('nouveau');
    } finally {
        slow.resolve();
    }
});
