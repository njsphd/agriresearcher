# AgriResearcher

**Scientific Research Discovery Platform** — a production-quality Flutter Android application inspired by *Researcher: Discover & Discuss*.

*Created by N. Jagadeeshselvam*

![GitHub Downloads](https://img.shields.io/github/downloads/njsphd/agriresearcher/total?label=APK%20Downloads&color=0B6E5C)
![Latest Release](https://img.shields.io/github/v/release/njsphd/agriresearcher?color=1A936F)

## Features

- **Discover Feed**: Continuously updated **Latest**, **Recommended**, and **Trending** feeds powered by live **OpenAlex** and **Europe PMC** APIs with infinite scrolling, pull-to-refresh, skeleton loading, and hide-irrelevant controls.
- **Explore**: Browse 16 **Agricultural Sciences** and 10 **General Sciences** disciplines, plus featured journals and researchers. Follow topics, journals, and authors to personalize rankings.
- **Search**: Debounced multi-source search (OpenAlex, Europe PMC, PubMed, and direct DOI lookup via Crossref) with Open Access filter, year range, and sorting (Relevance, Newest, Citation count).
- **Publication Details**: Full metadata, Crossref enrichment (affiliations & references), copy DOI, share, publisher link (never bypasses paywalls), native Android **Open-Access PDF viewer** (`flutter_pdfview`), personal notes & tags, and related papers.
- **Saved Library**: Offline-first Hive storage for bookmarks, custom collections, reading history, saved search, and citation export in **APA, MLA, Chicago, Vancouver, BibTeX, and RIS**.
- **Alerts & Notifications**: Keyword, journal, and author alerts with daily/weekly frequency, live checking, and deduplicated notification inbox.
- **AI Research Assistant**: Grounded extractive analysis of each paper (summary, core findings, genes/QTLs, molecular markers, methodology, sample size, statistical methods, limitations, breeding applications, future directions) plus Q&A strictly anchored in the retrieved paper text.
- **Dark Mode & Accessibility**: Clean scientific teal Material 3 theme with light/dark mode toggle.

## Architecture

Clean Architecture with Repository Pattern + Riverpod 3 + Hive:

- `lib/core/` — constants, scientific taxonomy, theme, citation formatter, DOI/PMID deduplicator, OpenAlex abstract reconstructor, reusable widgets.
- `lib/domain/` — unified `Publication`, `UserProfile`, `SavedCollection`, `PaperAnnotation`, `ResearchAlert`, `PaperAnalysis` models and repository interfaces.
- `lib/data/` — `LocalStorageService` (Hive), `OpenAlexApi`, `EuropePmcApi`, `CrossrefApi`, `PubMedApi`, `FirebaseService`, and `PublicationRepositoryImpl`.
- `lib/providers/` — Riverpod 3 `Notifier` providers.
- `lib/features/` — `onboarding`, `auth`, `shell`, `discover`, `explore`, `search`, `paper_detail`, `ai_assistant`, `saved`, `alerts`, `profile`.
- `functions/` — Firebase Cloud Functions for scheduled OpenAlex sync, deduplication, and FCM alert dispatch.
- `firestore.rules` & `firestore.indexes.json` — Security rules covering all 11 collections (`users`, `publications`, `topics`, `journals`, `authors`, `bookmarks`, `collections`, `reading_history`, `alerts`, `notifications`, `user_preferences`).

## Firebase Setup (Optional Cloud Sync)

The app runs fully in **local-first live-API mode** out of the box (no fake data, live scientific APIs + offline Hive library). To enable cloud Auth (Google + Email), Firestore sync, and FCM push alerts:

1. Create a Firebase project.
2. Run:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
3. Set `DefaultFirebaseOptions.isConfigured = true` in `lib/firebase_options.dart`.
4. Deploy rules and functions:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes,functions
   ```

## Build & Run

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release
```

## API Attribution

- **OpenAlex** (`https://api.openalex.org/`)
- **Europe PMC** (`https://www.ebi.ac.uk/europepmc/webservices/rest/`)
- **Crossref** (`https://api.crossref.org/`)
- **PubMed / NCBI E-utilities** (`https://eutils.ncbi.nlm.nih.gov/entrez/eutils/`)
