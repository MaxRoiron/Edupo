import { notFound } from 'next/navigation';
import { countries, isCountrySlug } from '../data';
import { CountryExperience } from '../CountryExperience';

export function generateStaticParams() {
  return [{ country: 'france' }, { country: 'etats-unis' }];
}

export async function generateMetadata({ params }: { params: Promise<{ country: string }> }) {
  const { country } = await params;
  if (!isCountrySlug(country)) return {};
  return { title: `${countries[country].name} · Atlas civique | Édupo`, description: countries[country].intro };
}

export default async function CountryPage({ params }: { params: Promise<{ country: string }> }) {
  const { country } = await params;
  if (!isCountrySlug(country)) notFound();
  return <CountryExperience country={countries[country]} />;
}
