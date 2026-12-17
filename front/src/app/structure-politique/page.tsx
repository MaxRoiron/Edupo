import Link from 'next/link';
import { AtlasMap } from './AtlasMap';
import { countries } from './data';
import styles from './atlas.module.css';

export const metadata = {
  title: 'Atlas civique · Structure de la politique | Édupo',
  description: 'Explorez visuellement le fonctionnement politique de la France et des États-Unis.',
};

export default function StructurePolitiqueHome() {
  return (
    <div className={styles.atlas}>
      <div className={styles.container}>
        <div className={styles.kicker}><span className={styles.kickerDot} /> ÉDUPO / ATLAS CIVIQUE <span>01—02</span></div>
        <section className={styles.landingHero} aria-labelledby="atlas-title">
          <div>
            <p className={styles.overline}>La politique, mise à plat.</p>
            <h1 id="atlas-title" className={styles.displayTitle}>Qui décide <em>quoi&nbsp;?</em></h1>
          </div>
          <p className={styles.landingLead}>Un atlas vivant pour comprendre les institutions, suivre le parcours d’une loi et relier chaque décision à votre quotidien.</p>
        </section>

        <div className={styles.sectionLine}><span>Choisir un pays</span><span>Explorer les systèmes politiques ↘</span></div>
        <div className={styles.countryGrid}>
          {Object.values(countries).map((country, index) => (
            <article className={`${styles.countryCard} ${index === 1 ? styles.countryCardAlt : ''}`} key={country.slug}>
              <Link href={`/structure-politique/${country.slug}`} className={styles.countryCardTop}><span>0{index + 1} / {country.label}</span><span className={styles.arrowCircle} aria-hidden="true">↗</span></Link>
              <AtlasMap country={country.slug} />
              <Link href={`/structure-politique/${country.slug}`} className={styles.countryCardBottom}>
                <div><span className={styles.countryNumber}>{country.shortName}</span><h2>{country.name}</h2><p>{country.system}</p></div>
                <span className={styles.exploreLink}>Explorer le pays <span aria-hidden="true">→</span></span>
              </Link>
            </article>
          ))}
        </div>

        <div className={styles.landingFooter}>
          <div className={styles.editorialStamp}>LE POUVOIR<br />PREND FORME.</div>
          <p>Institutions, élections, territoire et lois&nbsp;: chaque page relie les acteurs entre eux, avec des sources officielles pour aller plus loin.</p>
          <Link className={styles.compareLink} href="/structure-politique/comparer">Comparer France et États-Unis <span aria-hidden="true">↗</span></Link>
        </div>
      </div>
    </div>
  );
}
