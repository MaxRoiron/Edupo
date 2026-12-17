import { backend } from './backend';
export async function GET(request: Request) {
  const parameters = new URL(request.url).searchParams;
  const allowed = new URLSearchParams();
  for (const key of ['group', 'q', 'limit', 'offset']) {
    const value = parameters.get(key);
    if (value !== null) allowed.set(key, value);
  }
  return backend(`/law?${allowed.toString()}`);
}
