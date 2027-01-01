import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';
import { SUPABASE_URL, SUPABASE_ANON_KEY } from './config.js';
if (SUPABASE_URL.startsWith('COLE_') || SUPABASE_ANON_KEY.startsWith('COLE_')) console.warn('Configure js/config.js com as credenciais públicas do Supabase.');
export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
