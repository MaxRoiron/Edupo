import Link from "next/link";
import styles from './header.module.css';

export default function Header() {
  return (
    <header className={styles.header}>
      <div className={styles.container}>
        <Link href="/" className={styles.logo}>
          <span className={styles.logoBlue}>Édu</span>
          <span className={styles.logoRed}>po</span>
        </Link>
        <nav className={styles.nav}>
          <Link href="/" className={styles.navLink}>Les lois</Link>
          <Link href="/structure-politique" className={styles.navLink}>Structure politique</Link>
          <Link href="/compte" className={styles.authButton}>Mon compte</Link>
        </nav>
      </div>
    </header>
  );
}
