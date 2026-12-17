import styles from './status.module.css';

export default function Loading() {
  return <p className={styles.loading} role="status">Chargement en cours…</p>;
}
