'use client';
import { use, useEffect, useState } from 'react';
import Link from 'next/link';
import type { Law } from '@/types';
import { lawDate, statusLabel } from '@/libs/laws';
import styles from './page.module.css';
interface Results { summary: { pour: number; contre: number; abstentions: number; votants: number; nonVotants: number; sort: string } }
export default function LawDetail({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [law, setLaw] = useState<Law | null>(null);
  const [results, setResults] = useState<Results | null>(null);
  const [error, setError] = useState('');
  const [retry, setRetry] = useState(0);
  useEffect(() => {
    const controller = new AbortController();
    async function load() {
      setLaw(null); setResults(null); setError('');
      try {
        const response = await fetch(`/api/laws/${encodeURIComponent(id)}`, { signal: controller.signal });
        if (!response.ok) throw new Error(response.status === 404 ? 'Texte introuvable.' : 'Impossible de charger le texte.');
        const item: Law = await response.json();
        if (!controller.signal.aborted) setLaw(item);
        if (item.scrutin_id) {
          const votes = await fetch(`/api/laws/${id}/votes`, { signal: controller.signal });
          if (votes.ok && !controller.signal.aborted) setResults(await votes.json());
        }
      } catch (failure) { if (!controller.signal.aborted) setError(failure instanceof Error ? failure.message : 'Connexion impossible.'); }
    }
    void load(); return () => controller.abort();
  }, [id, retry]);
  return <main className={styles.container}>
    <Link href="/" className={styles.backLink}>← Retour aux lois</Link>
    {error && <p role="alert">{error} <button onClick={() => setRetry(value => value + 1)}>Réessayer</button></p>}
    {!law && !error && <p role="status">Chargement…</p>}
    {law && <article className={styles.lawArticle}>
      <header className={styles.lawHeader}>
        <div className={styles.lawMeta}><span>{law.category}</span><span>{statusLabel(law.status)}</span><span>{lawDate(law)}</span></div>
        <h1 className={styles.lawTitle}>{law.title}</h1>
        <p>{law.official_title}</p>
        {law.source_url && /^https?:\/\//.test(law.source_url) && <a href={law.source_url} target="_blank" rel="noopener noreferrer">Consulter la source officielle ↗</a>}
      </header>
      {law.description_source_url && law.description_source_url !== law.source_url && /^https?:\/\//.test(law.description_source_url) && <p><a href={law.description_source_url} target="_blank" rel="noopener noreferrer">Source de cette explication ↗</a></p>}
      <section className={styles.summaryBox}>
        <span className={styles.summaryEyebrow}>COMPRENDRE LE TEXTE</span>
        <h2>De quoi parle ce dossier&nbsp;?</h2>
        <p className={styles.detailsText}>{law.description}</p>
        <p className={styles.statusNote}>{({
          pending: 'Ce texte est encore en cours d’examen : son contenu peut changer avant un vote définitif.',
          adopted: 'Le vote à l’Assemblée nationale ne termine pas à lui seul le parcours de la loi.',
          rejected: 'Ce texte a été rejeté à l’Assemblée nationale.',
          promulgated: 'La loi est promulguée. La source officielle précise sa publication et ses modalités d’application.',
          withdrawn: 'Ce texte a été retiré de la procédure.',
        } as Record<string, string>)[law.status] ?? 'Vérifiez le statut et le texte officiel avant de tirer une conclusion.'}</p>
      </section>
      {results && <section><h2>Vote à l’Assemblée nationale</h2>
        <p>Résultat : {results.summary.sort}</p>
        <table><thead><tr><th>Pour</th><th>Contre</th><th>Abstentions</th><th>Votants</th><th>Sièges sans vote</th></tr></thead>
          <tbody><tr>{[results.summary.pour, results.summary.contre, results.summary.abstentions, results.summary.votants, results.summary.nonVotants].map((value, index) => <td key={index}>{value}</td>)}</tr></tbody></table>
      </section>}
    </article>}
  </main>;
}
