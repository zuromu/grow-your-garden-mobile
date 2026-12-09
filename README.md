# Grow Your Garden (Mobile) 🌱

[![Flutter checks](https://github.com/zuromu/grow-your-garden-mobile/actions/workflows/flutter.yml/badge.svg)](https://github.com/zuromu/grow-your-garden-mobile/actions/workflows/flutter.yml)

**Theme:** Sustainable Living - Urban Farming & Biodiversity

The Flutter app for our website [Grow Your Garden](https://william-jesiel-growyourgarden.pws.cs.ui.ac.id). It has the same six modules as the website and reads and saves everything through the website's REST API, so the app and the website always show the same gardens, events, plants and questions.

**Quick links:** [Figma](https://www.figma.com/design/Rgarm0NKaaezYTwWCWxCSb/?node-id=0-1) · [Website (PWS)](https://william-jesiel-growyourgarden.pws.cs.ui.ac.id) · [Website repo](https://github.com/WilliamJesUI/Group-1-KKI) · [Download the APK](https://github.com/zuromu/grow-your-garden-mobile/releases/latest) · [Promo videos](#promo-videos)

## Promo videos

We made two promo videos.

| Grow Your Garden promo | "In this town" (Roblox) |
|---|---|
| [![Grow Your Garden promo on YouTube](https://img.youtube.com/vi/kQ-4jORSWzw/hqdefault.jpg)](https://youtu.be/kQ-4jORSWzw) | [![In this town promo on Instagram](docs/promo/in-this-town.jpg)](https://www.instagram.com/p/Dgu20YNOqN_/) |
| [Watch on YouTube](https://youtu.be/kQ-4jORSWzw) | [Watch on Instagram](https://www.instagram.com/p/Dgu20YNOqN_/) or [download the MP4](https://github.com/zuromu/grow-your-garden-mobile/releases/download/v1.0.0/in-this-town.mp4) |

## Contents

1. [Application description](#1-application-description)
2. [Team members](#2-team-members)
3. [Modules and who does what](#3-modules-and-who-does-what)
4. [User roles](#4-user-roles)
5. [How the app is built](#5-how-the-app-is-built)
6. [Design and screenshots](#6-design-and-screenshots)
7. [The API the app talks to](#7-the-api-the-app-talks-to)
8. [Running it](#8-running-it)
9. [Tests, CI and releases](#9-tests-ci-and-releases)
10. [Git flow](#10-git-flow)
11. [Adding your module to the app](#11-adding-your-module-to-the-app)
12. [Credits](#12-credits)
13. [AI disclosure](#13-ai-disclosure)

## 1. Application Description

**Grow Your Garden** is an urban gardening app for people who want to start growing their own plants. You can learn about plants in the encyclopedia, share photos of your garden, join gardening events near you, ask other gardeners for help, and collect achievements as your garden grows.

**Why it matters:** it makes gardening easier to start for beginners and connects them with people nearby. That helps more people keep their surroundings green, grow some of their own food and look after local biodiversity.

## 2. Team Members

PBP Group 1, class KKI.

| Name | NPM | Module |
|---|---|---|
| Gavrila Sarah Kartika Suoth | 2506559071 | Profile and Authentication |
| Khalifah Gigan Albhero | 2506555224 | Encyclopedia / Plant Directory |
| William Jesiel | 2506637155 | Community Q&A Forum (and PWS deployment) |
| Veronika Chebotareva | 2606816515 | Garden Page |
| Ahmad Hoesin | 2506555400 | Plant Event |
| Meuthia Zahra Yanuci | 2506637060 | Achievement System |

## 3. Modules and Who Does What

Everyone keeps the module they built on the website. For the app, each person writes the Django REST Framework endpoints for their module in the website repo and the Flutter pages that use them. Every module has full CRUD and can filter its data by plant, using the shared plant list that the website loads from [Trefle](https://trefle.io/).

| Module | Member | What it does in the app | App status |
|---|---|---|---|
| **Profile and Authentication** | Sarah | Register, log in, log out, view and edit your profile, pick favorite plants | Register, log in, profile, edit profile with photo and banner, favorite plants, public profiles, settings and delete account work |
| **Achievement System** | Meuthia | See your badges, milestones and streaks, claim new ones, filter by plant | Coming |
| **Garden Page** | Veronika | Scroll the garden feed, filter by plant, plant of the week, upcoming events, daily tip | Feed, filters, plant of the week, posting, likes and comments work |
| **Plant Event** | Ahmad | Browse and search events, event details, RSVP, host, edit and delete your own events | Done |
| **Encyclopedia / Plant Directory** | Albhero | Browse and search plants and care guides, make your own plant collections | Browse, search, filters, plant details with care guide, related events and garden posts, collections work |
| **Community Q&A Forum** | William | Ask and answer gardening questions, vote, filter by plant | Questions, answers, voting, search and sorting work |

## 4. User Roles

- **Guest:** can open the app and browse. The app asks them to log in when they try to post, RSVP or host something.
- **Gardener (logged in user):** everything a guest can do, plus posting, hosting and joining events, asking and answering questions, claiming achievements and editing their own profile.
- **Moderator:** a gardener with Staff status on the website. They can also remove other people's posts, events and questions and approve badge claims.

## 5. How the App Is Built

**Stack:** Flutter 3 and Dart, [`provider`](https://pub.dev/packages/provider) for state, [`go_router`](https://pub.dev/packages/go_router) for navigation, [`http`](https://pub.dev/packages/http) for the API, [`json_serializable`](https://pub.dev/packages/json_serializable) for models and [`shared_preferences`](https://pub.dev/packages/shared_preferences) for the saved login and the offline cache.

```
lib/
  main.dart        starts the app and provides AuthProvider
  router/          go_router: the bottom tab bar and every route
  theme/           ONE shared theme: colors and fonts from the Figma kit
  providers/       state: AuthProvider (login token), EventsProvider (events list)
  screens/         one file per page
  widgets/         shared widgets: the tab bar shell, the event card, ...
  services/        talk to the REST API with the http package
  models/          JSON to Dart objects
assets/fonts/      DM Serif Display and Nunito Sans (free, SIL Open Font License)
docs/design/       the Figma screens for every module
```

**Navigation.** A bottom tab bar with Garden, Events, Plants, Community and You. It is a go_router `StatefulShellRoute`, so every tab keeps its own page history and page position when you switch tabs.

**Theme.** All colors and both fonts live in `lib/theme/app_theme.dart`. Use `AppColors` and `Theme.of(context)` in your pages instead of typing hex codes, so every module looks like one product.

**State and data flow.**

```
widget  ->  provider  ->  service  ->  REST endpoint (PWS)  ->  Django view  ->  database
```

- `AuthProvider` logs in with `POST /api/token/`, keeps the token and saves it with `shared_preferences`, so you stay logged in after closing the app.
- Services add `Authorization: Token <token>` to every request that needs a login.
- `EventsProvider` is the pattern to copy for a list page: it holds loading, data and error, the filter and the search, and ignores old slow answers.
- The app has no database of its own. Anything you do in the app shows up on the website, and the other way around.

**Nice touches you can already see in the app:**

- Search waits 300 ms after you stop typing before it calls the API.
- Offline: the events list shows the events it saved last time, with a note, when there is no connection.
- Phone and tablet layouts: one event card per row on phones, two from 600 px wide.
- RSVP changes the button right away and flips back with a message if the server says no.
- Hosting an event is a 3 step form (Basics, When, Details) that stays above the keyboard and checks every field before sending.
- Hosts pick the event's cover photo straight from their phone (JPG, PNG or WebP, up to 2 MB). It is saved on the website, so the website shows the same photo.
- Every finished page has real loading, empty and error states.

## 6. Design and Screenshots

The design was made in Figma first, then built in Flutter. It is a mobile version of the website's design system, with a bottom tab bar, soft white cards and pill buttons. The Figma file has over 200 mobile screens (including empty, loading, error and dark mode states) and a clickable prototype.

[Open the Figma file](https://www.figma.com/design/Rgarm0NKaaezYTwWCWxCSb/?node-id=0-1). The mobile screens are in the sections that start with "Mobile".

| Garden | Events | Plants |
|---|---|---|
| ![Garden design](docs/design/garden.png) | ![Events design](docs/design/events.png) | ![Plants design](docs/design/plants.png) |
| **Profile** | **Community** | **Achievements** |
| ![Profile design](docs/design/profile.png) | ![Community design](docs/design/community.png) | ![Achievements design](docs/design/achievements.png) |

Every screen in Figma also has its edge cases drawn: loading, empty, error, offline, logged out, form errors and long text.

**The real app** (screenshots from a phone sized window, live data from PWS):

| Garden | Events | Event details |
|---|---|---|
| ![Garden screen](docs/screenshots/garden.jpg) | ![Events screen](docs/screenshots/events.jpg) | ![Event details screen](docs/screenshots/event-detail.jpg) |
| **Plants** | **Plant details** | **Community** |
| ![Plants screen](docs/screenshots/plants.jpg) | ![Plant details screen](docs/screenshots/plant-detail.jpg) | ![Community screen](docs/screenshots/community.jpg) |

**Motion.** Pages fade forward when you open them, tabs cross fade, plant photos fly from the card into the details page, images fade in over a soft placeholder, lists show skeletons while loading and the like heart pops.

Fonts: DM Serif Display for titles and Nunito Sans for text. Main colors: green `#17653B`, soft green `#BEFFB8`, page `#EEF0EA`, ink `#17241B`.

## 7. The API the app talks to

The API lives in the website repo, [WilliamJesUI/Group-1-KKI](https://github.com/WilliamJesUI/Group-1-KKI), and runs on PWS. By default the app talks to the PWS website (see [Running it](#8-running-it) to change that).

| Module | Endpoints |
|---|---|
| Login token | `POST /api/token/` |
| Profile and Authentication | `POST /api/register/`, `POST /api/login/`, `POST /api/logout/`, `GET/PATCH/PUT/DELETE /api/profile/`, `GET /api/profile/<username>/` |
| Garden Page | `GET/POST /garden/api/posts/`, `GET/PUT/DELETE /garden/api/posts/<id>/`, `POST /garden/api/posts/<id>/like/`, `GET/POST /garden/api/posts/<id>/comments/`, `DELETE /garden/api/comments/<id>/`, `GET /garden/api/overview/` |
| Plant Event | `GET/POST /events/api/`, `GET/PUT/PATCH/DELETE /events/api/<id>/`, `POST /events/api/<id>/rsvp/`, `GET /events/api/plants/`. Create and edit also take a cover photo as `multipart/form-data` (`cover_upload`, `remove_cover`). |
| Community Q&A Forum | `/community/api/v1/questions/`, `/community/api/v1/answers/`, voting, `/community/api/v1/plants/` |
| Achievement System | coming |
| Encyclopedia | `GET /encyclopedia/api/v1/plants/`, `GET /encyclopedia/api/v1/plants/<slug>/`, `/encyclopedia/api/v1/collections/` |

- **Docs:** the API has automatic documentation (Swagger) at `/api/docs/` on the website.
- **Rate limiting:** anonymous clients get 1000 requests per hour and logged in users 5000. Over the limit the API answers `429`.
- **Errors:** a wrong request gets a plain error status (`400`, `401`, `403`, `404`) with a JSON body. Field errors look like `{"name": ["This field may not be blank."]}`, and the forms show them under the right field.
- **Login:** send the token as `Authorization: Token <token>`. Without it, the events API answers `401` for anything that changes data.

## 8. Running It

You need [Flutter](https://docs.flutter.dev/get-started/install) installed.

```bash
git clone https://github.com/zuromu/grow-your-garden-mobile.git
cd grow-your-garden-mobile
flutter pub get
flutter run
```

If `flutter run -d chrome` crashes, use the web server instead and open http://localhost:8080:

```bash
flutter run -d web-server --web-port 8080
```

**To test it like a phone:** open the app in Chrome or Edge, press `Cmd + Option + I` (`Ctrl + Shift + I` on Windows), then `Cmd + Shift + M` (`Ctrl + Shift + M`) and pick a phone. Pick a tablet to see the two column layout.

**Using a Django server on your own computer.** By default the app talks to the PWS website. To use your local Django server (see the website repo's README for how to start it) pass the address:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:8000
```

On the Android emulator use `http://10.0.2.2:8000` instead of `localhost`.

**Building the APK:**

```bash
flutter build apk --release
```

The file is `build/app/outputs/flutter-apk/app-release.apk`.

## 9. Tests, CI and Releases

```bash
flutter analyze
flutter test
```

- The tests cover the models, the services (with a fake server), the providers and the pages (loading, empty, error, forms, RSVP, offline, phone and tablet layouts).
- GitHub Actions runs `flutter analyze` and `flutter test` with coverage on every pull request and every push to `main`, and builds an APK you can download from the run (`.github/workflows/flutter.yml`).
- **Releases.** Pushing a tag like `v1.0.0` runs the checks again, builds the release APK and attaches it to a [GitHub Release](https://github.com/zuromu/grow-your-garden-mobile/releases) (`.github/workflows/release-apk.yml`). Tags with a dash, like `v1.0.0-rc1`, become pre-releases.
- **Bitrise.** `bitrise.yml` runs the same checks and builds the APK on Bitrise for every tag and push to `main`.
- **Signing.** The release APK is signed with our own key when the keystore secrets are set (`GYG_KEYSTORE_*` on GitHub, the Code signing tab on Bitrise). Without them it falls back to the debug key, so the build never breaks.
- Flutter is pinned to 3.47.9 in CI so the Android build tools match the project.
- Tests never use the real internet. They use `MockClient` from the `http` package and fake `shared_preferences`.

## 10. Git Flow

- Everyone works on their own branch (`feat/...`, `fix/...`, `docs/...`) and opens a pull request. Nobody commits straight to `main`.
- A teammate has to approve a pull request before it is merged.
- Commit messages start with `feat:`, `fix:`, `style:`, `refactor:`, `test:`, `docs:` or `chore:`, and each commit is one small change.
- Pull requests use the template in `.github/pull_request_template.md` and get an automatic AI code review (GitHub Copilot) next to the human review.
- Before opening a pull request, run `flutter analyze` and `flutter test`.

## 11. Adding Your Module to the App

The app shell, theme and login are already set up, so a new module only needs its own files:

1. **Model** in `lib/models/` (copy `event.dart`: a class with `fromJson`, and `json_serializable` to generate the code with `dart run build_runner build`).
2. **Service** in `lib/services/` (copy `event_service.dart`). Use `String.fromEnvironment('API_BASE_URL', ...)` for the address and pass `token` to add the login header.
3. **Provider** in `lib/providers/` if the page has a list, filter or search (copy `events_provider.dart`).
4. **Screens** in `lib/screens/` and shared widgets in `lib/widgets/`. Use `AppColors` and the theme text styles. Show a loading, an empty and an error state.
5. **Your tab.** In `lib/router/app_router.dart`, replace the `ComingSoonPage` in your tab's branch with your page. Plants is Albhero's tab, Community is William's and You is Sarah's and Meuthia's.
6. **Login.** Read the token with `context.read<AuthProvider>().token`. If it is `null`, ask the user to log in. Sarah's login screen calls `context.read<AuthProvider>().login(username, password)` and catches `ApiException` for the message.
7. **Tests** in `test/` next to your code. Copy `test/screens/event_page_test.dart`.

## 12. Credits

- **Fonts:** [DM Serif Display](https://fonts.google.com/specimen/DM+Serif+Display) and [Nunito Sans](https://fonts.google.com/specimen/Nunito+Sans), SIL Open Font License (the license files are in `assets/fonts/`).
- **Plant data:** [Trefle](https://trefle.io/), CC BY 4.0, loaded by the website.
- **Photos:** free photos from Pexels and Unsplash and photos from Wikimedia Commons, credited in the website repo's `docs/CREDITS.md`.
- **Packages:** Flutter, `provider`, `go_router`, `http`, `json_serializable` and `shared_preferences`, each under its own open source license.
- **"In this town" promo video:**
  - Filmed in Roblox Studio with free models from the Roblox Creator Store.
  - Music: "Sneaky Snitch", "Fluffing a Duck" and "Wholesome" by Kevin MacLeod ([incompetech.com](https://incompetech.com)), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  - The narrator voice is AI generated with ElevenLabs.

## 13. AI Disclosure

Each of us wrote our own note about how we used AI. The chat links are the shared chats where we kept them.

### Ahmad (Plant Event)

I used Claude (Claude Code in the desktop app) as my main assistant for the Plant Event module, the shared app setup (theme, navigation, CI, APK release and signing), the Figma mobile screens (through the Figma connector), testing, and the promo video.

**Prompt strategy:** I gave it fixed rules in a CLAUDE.md file. It had to explain things step by step, plan big changes first, never touch other members' modules without asking, and never commit secrets. Early on I typed most of the code myself from its explanations. Near the deadline I let it write and fix code directly and open pull requests. I reviewed each PR, ran the tests, and tested the app myself on my phone before merging. I also had it run a full test pass of every screen and audit the code for bugs.

**AI limitations and manual fixes:** it made real mistakes that I had to catch. It merged one PR while a check was still failing, and reset the wrong branch once; both were fixed right away. It introduced a bug that showed a red error screen on iPhone after closing a sheet, which we only found by testing on a real device. It also misread our API paths at first, and during the promo video render it overloaded my laptop until it ran out of memory. The promo video's Roblox scenes and edit were scripted with Claude, and the narrator voice is AI generated with ElevenLabs. No AI images are used in the app or in Figma.

Chat: https://claude.ai/code/cshk_01Wf5j8t68XmHzxmHaXXQrziARtWoExycMp6fpT7a45pvh

### Sarah (Ala) (Profile and Auth)

ChatGPT (OpenAI) was used as my AI assistance tool during the development of our Grow Your Garden mobile application. I used it to analyze the provided Figma designs and project repositories, identify the required auth-profile management features, and help plan the Flutter application development workflow. I used the AI-generated suggestions and guidance as references throughout the development process. However, all implementation decisions, code modifications, and final testing were reviewed and carried out while finishing the project.

Chat: https://chatgpt.com/share/6b19709f-4d04-83ec-b2ff-051ef7dd3520

### Meuthia (Achievements)

I used Google Gemini as my main assistant for the Achievements, Goals, and Milestones module, connecting it to the "You" profile screen (`profile_page.dart`), and building the Django JSON API endpoints to link the Flutter app with our existing backend.

**Prompt strategy:** I provided context from our existing files (models.py, views.py, urls.py, and shared theme files) along with screenshots of the Figma designs and local test runs so its suggestions matched our codebase. I asked it to explain errors and steps clearly, adapt to our team's shared AppColors and AppText styles, and help diagnose flutter analyze warnings and network errors. I applied the changes step by step, verified static analysis with flutter analyze, and tested the screens locally on Chrome against our Django server before pushing to the feat/achievements branch.

**AI limitations and manual fixes:** It made several mistakes that I had to catch and fix manually. Early on, it generated duplicate model definitions inside achievements_widgets.dart, causing ambiguous import errors that I had to clean up so everything imported from models/. It also used deprecated Flutter APIs like .withOpacity(), which I updated after checking flutter analyze. Most importantly, it initially assumed /achievements/api/v1/... endpoints and token auth structures that did not exist in our Django backend, causing 404 and connection failures (Couldn't load your achievements) until I inspected our urls.py and views.py and added matching JSON API views. Finally, it did not automatically wire up the navigation from the "You" tab, so I manually integrated the entry points into profile_page.dart and verified the flow on localhost. No AI-generated images or media assets are used in the app or in Figma.

### Veronika (Garden)

I used AI as a learning assistant and mentor while developing the Garden Page module for our Flutter mobile application. My main goal was to understand how Flutter works, how to connect it to our existing Django backend, and how to integrate my work into the team's project.

**Prompt strategy:** I asked AI for step-by-step explanations of Flutter project structure, widgets, responsive layouts, and navigation. I also used it to understand how Django REST Framework APIs communicate with Flutter through HTTP requests and JSON. Instead of only requesting finished code, I asked where each file should go, why certain changes were necessary, and how to test the application.

**Debugging and problem solving:** AI helped me investigate several technical issues, including Dart analysis errors, missing dependencies, CORS problems when connecting Flutter Web to Django, and Git merge conflicts. I used its explanations to understand error messages and learn how to troubleshoot similar problems independently.

**AI limitations and manual fixes:** AI sometimes suggested solutions based on outdated versions of our project. For example, it initially recommended replacing main.dart and widget_test.dart without considering the navigation, authentication, and tests already implemented by my teammates. I had to compare the suggestions with our updated repository, preserve the existing team functionality, and resolve conflicts manually. Some generated code also contained syntax errors, such as missing parentheses, which I identified through flutter analyze and corrected.

Through this process, I gained a better understanding of Flutter widgets, API integration, asynchronous data loading, Git branching and merging, and debugging. AI helped me learn and work through unfamiliar technical problems, but I still had to adapt the code, test the results, and make decisions based on our project's actual requirements.

### William (Community)

I asked Claude to help me write the code. Since it was a brand new Claude who have no idea about the Django website's backend I had to give it extra information and correct it when it makes false assumptions. My initial prompt was to tell it to do it step by step and only code when I told it to do so.

Chat: https://claude.ai/share/4b949a10-42d2-4848-9af3-41b587a8ac59

### Albhero (Encyclopedia)

I used ChatGPT as my main assistant to develop, test, and fix the flutter mobile application of the encyclopedia module.

**Prompt strategy:** During the development, the AI were given guides on how to complete the module from both tutorials, and sometimes commands stated explicitly in the prompts to improve the results. At the same time, errors were checked each time the AI gives a result and each time there is an error, the AI explains how it happens and how to fix them. This allows me to learn about flutter while simultaneously completing the project much more quickly.

**AI limitations and manual fixes:** The AI can make several mistakes if not supervised constantly. One of the errors it could make is sometimes implementing features that doesn't align with the original idea. One of the examples is that the Collection page doesn't scroll the way it is supposed to.
