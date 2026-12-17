import { backend } from '../../backend';
export async function GET(_: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  if (!/^\d+$/.test(id)) return Response.json({ detail: 'Identifiant invalide' }, { status: 400 });
  const response = await backend(`/law/${id}`);
  if (!response.ok) return response;
  const law = await response.json();
  if (!law.scrutin_id) return Response.json({ detail: 'Aucun scrutin disponible' }, { status: 404 });
  return backend(`/law/assembly_votes/${encodeURIComponent(law.scrutin_id)}`);
}
