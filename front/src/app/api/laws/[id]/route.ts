import { backend } from '../backend';
export async function GET(_: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  if (!/^\d+$/.test(id)) return Response.json({ detail: 'Identifiant invalide' }, { status: 400 });
  return backend(`/law/${id}`);
}
