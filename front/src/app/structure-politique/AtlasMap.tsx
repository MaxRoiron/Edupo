'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import type { CountrySlug } from './data';
import styles from './atlas.module.css';

type Geography = {
  width: number;
  height: number;
  areas: { id: string; bounds: number[]; rings: number[][] }[];
  insets: { id: string; bounds: number[] }[];
};

type Profile = {
  id: string;
  name: string;
  capital: string;
  role: string;
  leader: string;
  assembly: string;
  structure: string;
  fact: string;
  source: string;
  verified: string;
};

async function loadMap(country: CountrySlug): Promise<[Geography, Profile[]]> {
  const [map, info] = country === 'france'
    ? await Promise.all([import('./atlas/fr-map.json'), import('./atlas/fr-info.json')])
    : await Promise.all([import('./atlas/us-map.json'), import('./atlas/us-info.json')]);
  return [map.default, info.default];
}

export function AtlasMap({ country }: { country: CountrySlug }) {
  return <Explorer key={country} country={country} />;
}

function Explorer({ country }: { country: CountrySlug }) {
  const france = country === 'france';
  const [data, setData] = useState<[Geography, Profile[]]>();
  const [failed, setFailed] = useState(false);
  const [id, setId] = useState('');
  const [hover, setHover] = useState('');
  const heading = useRef<HTMLHeadingElement>(null);

  useEffect(() => {
    if (heading.current && heading.current.getBoundingClientRect().bottom > window.innerHeight - 90) {
      heading.current.scrollIntoView({
        block: 'nearest',
        behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'instant' : 'smooth',
      });
    }
  }, [id]);

  useEffect(() => {
    let active = true;
    loadMap(country).then(result => {
      if (active) setData(result);
    }).catch(() => {
      if (active) setFailed(true);
    });
    return () => { active = false; };
  }, [country]);

  const areas = useMemo(() => {
    if (!data) return [];
    const [map, profiles] = data;
    return map.areas.map(({ id, bounds, rings }) => {
      const profile = profiles.find(item => item.id === id)!;
      const path = rings.map(ring => 'M' + ring.join(' ') + 'Z').join('');
      return { ...profile, bounds, path };
    });
  }, [data]);

  const options = useMemo(() => [...areas].sort((a, b) => a.name.localeCompare(b.name, 'fr')), [areas]);

  if (!data) return <div className={styles.mapLoading}>
    {failed ? 'Carte indisponible. Rechargez la page pour réessayer.' : 'Chargement de la carte…'}
  </div>;

  const { width, height, insets } = data[0];
  const selected = areas.find(area => area.id === id);
  const [x, y, w, h] = selected?.bounds ?? [0, 0, width, height];
  const zoom = selected ? .82 * Math.min(width / w, height / h) : 1;
  const transform = `translate(${width / 2 - (x + w / 2) * zoom}px, ${height / 2 - (y + h / 2) * zoom}px) scale(${zoom})`;
  const label = france ? 'Choisir une région' : 'Choisir un État';

  function choose(code: string) {
    setId(code);
    setHover('');
  }

  return <div className={styles.mapShell} data-atlas={country}
    onKeyDown={event => { if (event.key === 'Escape') choose(''); }}>
    <div className={styles.mapTools}>
      <select aria-label={label} value={id} onChange={event => choose(event.target.value)}>
        <option value="">{label}</option>
        {options.map(area => <option key={area.id} value={area.id}>{area.name}</option>)}
      </select>
      {selected
        ? <button type="button" onClick={() => choose('')}>Vue générale</button>
        : <span>{france ? '18 régions' : '50 États'}</span>}
    </div>
    <svg className={styles.mapCanvas} viewBox={`0 0 ${width} ${height}`}
      role="region" aria-label={france ? 'Régions de France' : 'États des États-Unis'}>
      <g className={styles.mapLayer} style={{ transform }} data-zoomed={!!selected}>
        <g className={styles.mapInsets} aria-hidden="true">
          {insets.map(({ id: code, bounds: [left, top, wide, tall] }) =>
            <g key={code} onClick={() => choose(code)}
                onMouseEnter={() => setHover(areas.find(area => area.id === code)?.name ?? '')}
                onMouseLeave={() => setHover('')}>
              <rect x={left} y={top} width={wide} height={tall} rx="16" />
              <text x={left + wide / 2} y={top + tall - 18} textAnchor="middle" dominantBaseline="middle">
                {areas.find(area => area.id === code)?.name}
              </text>
            </g>)}
        </g>
        {areas.map((area, index) =>
          <path key={area.id} data-area={area.id} d={area.path} fillRule="evenodd"
            role="button" aria-label={area.name} aria-pressed={area.id === id}
            tabIndex={area.id === (id || areas[0].id) ? 0 : -1}
            onMouseEnter={() => setHover(area.name)} onMouseLeave={() => setHover('')}
            onFocus={() => setHover(area.name)} onBlur={() => setHover('')}
            onClick={() => choose(id === area.id ? '' : area.id)}
            onKeyDown={event => {
              if (event.key === 'Enter' || event.key === ' ') {
                event.preventDefault();
                choose(id === area.id ? '' : area.id);
              } else if (['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'].includes(event.key)) {
                event.preventDefault();
                const step = ['ArrowLeft', 'ArrowUp'].includes(event.key) ? -1 : 1;
                const next = (index + step + areas.length) % areas.length;
                if (selected) choose(areas[next].id);
                event.currentTarget.ownerSVGElement?.querySelectorAll('path')[next].focus({ preventScroll: true });
              }
            }} />)}
      </g>
    </svg>
    <div className={styles.mapHint}>{hover || (selected ? 'Cliquez pour revenir à la carte' : 'Sélectionnez un territoire pour zoomer')}</div>
    <div aria-live="polite">
      {selected && <article key={id} className={styles.mapProfile}>
        <h3 ref={heading}>{selected.name}</h3>
        <dl>
          <dt>{france ? 'Chef-lieu' : 'Capitale'}</dt><dd>{selected.capital}</dd>
          <dt>{selected.role}</dt><dd>{selected.leader}</dd>
          <dt>Assemblée</dt><dd>{selected.assembly}</dd>
        </dl>
        <p>{selected.structure}</p>
        <p>{selected.fact}</p>
        <a href={selected.source} target="_blank" rel="noreferrer">Source officielle ↗</a>
        <small>Vérifié le {selected.verified.split('-').reverse().join('/')}</small>
      </article>}
    </div>
  </div>;
}
