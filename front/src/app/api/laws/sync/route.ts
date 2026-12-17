import { backend } from '../backend';
export async function POST() { return backend('/law/sync', 'POST'); }
