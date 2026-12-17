import Link from 'next/link';
import styles from './status.module.css';

export default function NotFound() {
  return (
    <section className={styles.status}>
      <h1>Page introuvable</h1>
      <p>Ce lien est incomplet ou la page a été déplacée.</p>
      <Link href="/">Voir les lois</Link>
      <Link href="/structure-politique">Explorer les institutions</Link>
    </section>
  );
}
