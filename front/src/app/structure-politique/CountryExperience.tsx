'use client';

import { useState, type KeyboardEvent } from 'react';
import Link from 'next/link';
import { TerritoryMap } from './TerritoryMap';
import type { Country } from './data';
import { AtlasMap } from './AtlasMap';
import { CivicQuiz } from './CivicQuiz';
import styles from './atlas.module.css';

export function CountryExperience({ country }: { country: Country }) {
  const [activeInstitution, setActiveInstitution] = useState(0);
  const [activeLawStep, setActiveLawStep] = useState(0);
  const [activeTerritory, setActiveTerritory] = useState(0);
  const institution = country.institutions[activeInstitution];
  const lawStep = country.lawSteps[activeLawStep];
  const territory = country.territories[activeTerritory];
  const isFrance = country.slug === 'france';
  const other = isFrance ? 'etats-unis' : 'france';
  function onTerritoryKeyDown(event: KeyboardEvent<HTMLButtonElement>, index: number) {
    let next = index;
    if (event.key === 'ArrowRight' || event.key === 'ArrowDown') next = (index + 1) % country.territories.length;
    else if (event.key === 'ArrowLeft' || event.key === 'ArrowUp') next = (index - 1 + country.territories.length) % country.territories.length;
    else if (event.key === 'Home') next = 0;
    else if (event.key === 'End') next = country.territories.length - 1;
    else return;
    event.preventDefault();
    setActiveTerritory(next);
    (event.currentTarget.parentElement?.querySelectorAll('button')[next] as HTMLButtonElement | undefined)?.focus();
  }

  return <div className={styles.atlas}><div className={styles.container}>
    <nav className={styles.breadcrumb} aria-label="Fil d’Ariane"><Link href="/structure-politique">← Atlas civique</Link><span>/</span><span>{country.name}</span></nav>

    <header className={styles.countryHero}>
      <div className={styles.countryHeroCopy}>
        <p className={styles.overline}>{country.label} <span className={styles.overlineSlash}>/</span> {country.constitution}</p>
        <h1>La politique {isFrance ? 'en' : 'aux'} <em>{country.name}.</em></h1>
        <p className={styles.countryIntro}>{country.intro}</p>
        <div className={styles.heroActions}><a href="#divisions" className={styles.primaryButton}>Comprendre le système <span aria-hidden="true">↘</span></a><Link href="/structure-politique/comparer" className={styles.textButton}>Comparer les pays ↗</Link></div>
      </div>
      <div className={styles.heroMap}><AtlasMap country={country.slug} /><div className={styles.heroMapBadge}><span>{country.shortName}</span><strong>{country.system}</strong></div></div>
    </header>

    <nav className={styles.pageNav} aria-label="Sections de cette page">
      <a href="#regime"><span>01</span> Type de régime</a>
      <a href="#divisions"><span>02</span> Division des pouvoirs</a>
      <a href="#elections"><span>03</span> Système électoral</a>
      <a href="#territoires"><span>04</span> Niveaux de décision</a>
      <a href="#loi"><span>05</span> Parcours d’une loi</a>
      <a href="#quiz"><span>06</span> Quiz</a>
    </nav>

    <section id="regime" className={styles.regimeSection} aria-labelledby="regime-title">
      <div className={styles.sectionHeading}><span className={styles.sectionIndex}>01 / LE CADRE</span><h2 id="regime-title">Type de <em>régime</em></h2></div>
      <div className={styles.regimeGrid}><div className={styles.regimeFeature}><span className={styles.featureSpark} aria-hidden="true">✳</span><p className={styles.regimeLabel}>L’idée essentielle</p><h3>{country.system}</h3><p>{isFrance ? 'La Constitution organise un pouvoir national commun. Les régions, départements et communes disposent de compétences propres transférées par la loi.' : 'La Constitution répartit les compétences entre le pouvoir fédéral et les États. Chaque État possède son propre gouvernement et ses propres règles dans ses domaines de compétence.'}</p></div><div className={styles.regimeAnswer}><span className={styles.answerTag}>Question fréquente ↗</span><h3>{country.question}</h3><p>{country.answer}</p><div className={styles.statRow}>{country.statistics.map(stat=><div key={stat.label}><strong>{stat.value}</strong><span>{stat.label}</span></div>)}</div></div></div>
    </section>

    <section id="divisions" className={styles.diagramSection} aria-labelledby="divisions-title">
      <div className={styles.sectionHeading}><span className={styles.sectionIndex}>02 / LES ACTEURS</span><h2 id="divisions-title">Division des <em>pouvoirs</em></h2><p>Sélectionnez un pouvoir pour voir ce qu’il fait et comment il agit.</p></div>
      <div className={styles.diagramLayout}>
        <div className={styles.institutionDiagram} aria-label="Les trois ensembles institutionnels">
          <div className={styles.diagramCenter}><span>{isFrance ? 'Ve' : 'US'}</span><small>{isFrance ? 'République' : 'Constitution'}</small></div>
          <div className={styles.diagramOrbit} aria-hidden="true" />
          {country.institutions.map((item, index)=><button key={item.id} type="button" onClick={()=>setActiveInstitution(index)} aria-pressed={activeInstitution===index} className={`${styles.diagramNode} ${styles[`node${index}`]} ${styles[item.accent]}`}><span>{item.eyebrow}</span><strong>{item.name}</strong><span className={styles.nodeArrow} aria-hidden="true">↗</span></button>)}
          <span className={styles.diagramAnnotation} aria-hidden="true">UN POUVOIR<br />PARTAGÉ</span>
        </div>
        <div className={styles.institutionDetail} key={institution.id}><span className={`${styles.detailBar} ${styles[institution.accent]}`} /><p className={styles.detailEyebrow}>{institution.eyebrow}</p><h3>{institution.name}</h3><p className={styles.detailSummary}>{institution.summary}</p><p>{institution.details}</p><div className={styles.detailExamples}><span>Concrètement</span>{institution.examples.map(example=><div key={example}><i aria-hidden="true">↗</i> {example}</div>)}</div></div>
      </div>
      <div className={styles.relationsStrip}><span className={styles.relationsLabel}>LES LIENS CLÉS</span>{country.relations.map(relation=><div key={`${relation.from}-${relation.to}`}><strong>{relation.from}</strong><span> {relation.label} → </span><strong>{relation.to}</strong></div>)}</div>
    </section>

    <section id="elections" className={styles.electionsSection} aria-labelledby="elections-title"><div className={styles.sectionHeading}><span className={styles.sectionIndex}>03 / LE VOTE</span><h2 id="elections-title">Système <em>électoral</em></h2><p>Le bulletin ne désigne pas toujours les mêmes responsables de la même façon.</p></div><div className={styles.electionGrid}>{country.elections.map((election,index)=><article className={styles.electionCard} key={election.name}><div className={styles.electionTop}><span>0{index+1}</span><span className={styles.electionRhythm}>{election.rhythm}</span></div><h3>{election.name}</h3><p>{election.detail}</p></article>)}</div><p className={styles.sectionFootnote}>{isFrance ? '* Le mandat des députés peut être interrompu par une dissolution de l’Assemblée nationale.' : 'Le président est choisi par le collège électoral : le vote populaire national ne suffit pas à lui seul à désigner le vainqueur.'}</p></section>

    <section id="territoires" className={styles.territoriesSection} aria-labelledby="territoires-title"><div className={styles.sectionHeading}><span className={styles.sectionIndex}>04 / LA CARTE</span><h2 id="territoires-title">Niveaux de <em>décision</em></h2><p>Une décision publique peut venir de plusieurs échelles. Les compétences se croisent parfois.</p></div><div className={styles.territoryLayout}><div className={styles.territoryList} role="tablist" aria-label="Choisir un niveau de décision">{country.territories.map((item,index)=><button key={item.name} type="button" role="tab" id={`level-tab-${index}`} aria-selected={activeTerritory===index} aria-controls="territory-panel" tabIndex={activeTerritory===index?0:-1} onKeyDown={event=>onTerritoryKeyDown(event,index)} onClick={()=>setActiveTerritory(index)}><span>0{index+1}</span><strong>{item.name}</strong><span aria-hidden="true">↗</span></button>)}</div><div className={styles.territoryPanel} role="tabpanel" id="territory-panel" aria-labelledby={`level-tab-${activeTerritory}`}><div className={styles.territoryVisual}><TerritoryMap france={isFrance} level={activeTerritory} /></div><div className={styles.territoryPanelText}><span className={styles.answerTag}>Échelle 0{activeTerritory+1}</span><h3>{territory.name}</h3><p>{territory.role}</p><div><span>Exemples</span><strong>{territory.examples}</strong></div>{territory.source && <a href={territory.source} target="_blank" rel="noreferrer">Voir la source officielle ↗</a>}</div></div></div><p className={styles.sectionFootnote}>{isFrance ? 'Les collectivités territoriales ne forment pas une chaîne de commandement entre elles. L’outre-mer comprend aussi des statuts particuliers. Les cartes détaillées prennent la Bretagne et les environs de Rennes comme exemples.' : 'Les pouvoirs locaux dépendent du droit de chaque État. La carte locale montre les comtés du Colorado. Les territoires américains ne figurent pas sur ces planches.'}</p></section>

    <section id="loi" className={styles.lawSection} aria-labelledby="loi-title"><div className={styles.sectionHeading}><span className={styles.sectionIndex}>05 / LE PARCOURS</span><h2 id="loi-title">Comment naît <em>une loi&nbsp;?</em></h2><p>Avancez étape par étape, de l’idée à la règle publiée.</p></div><div className={styles.lawJourney}><div className={styles.lawSteps} aria-label="Étapes du parcours d’une loi">{country.lawSteps.map((step,index)=><button key={step.title} type="button" onClick={()=>setActiveLawStep(index)} aria-current={activeLawStep===index?'step':undefined} className={activeLawStep===index?styles.activeLawStep:''}><span className={styles.stepNumber}>{String(index+1).padStart(2,'0')}</span><span>{step.title}</span><span className={styles.stepArrow} aria-hidden="true">→</span></button>)}</div><div className={styles.lawDetail} key={activeLawStep}><span className={styles.lawDetailCount}>ÉTAPE {String(activeLawStep+1).padStart(2,'0')} / {String(country.lawSteps.length).padStart(2,'0')}</span><div className={styles.lawProgress} aria-hidden="true"><span style={{transform:`scaleX(${(activeLawStep+1)/country.lawSteps.length})`}} /></div><h3>{lawStep.title}</h3><p>{lawStep.explanation}</p>{lawStep.aside&&<div className={styles.lawAside}><span>À savoir</span><p>{lawStep.aside}</p></div>}<div className={styles.lawControls}><button type="button" onClick={()=>setActiveLawStep(Math.max(0,activeLawStep-1))} disabled={activeLawStep===0}>← Précédent</button><button type="button" onClick={()=>setActiveLawStep(Math.min(country.lawSteps.length-1,activeLawStep+1))} disabled={activeLawStep===country.lawSteps.length-1}>Suivant →</button></div></div></div></section>

    <CivicQuiz countryName={country.name} questions={country.quiz} />

    <section className={styles.sourcesSection} aria-labelledby="sources-title"><div><span className={styles.sectionIndex}>POUR ALLER PLUS LOIN</span><h2 id="sources-title">Les sources, <em>sans filtre.</em></h2><p>Ce guide explique les règles générales. Sources vérifiées le 10 novembre 2026. Pour vérifier un point ou explorer une exception, consultez directement les institutions.</p></div><ul>{country.sources.map(source=><li key={source.url}><a href={source.url} target="_blank" rel="noreferrer"><span>{source.label}</span><span aria-hidden="true">↗</span></a></li>)}</ul></section>
    <footer className={styles.atlasFooter}><div><span className={styles.footerMark}>É.</span><p>Comprendre le pouvoir,<br />c’est déjà pouvoir agir.</p></div><div><Link href={`/structure-politique/${other}`}>Découvrir {isFrance ? 'les États-Unis' : 'la France'} ↗</Link><Link href="/structure-politique/comparer">Comparer les systèmes ↗</Link><Link href="/structure-politique">Retour à l’atlas ↑</Link></div></footer>
  </div></div>;
}
