'use client';
import { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import LawCard from '@/components/LawCard';
import type { Law } from '@/types';
import styles from './page.module.css';

const firstPages = new Map<string, Law[]>();
function cachePage(key: string, items: Law[]) {
    firstPages.delete(key);
    firstPages.set(key, items);
    if (firstPages.size > 8) firstPages.delete(firstPages.keys().next().value!);
}

export default function Home() {
    const [laws, setLaws] = useState<Law[]>([]);
    const [group, setGroup] = useState('pending');
    const [search, setSearch] = useState('');
    const [query, setQuery] = useState('');
    const [offset, setOffset] = useState(0);
    const [refresh, setRefresh] = useState(0);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState('');
    const [warning, setWarning] = useState('');
    const [hasMore, setHasMore] = useState(false);
    const [snapshot, setSnapshot] = useState(0);
    const [updatesAvailable, setUpdatesAvailable] = useState(false);
    const currentOffset = useRef(offset);
    useEffect(() => {
        currentOffset.current = offset;
    }, [offset]);
    useEffect(() => {
        if (query === search) return;
        const timer = setTimeout(() => {
            setQuery(search);
            setOffset(0);
        }, 350);
        return () => clearTimeout(timer);
    }, [search, query]);

    // Collection never blocks the first database read, search or pagination.
    useEffect(() => {
        const controller = new AbortController();
        async function synchronize() {
            try {
                const response = await fetch('/api/laws/sync', {
                    method: 'POST',
                    signal: controller.signal,
                });
                const status = await response.json();
                if (controller.signal.aborted) return;
                const failed =
                    !response.ok ||
                    ['failed', 'partial', 'busy'].includes(status.status) ||
                    status.message;
                setWarning(
                    failed
                        ? 'Mise à jour incomplète : les dernières fiches enregistrées restent disponibles.'
                        : ''
                );
                if (
                    response.ok &&
                    ['ok', 'partial'].includes(status.status) &&
                    !status.not_modified
                ) {
                    if (currentOffset.current === 0 && window.scrollY < 320) {
                        setSnapshot((value) => value + 1);
                    } else {
                        setUpdatesAvailable(true);
                    }
                }
            } catch {
                if (!controller.signal.aborted)
                    setWarning('Mise à jour indisponible : consultation des fiches enregistrées.');
            }
        }
        void synchronize();
        return () => controller.abort();
    }, [refresh]);

    useEffect(() => {
        const controller = new AbortController();
        async function load() {
            setLoading(true);
            setError('');
            const key = JSON.stringify([group, query]);
            if (offset === 0) setLaws(firstPages.get(key) ?? []);
            try {
                const response = await fetch(
                    `/api/laws?${new URLSearchParams({ group, q: query, limit: '25', offset: String(offset) })}`,
                    { signal: controller.signal }
                );
                if (!response.ok) throw new Error('Impossible de charger les lois.');
                const items: Law[] = await response.json();
                if (!controller.signal.aborted) {
                    if (offset === 0) cachePage(key, items);
                    setLaws((previous) => {
                        if (offset === 0) return items;
                        const ids = new Set(previous.map((law) => law.id));
                        return [
                            ...previous,
                            ...items.filter((item) => {
                                if (ids.has(item.id)) return false;
                                ids.add(item.id);
                                return true;
                            }),
                        ];
                    });
                    setHasMore(items.length === 25);
                }
            } catch {
                if (!controller.signal.aborted)
                    setError('Connexion au serveur impossible. Réessayez.');
            } finally {
                if (!controller.signal.aborted) setLoading(false);
            }
        }
        void load();
        return () => controller.abort();
    }, [group, query, offset, refresh, snapshot]);

    function refreshFeed() {
        setUpdatesAvailable(false);
        setOffset(0);
        setRefresh((value) => value + 1);
    }
    function selectGroup(next: string) {
        if (next === group) return;
        setGroup(next);
        setOffset(0);
        setLaws(firstPages.get(JSON.stringify([next, query])) ?? []);
    }

    return (
        <main className={styles.container}>
            <header className={styles.hero}>
                <div className={styles.heroContent}>
                    <span className={styles.eyebrow}><span className={styles.spark} /> LE POUVOIR DE COMPRENDRE</span>
                    <h1 className={styles.title}>La politique,<br /><em>à portée de main.</em></h1>
                    <p className={styles.subtitle}>Les lois qui avancent, les décisions qui comptent et les institutions qui les façonnent. Enfin expliquées clairement.</p>
                    <Link href="/structure-politique" className={styles.heroAction}>Explorer les institutions <span aria-hidden="true">↗</span></Link>
                </div>
                <div className={styles.heroArtwork} aria-hidden="true">
                    <div className={styles.orbitOne} /><div className={styles.orbitTwo} />
                    <div className={styles.heroDisc}>QUI<br />DÉCIDE<br /><span>QUOI ?</span></div>
                    <div className={styles.heroTag}>UN ATLAS POUR TOUT COMPRENDRE ↗</div>
                </div>
            </header>
            <div className={styles.sectionIntro}>
                <span className={styles.sectionIndex}>01 / SUIVRE</span>
                <div><h2>Les lois en mouvement</h2><p>Suivez les textes et leurs votes à l’Assemblée nationale.</p></div>
            </div>
            <div className={styles.controls}>
                <button aria-pressed={group === 'pending'} onClick={() => selectGroup('pending')}>
                    En cours d’examen
                </button>
                <button aria-pressed={group === 'voted'} onClick={() => selectGroup('voted')}>
                    Déjà votés
                </button>
                <button disabled={loading} onClick={refreshFeed}>
                    Actualiser
                </button>
                <label>
                    Rechercher une loi{' '}
                    <input
                        type="search"
                        value={search}
                        onChange={(event) => setSearch(event.target.value)}
                    />
                </label>
            </div>
            {warning && !updatesAvailable && (
                <p role="status" className={styles.updateNotice}>
                    {warning}
                </p>
            )}
            {updatesAvailable && (
                <button className={styles.updateNotice} onClick={refreshFeed}>
                    {warning && <span>{warning} </span>}
                    De nouvelles informations sont disponibles. Actualiser
                </button>
            )}
            {error && (
                <p role="alert">
                    {error} <button onClick={refreshFeed}>Réessayer</button>
                </p>
            )}
            {loading && laws.length === 0 && <p role="status">Chargement des lois…</p>}
            {!loading && !error && laws.length === 0 && <p>Aucun texte trouvé.</p>}
            <section className={styles.lawsList} aria-busy={loading}>
                {laws.map((law) => (
                    <LawCard key={law.id} law={law} />
                ))}
            </section>
            {hasMore && (
                <button disabled={loading} onClick={() => setOffset((value) => value + 25)}>
                    {loading ? 'Chargement…' : 'Charger la suite'}
                </button>
            )}
        </main>
    );
}
