import type { Law } from '@/types';

export const statusLabel = (status: string) => ({
  pending: 'En cours d’examen', adopted: 'Adopté à l’Assemblée',
  rejected: 'Rejeté à l’Assemblée', promulgated: 'Loi promulguée',
  withdrawn: 'Texte retiré',
}[status] ?? 'Statut à vérifier');

export function lawDate(law: Law): string {
  const value = law.vote_date ?? law.published_at;
  return value ? new Intl.DateTimeFormat('fr-FR', { dateStyle: 'long', timeZone: 'Europe/Paris' }).format(new Date(value))
    : law.status === 'pending' ? 'Date de vote non annoncée' : 'Date non disponible';
}
