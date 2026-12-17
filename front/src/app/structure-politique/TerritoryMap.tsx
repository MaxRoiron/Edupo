'use client';
import { AtlasMap } from './AtlasMap';
import Image from 'next/image';
import { useRef, useState } from 'react';
import styles from './atlas.module.css';

const plates = {
  fr: [
    ['fr-deps', 'Les quatre départements de Bretagne autour de Rennes'],
    ['fr-local', 'Les limites des communes autour de Rennes'],
  ],
  us: [
    ['us-local', 'Exemple local aux États-Unis, les comtés du Colorado autour de Denver'],
    ['us-city', 'Limites de la ville et du comté de Denver'],
  ],
};

export function TerritoryMap({ france, level }: { france: boolean; level: number }) {
  if (level < 2) return <AtlasMap country={france ? 'france' : 'etats-unis'} />;
  const [file, alt] = plates[france ? 'fr' : 'us'][level - 2];
  return <LocalMap key={file} file={file} alt={alt} />;
}

function LocalMap({ file, alt }: { file: string; alt: string }) {
  const [zoom, setZoom] = useState(1);
  const dialog = useRef<HTMLDialogElement>(null);
  const src = '/maps/' + file + '.png';
  return <div className={styles.plateControl}>
    <button type="button" className={styles.expandPlate} onClick={() => dialog.current?.showModal()} aria-label={'Agrandir la carte. ' + alt}>
      <Image key={file} src={src} alt={alt} width={1100} height={740} sizes="(max-width: 600px) 92vw, 38vw" />
      <span>Agrandir ↗</span>
    </button>
    <dialog className={styles.mapDialog} ref={dialog} onClose={() => setZoom(1)} aria-label={alt}>
      <form method="dialog">
        <button type="button" aria-label="Réduire" disabled={zoom === 1} onClick={() => setZoom(zoom - 0.5)}>−</button>
        <output aria-label="Niveau de zoom">{zoom * 100} %</output>
        <button type="button" aria-label="Zoomer" disabled={zoom === 3} onClick={() => setZoom(zoom + 0.5)}>+</button>
        <button autoFocus>Fermer ×</button>
      </form>
      <div className={styles.mapViewport} tabIndex={0} role="region" aria-label="Carte défilable">
      <div style={{width: zoom * 100 + '%'}}>
      <Image src={src} alt={alt} width={1100} height={740} unoptimized />
      </div></div>
    </dialog>
  </div>;
}
