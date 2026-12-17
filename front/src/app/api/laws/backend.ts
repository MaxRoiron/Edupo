/** Keep the backend origin server-side; the browser always uses same-origin routes. */
export async function backend(path: string, method = 'GET') {
  try {
    const origin = process.env.API_BACKEND_URL ?? 'http://127.0.0.1:8000';
    const response = await fetch(`${origin}${path}`, {
      method, cache: 'no-store', signal: AbortSignal.timeout(method === 'POST' ? 180_000 : 20_000),
    });
    return Response.json(await response.json(), { status: response.status });
  } catch {
    return Response.json({ detail: 'Connexion au serveur impossible. Réessayez.' }, { status: 503 });
  }
}
