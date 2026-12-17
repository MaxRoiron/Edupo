'use server';

import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';

const origin = process.env.API_BACKEND_URL ?? 'http://127.0.0.1:8000';

export async function authenticate(mode: 'login' | 'register', _previous: string, form: FormData) {
  if (mode !== 'register' && mode !== 'login') return 'Opération inconnue.';
  const email = String(form.get('email') ?? '').trim();
  const password = String(form.get('password') ?? '');
  const username = String(form.get('username') ?? '').trim();
  if (!email || !password) return 'Renseignez votre adresse e-mail et votre mot de passe.';
  if (mode === 'register') {
    if (!username) return 'Choisissez un nom d’utilisateur.';
    if (password !== form.get('confirmPassword')) return 'Les mots de passe sont différents.';
    if (password.length < 8) return 'Choisissez un mot de passe d’au moins huit caractères.';
  }

  let token: string;
  try {
    const result = await fetch(origin + '/' + mode, {
      method: 'POST', cache: 'no-store', redirect: 'error',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(mode === 'register' ? { email, password, username } : { email, password }),
      signal: AbortSignal.timeout(12000),
    });
    if (result.status === 401) return 'Adresse e-mail ou mot de passe incorrect.';
    if (result.status === 409) return 'Un compte utilise déjà cette adresse e-mail.';
    if (!result.ok) return 'Impossible de terminer la demande. Réessayez dans un instant.';
    token = (await result.json()).access_token;
    if (typeof token !== 'string' || !token) return 'Session indisponible. Réessayez.';
  } catch {
    return 'Le serveur est indisponible. Réessayez dans un instant.';
  }

  (await cookies()).set('edupo_session', token, {
    httpOnly: true, secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax', path: '/',
  });
  redirect('/compte');
}

export async function logout() {
  (await cookies()).delete('edupo_session');
  redirect('/login');
}
