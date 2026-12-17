'use client';

import Link from 'next/link';
import styles from './status.module.css';

export default function ErrorPage({ reset }: { error: Error; reset: () => void }) {
  return (
    <section className={styles.status} role="alert">
      <h1>Impossible d’afficher cette page</h1>
      <p>Vous pouvez réessayer ou revenir à la liste des lois.</p>
      <button type="button" onClick={reset}>Réessayer</button>
      <Link href="/">Voir les lois</Link>
    </section>
  );
}
