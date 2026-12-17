export interface Law {
  id: number;
  title: string;
  official_title: string | null;
  short_title: string | null;
  description: string;
  vote_date: string | null;
  published_at: string | null;
  category: string | null;
  status: string;
  source_url: string | null;
  description_source_url: string | null;
  scrutin_id: string | null;
  updated_at: string;
}
