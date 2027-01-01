import { supabase } from './supabase.js';
export async function currentProfile(){const {data:{user},error}=await supabase.auth.getUser();if(error||!user)return null;const {data}=await supabase.from('profiles').select('*').eq('id',user.id).maybeSingle();return data?{...data,email:user.email}:null;}
export async function requireProfile(){const p=await currentProfile();if(!p){location.href='login.html';return null;}return p;}
export async function signOut(){await supabase.auth.signOut();location.href='index.html';}
export function message(el,text,error=false){el.textContent=text;el.classList.remove('hidden','error');if(error)el.classList.add('error');}
