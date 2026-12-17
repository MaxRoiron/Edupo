import { cookies } from 'next/headers';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { logout } from './actions';
import styles from '../login/page.module.css';

export default async function Account() {
  const token = (await cookies()).get('edupo_session')?.value;
  if (!token) redirect('/login');
  const origin = process.env.API_BACKEND_URL ?? 'http://127.0.0.1:8000';
  const account = await fetch(origin + '/me', {
    cache: 'no-store', redirect: 'error', headers: { Authorization: 'Bearer ' + token },
    signal: AbortSignal.timeout(10000),
  }).catch(() => null);
  if (account?.status === 401 || account?.status === 403) redirect('/login');
  const profile = account?.ok ? await account.json() : null;

  return <div className={styles.container}><section className={styles.card}>
    <h1 className={styles.title}>Mon compte</h1>
    {profile ? <dl><dt>Nom d’utilisateur</dt><dd>{profile.username}</dd>
      <dt>Adresse e-mail</dt><dd>{profile.email}</dd></dl> :
      <p role="alert">Le profil est momentanément indisponible. <Link href="/compte">Réessayer</Link></p>}
    <form action={logout}><button className={styles.submitButton}>Se déconnecter</button></form>
  </section></div>;
}
