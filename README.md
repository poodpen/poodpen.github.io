# Pood Pen (พูดเป็น)

Thai microlearning app for Burmese-speaking store staff.

- `index.html`: the learner app (one account per employee code, one phone per account)
- `hr.html`: HR dashboard (sign in with an HR account listed in `hr_admins`)
- `config.js`: Supabase project URL and the **anon public** key only (protected by RLS; never put the service_role key here)
- `supabase/`: database setup scripts

Burmese text is a draft awaiting interpreter review.

Third-party assets: Fluent Emoji Flat (Microsoft, MIT), Anuphan and Noto Sans Myanmar fonts (OFL-1.1), SheetJS (Apache-2.0), JSZip (MIT/GPLv3 dual), AI voice files made with Google Gemini TTS (gemini-3.1-flash-tts-preview, voices Charon and Kore).
