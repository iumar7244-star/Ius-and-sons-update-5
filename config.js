// ============================================================
// PASTE YOUR SUPABASE PROJECT DETAILS HERE
// Find them in: Supabase Dashboard -> Project Settings -> API
// SUPABASE_URL   = "Project URL"
// SUPABASE_ANON  = "anon public" key   (this key is safe to expose in client code)
// ============================================================
const SUPABASE_URL = "PASTE_YOUR_SUPABASE_URL_HERE";
const SUPABASE_ANON = "PASTE_YOUR_SUPABASE_ANON_KEY_HERE";

const supabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON);
