import Link from 'next/link';
import styles from '../atlas.module.css';

export const metadata = { title: 'Comparer France et États-Unis · Atlas civique | Édupo' };

const rows = [
  { subject: 'Forme de l’État', fr: 'État unitaire décentralisé', us: 'État fédéral : 50 États fédérés' },
  { subject: 'Exécutif', fr: 'Président + Premier ministre + Gouvernement', us: 'Président + administration fédérale' },
  { subject: 'Parlement', fr: 'Assemblée nationale + Sénat', us: 'Chambre des représentants + Sénat' },
  { subject: 'Présidentielle', fr: 'Vote direct à deux tours · mandat de 5 ans', us: 'Vote État par État puis collège électoral · mandat de 4 ans' },
  { subject: 'Contrôle du Gouvernement', fr: 'L’Assemblée peut renverser le Gouvernement', us: 'Le Congrès ne peut pas renverser l’administration par une motion de censure' },
  { subject: 'Loi et exécutif', fr: 'Le président promulgue la loi adoptée', us: 'Le président peut opposer un veto, surmontable sous conditions' },
];

export default function ComparePage() {
  return <div className={styles.atlas}><div className={styles.container}>
    <nav className={styles.breadcrumb}><Link href="/structure-politique">← Atlas civique</Link><span>/</span><span>Comparer</span></nav>
    <header className={styles.compareHero}><p className={styles.overline}>Deux pays, deux logiques</p><h1>Le même mot, <em>des pouvoirs différents.</em></h1><p>Président, Parlement, Sénat&nbsp;: les noms se ressemblent. Leur rôle et leur relation changent selon le système.</p></header>
    <div className={styles.compareTableWrap}><table className={styles.compareTable}><thead><tr><th scope="col">La question</th><th scope="col"><Link href="/structure-politique/france">France ↗</Link></th><th scope="col"><Link href="/structure-politique/etats-unis">États-Unis ↗</Link></th></tr></thead><tbody>{rows.map(row=><tr key={row.subject}><th scope="row">{row.subject}</th><td>{row.fr}</td><td>{row.us}</td></tr>)}</tbody></table></div>
    <div className={styles.compareMobile}>{rows.map(row=><section key={row.subject}><h2>{row.subject}</h2><div><span>France</span><p>{row.fr}</p></div><div><span>États-Unis</span><p>{row.us}</p></div></section>)}</div>
    <p className={styles.compareNote}>Cette synthèse simplifie les règles générales. Chaque pays connaît des procédures particulières et des exceptions&nbsp;; les pages détaillées renvoient aux sources officielles.</p>
    <div className={styles.compareBottom}><Link href="/structure-politique/france">Explorer la France ↗</Link><Link href="/structure-politique/etats-unis">Explorer les États-Unis ↗</Link></div>
  </div></div>;
}
