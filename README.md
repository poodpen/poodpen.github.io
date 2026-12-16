# Pood Pen (พูดเป็น)

Thai microlearning app for Burmese-speaking store staff.

- `index.html`: the learner app (one account per employee code, one phone per account)
- `hr.html`: HR dashboard (sign in with an HR account listed in `hr_admins`)
- `config.js`: Supabase project URL and the **anon public** key only (protected by RLS; never put the service_role key here)
- `supabase/`: database setup scripts (run in order; `05-allowlist-and-tests.sql` adds the allowed-codes list and pre/post-test scores for HR)
- `sw.js` + `manifest.webmanifest` + `icons/`: install to home screen and open with a weak signal (audio is saved on the phone after first play)
- Interpreter review page: open `index.html?review` once on that phone, then Profile > ตั้งค่าเพิ่มเติม > หน้าตรวจภาษา
- Tip for HR: when sharing the link in LINE, add `?openExternalBrowser=1` so it opens in Chrome/Safari (the microphone does not work inside LINE)

Burmese text is a draft awaiting interpreter review.

Third-party assets: Fluent Emoji Flat (Microsoft, MIT), Anuphan and Noto Sans Myanmar fonts (OFL-1.1), SheetJS (Apache-2.0), JSZip (MIT/GPLv3 dual), AI voice files made with Google Gemini TTS (gemini-3.1-flash-tts-preview, voices Charon and Kore).
