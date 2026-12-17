'use client';

import Link from 'next/link';
import { useActionState } from 'react';
import { authenticate } from './actions';
import styles from '../login/page.module.css';

export default function AuthForm({ register = false }: { register?: boolean }) {
  const mode = register ? 'register' : 'login';
  const [error, action, pending] = useActionState(authenticate.bind(null, mode), '');
  return <div className={styles.container}><section className={styles.card}>
    <h1 className={styles.title}>{register ? 'Créer un compte' : 'Connexion'}</h1>
    <p className={styles.subtitle}>Retrouvez votre compte Édupo sur le web et sur mobile.</p>
    <form action={action} className={styles.form}>
      {register && <label className={styles.inputGroup}>Nom d’utilisateur
        <input className={styles.input} name="username" autoComplete="username" required />
      </label>}
      <label className={styles.inputGroup}>Adresse e-mail
        <input className={styles.input} name="email" type="email" autoComplete="email" required />
      </label>
      <label className={styles.inputGroup}>Mot de passe
        <input className={styles.input} type="password" name="password" autoComplete={register ? 'new-password' : 'current-password'} minLength={register ? 8 : undefined} required />
      </label>
      {register && <label className={styles.inputGroup}>Confirmer le mot de passe
        <input className={styles.input} type="password" name="confirmPassword" autoComplete="new-password" required />
      </label>}
      {error && <p role="alert">{error}</p>}
      <button className={styles.submitButton} disabled={pending}>{pending ? 'Un instant…' : register ? 'S’inscrire' : 'Se connecter'}</button>
    </form>
    <div className={styles.footer}><Link className={styles.link} href={register ? '/login' : '/register'}>{register ? 'J’ai déjà un compte' : 'Créer un compte'}</Link></div>
  </section></div>;
}
