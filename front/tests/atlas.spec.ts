import { test, expect } from '@playwright/test';

test('the civic atlas links both countries and explains the French law journey', async ({ page }) => {
  await page.goto('/structure-politique');
  await expect(page.getByRole('heading', { name: /Qui décide quoi/ })).toBeVisible();
  await page.getByRole('link', { name: /Explorer le pays/ }).first().click();
  await expect(page).toHaveURL(/\/structure-politique\/france$/);
  await page.getByRole('button', { name: /Débattre et voter/ }).click();
  await expect(page.getByRole('button', { name: /Débattre et voter/ })).toHaveAttribute('aria-pressed', 'true');
  await page.getByRole('button', { name: /Une commission l’étudie/ }).click();
  await expect(page.getByRole('heading', { name: 'Une commission l’étudie' })).toBeVisible();
  await page.getByRole('tab', { name: /Régions/ }).click();
  await expect(page.getByRole('tabpanel')).toContainText('Développement économique');
  const map = page.getByRole('img', { name: /Les régions de France/ });
  await map.scrollIntoViewIfNeeded();
  await expect(map).toBeVisible();
  await page.getByRole('button', { name: /Agrandir la carte/ }).click();
  await expect(page.getByRole('dialog')).toBeVisible();
  await page.getByRole('button', { name: 'Zoomer' }).click();
  await expect(page.getByRole('dialog').locator('output')).toHaveText('150 %');
  await page.keyboard.press('Escape');
  await expect(page.getByRole('dialog')).toBeHidden();
  expect(await map.evaluate((image: HTMLImageElement) => image.naturalWidth)).toBeGreaterThan(0);
});

test('the atlas fits a narrow screen and compares countries', async ({ page }) => {
  await page.goto('/structure-politique/comparer');
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(390);
  await page.getByRole('link', { name: /Explorer les États-Unis/ }).click();
  await expect(page).toHaveURL(/\/structure-politique\/etats-unis$/);
  await page.getByRole('tab', { name: /Villes/ }).click();
  await expect(page.getByRole('tabpanel')).toContainText('Denver');
  await expect(page.getByRole('img', { name: /Limites de la ville/ })).toBeVisible();
});

test('the France quiz gives feedback, reaches a result and restarts', async ({ page }) => {
  await page.goto('/structure-politique/france#quiz');
  for (let index = 0; index < 5; index++) {
    await page.getByRole('group', { name: /./ }).getByRole('button').first().click();
    await expect(page.getByRole('status')).toBeVisible();
    await expect(page.getByRole('link', { name: /Vérifier la réponse/ })).toHaveAttribute('href', /^https:/);
    await page.getByRole('button', { name: index === 4 ? /Voir mon résultat/ : /Question suivante/ }).click();
  }
  await expect(page.getByText('PARCOURS TERMINÉ')).toBeVisible();
  await page.getByRole('button', { name: /Recommencer le quiz/ }).click();
  await expect(page.getByText('QUESTION 01 / 05')).toBeVisible();
});
