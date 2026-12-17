'use client';

import Link from 'next/link';
import { memo } from 'react';
import { lawDate, statusLabel } from '@/libs/laws';
import { Law } from '@/types';
import styles from './LawCard.module.css';

interface LawCardProps {
    law: Law;
}

const LawCard = ({ law }: LawCardProps) => {
    return (
        <Link href={`/laws/${law.id}`} prefetch={false} className={styles.lawCard}>
            <div className="law-card-content">
                <div className={styles.lawCardHeader}>
                    <span className={styles.lawCategory}>{law.category}</span>
                    <span className="law-date">{lawDate(law)}</span>
                </div>
                <p>{statusLabel(law.status)}</p>
                <h3 className={styles.lawTitle}>{law.title}</h3>
                <p className={styles.lawSummary}>{law.description}</p>
                <div className={styles.lawCardFooter}>
                    <span className={styles.readMore}>Lire le détail →</span>
                </div>
            </div>
        </Link>
    );
};

export default memo(LawCard);
