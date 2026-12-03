# Ultimatum Game Experiment

Public static website for the 150-round Ultimatum Game research study. The web app supports demographics, asynchronous proposer offers and responder decisions, round summaries, a live dashboard, and Excel export.

## Important: configure the shared database before collecting responses

GitHub Pages is static hosting. Browser `localStorage` cannot share Player 1 offers or study results with participants on other devices. This version uses Supabase as its shared database. The site deliberately does not pretend to work cross-device until Supabase is configured.

1. Create a Supabase project at https://supabase.com/.
2. In the Supabase dashboard, open **SQL Editor**, paste and run [`supabase/setup.sql`](supabase/setup.sql).
3. Copy the project URL and the **anon/public** key from **Project Settings → API**. Never use or publish the `service_role` key.
4. In `index.html`, replace `YOUR_SUPABASE_PROJECT_URL` and `YOUR_SUPABASE_ANON_KEY` with those two values, then commit the change.
5. Enable GitHub Pages for this repository: **Settings → Pages → Deploy from a branch → `main` → `/(root)`**.
6. Open the published site and test with two separate browser sessions: Player 1 submits demographics and saves an offer; Player 2 opens the direct link, submits demographics, flips the card, and decides.

Player 1 can save an offer without waiting. The app creates a direct `?round=<id>` invite link to share with Player 2. A generic invite link also lets a respondent join the oldest compatible waiting round. At least age group or monthly income must differ for a match. The database limits the study to 150 rounds (300 participant slots); it does not verify that a person only participates once, so use an appropriate consent/participant control process if that matters to your study.

## Research data and privacy

The dashboard and workbook contain demographic data and are readable by anyone who can access the public site/database RPC. Do not collect names, emails, or other identifying information here. Before recruiting participants, provide your approved consent/privacy information and verify the data access model meets your institution's requirements. Public anon access is intentional for this demo/study workflow; it is not suitable for confidential research records.

## What the workbook contains

The Excel export includes submitted rounds only, the two participants' demographic answers, proposed and final earnings, and an allocation integrity check. Results are not fabricated or pre-populated. Incomplete rounds are marked `Waiting`; only completed rounds count toward completed-round KPIs.
