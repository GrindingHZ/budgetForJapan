# Changelog

## [0.2.0](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.1.2...mobile-v0.2.0) (2026-12-03)


### ⚠ BREAKING CHANGES

* **auth:** sign in with email codes only
* rename the app from Saku to BoLui

### Features

* **design:** component library and design gallery ([745002b](https://github.com/GrindingHZ/budgetForJapan/commit/745002b92289d47f6667c228744d497733658b0a))
* **design:** green CDS-based tokens, Inter and Phosphor icons ([735860d](https://github.com/GrindingHZ/budgetForJapan/commit/735860d3e5f81b394ac06c2dabbb9a93a07fd7ff))
* **design:** green launch screen with the white BoLui mark ([983d509](https://github.com/GrindingHZ/budgetForJapan/commit/983d509724e490698490da84e918beb776c17eed))
* **insights:** add insights list and month screens ([05f0877](https://github.com/GrindingHZ/budgetForJapan/commit/05f087754704d925d832d57dd54761757db18b99))
* **mobile:** add 50/30/20 plan calculator, Plan screen and Home card ([3c50627](https://github.com/GrindingHZ/budgetForJapan/commit/3c50627e53df11329af20a0b19609f18e7f4f88d))
* **mobile:** add API client with auth, app headers, retries and error mapping ([8023184](https://github.com/GrindingHZ/budgetForJapan/commit/80231840dadcef24dd2322fc156ef6e524358921))
* **mobile:** add category settings, buckets, Works like links and My accounts ([89c4e03](https://github.com/GrindingHZ/budgetForJapan/commit/89c4e03d669efd1f8ca9e283b14c53233b0afe06))
* **mobile:** add Clerk and dev sign-in, consent, username and account settings ([c688500](https://github.com/GrindingHZ/budgetForJapan/commit/c6885006de5a131f3d49b413878b16275c6e5501))
* **mobile:** add Flutter app foundation, capture pipeline port and Check payments ([322da43](https://github.com/GrindingHZ/budgetForJapan/commit/322da4344f249ba29793416c28daf4373939b8fc))
* **mobile:** add notification settings, push routing and deep links ([a31dace](https://github.com/GrindingHZ/budgetForJapan/commit/a31dace5c13a1ddfff75515981cf3f0fed7917f0))
* **mobile:** add Saku adaptive launcher icon and splash per flavor ([834142c](https://github.com/GrindingHZ/budgetForJapan/commit/834142cf692837f4ff82e00eaa30f73aade8529a))
* **mobile:** add self-updater with SHA-256 and APK checks ([23919c7](https://github.com/GrindingHZ/budgetForJapan/commit/23919c7e1468f070607486a4867cfd190c8d3049))
* **mobile:** add suggestion engine with memory, crowd and AI lookups ([26f2ba6](https://github.com/GrindingHZ/budgetForJapan/commit/26f2ba6254c580c6d68d6c0598928f7c752a2b2e))
* **mobile:** group settings and hide developer options ([a45c91f](https://github.com/GrindingHZ/budgetForJapan/commit/a45c91fb91663af6ba70f94c43076def8fba1d3b))
* **mobile:** icons-only bottom navigation with filled selected icons ([ced844d](https://github.com/GrindingHZ/budgetForJapan/commit/ced844d93840bcd07ccd56a39e802d9bc5b1537a))
* **mobile:** reduce default categories and migrate local data to the new ids ([1676a57](https://github.com/GrindingHZ/budgetForJapan/commit/1676a573014660d1f95e5d2ebba0a80a4739ef3d))
* **mobile:** restyle Activity, payment detail and Add payment as CDS screens ([c614115](https://github.com/GrindingHZ/budgetForJapan/commit/c61411575828df546dfff8cee838faee276c031b))
* **mobile:** restyle categories, payment apps and notification log with list cells ([276b2b5](https://github.com/GrindingHZ/budgetForJapan/commit/276b2b568729c7689305b9499709a87cf597313e))
* **mobile:** restyle Check payments as a calm card stack ([435350f](https://github.com/GrindingHZ/budgetForJapan/commit/435350f784334f20dc22d0edfa836e8052f153af))
* **mobile:** restyle friends, add friend, my QR and the QR scanner ([34434e3](https://github.com/GrindingHZ/budgetForJapan/commit/34434e32ae8acd2a5150f2055345b0f9a0d855f1))
* **mobile:** restyle groups and leaderboard; create and join as flow screens ([cde6f42](https://github.com/GrindingHZ/budgetForJapan/commit/cde6f428075f1cb5e56037208e10ed2a98d3a33c))
* **mobile:** restyle Home with spending chart and Plan with buckets and categories ([2037dda](https://github.com/GrindingHZ/budgetForJapan/commit/2037ddaced33f8b488721a36f371a943a1e4d3af))
* **mobile:** restyle input sheets, notice banners and sign-in prompt with the component library ([37ac113](https://github.com/GrindingHZ/budgetForJapan/commit/37ac1138b7bbb5ec60389a46efe0bbda5c5fdadb))
* **mobile:** restyle Insights as list cells with a Home summary teaser ([6ba9389](https://github.com/GrindingHZ/budgetForJapan/commit/6ba93891f49ee24f47106f93d387f72caaff36a1))
* **mobile:** restyle Me, Settings, notifications, updates and sync as CDS list screens ([6bdcb40](https://github.com/GrindingHZ/budgetForJapan/commit/6bdcb40d474c0a3340b386235a3ba311b970aa3b))
* **mobile:** restyle sign-in, account flow and onboarding as CDS flow screens ([a12306b](https://github.com/GrindingHZ/budgetForJapan/commit/a12306b344c28a1b112e9ee80e273f4340582a4f))
* **mobile:** restyle social hub, feed, post and share screens with error states during retries ([ae10ded](https://github.com/GrindingHZ/budgetForJapan/commit/ae10deddf13d483729e2f97ff7cfbd86bbbdc486))
* **mobile:** send captured notifications for AI reading in the background ([483558b](https://github.com/GrindingHZ/budgetForJapan/commit/483558b433de3d1074b0edc396f9c7ed79197395))
* **mobile:** show local notifications from the inbox and remove Firebase ([ecfa29d](https://github.com/GrindingHZ/budgetForJapan/commit/ecfa29d9e3dad487b0be91bf1be968cd1405bcb5))
* **mobile:** wire plan, suggestions, sign-in and sync into the app shell ([a37f5a0](https://github.com/GrindingHZ/budgetForJapan/commit/a37f5a0f9f16f2b5c3d330e7009ba3de5b5255fc))
* **mobile:** wire social, insights, push and updates into the app ([4620e95](https://github.com/GrindingHZ/budgetForJapan/commit/4620e958a5f4d5acda7f806afede78316cb31221))
* **social:** add feed, reactions and share sheet with photo upload ([9ae0649](https://github.com/GrindingHZ/budgetForJapan/commit/9ae0649e5dc0c9b47223d0b5f5ed17070d43f1d4))
* **social:** add friends, requests, QR codes and blocks screens ([a00d164](https://github.com/GrindingHZ/budgetForJapan/commit/a00d16439a4a717821d2223a6370f14c05d3ec52))
* **social:** add groups, join codes, owner actions and leaderboard tabs ([e0d2306](https://github.com/GrindingHZ/budgetForJapan/commit/e0d230639ee9eef5ff0455a8ec38f7483fc09cac))
* **sync:** add outbox push, cursor pull, scheduler and sync issues ([16647a8](https://github.com/GrindingHZ/budgetForJapan/commit/16647a843bdfdb17fc8db9c1e04538f8af574f58))


### Bug fixes

* **capture:** class paid-to merchant payments as business unless a personal name ([3bf432f](https://github.com/GrindingHZ/budgetForJapan/commit/3bf432fe24adc2a73bbf1af12dc61be00925f88e))
* **capture:** expose captureMain in the root library for the headless engine ([cf14d02](https://github.com/GrindingHZ/budgetForJapan/commit/cf14d022d56e439c9f0c05e75df3b64871f63a29))
* **mobile:** always try the Google sign-up transfer and show why sign-in failed ([6740b31](https://github.com/GrindingHZ/budgetForJapan/commit/6740b315c41ffddee1f8eb1efa62b54c7a5bfd2f))
* **mobile:** clear the Activity search box when a Categorise link resets the filter ([e0f1c89](https://github.com/GrindingHZ/budgetForJapan/commit/e0f1c898ff0e38c3b31690cd8b37126a8850e6ce))
* **mobile:** complete first-time Google sign-up by transferring to a sign-up ([311e2ba](https://github.com/GrindingHZ/budgetForJapan/commit/311e2ba38d4c42c86924ce98942ae9f92dd5bb07))
* **mobile:** dispose per-payment and per-month database watches when their screen closes ([283d69c](https://github.com/GrindingHZ/budgetForJapan/commit/283d69cb3f034566e6e526c9748d0585b45b5d9e))
* **mobile:** drop a feed page that was loading during a refresh so posts do not show twice ([cd82159](https://github.com/GrindingHZ/budgetForJapan/commit/cd8215927b7e4b659725270f1f36b50f70916ff8))
* **mobile:** drop the stale Undo when a held swipe is written and guard ref after async gaps ([da89949](https://github.com/GrindingHZ/budgetForJapan/commit/da89949d168295d4d21edbda7be769cfaa166f2e))
* **mobile:** hide seeded-user sign-in when the server runs Clerk auth ([ac35589](https://github.com/GrindingHZ/budgetForJapan/commit/ac3558944207bd6c4279f2add08358462b02fc0e))
* **mobile:** ignore repeat taps on friend and join request actions while one is in flight ([abc8fd7](https://github.com/GrindingHZ/budgetForJapan/commit/abc8fd7b4df9033ee0b68c37ecf35b5f5ccabea0))
* **mobile:** keep open screens alive when the server notice banner shows or hides ([a609849](https://github.com/GrindingHZ/budgetForJapan/commit/a609849386a3a0b8b8822a4bf17e9cbe8fd36ac3))
* **mobile:** let Undo snack bars close after their window ([a6e5511](https://github.com/GrindingHZ/budgetForJapan/commit/a6e5511dceedc6e338bb88e48fac6c45c3a7fdf9))
* **mobile:** move Plan, Activity and leaderboards to the new month when the app resumes after a month boundary ([783f708](https://github.com/GrindingHZ/budgetForJapan/commit/783f708a2423dc3eb2090cc204cbe67007aeab1a))
* **mobile:** open a route once when it is already on top (double taps, repeat notification taps) ([a202043](https://github.com/GrindingHZ/budgetForJapan/commit/a2020432ff5806127549565a67ce6d992c1aface))
* **mobile:** pop the Google sign-in web view once even if the redirect is requested twice ([1b9d2ed](https://github.com/GrindingHZ/budgetForJapan/commit/1b9d2edb415e3de5913927b4996a517a0b2895f5))
* **mobile:** remove the previous account's waiting cards and caches on account switch ([012b529](https://github.com/GrindingHZ/budgetForJapan/commit/012b5296f5cd8159a3e5b79968be75f174b4652f))
* **mobile:** reset per-account navigation state on account switch ([eec0ffa](https://github.com/GrindingHZ/budgetForJapan/commit/eec0ffad5c2ed23a0d4c655bff0e5333122dc292))
* **mobile:** run one update check at a time so a resume check cannot overwrite a manual result ([32ee3f4](https://github.com/GrindingHZ/budgetForJapan/commit/32ee3f4ac1c3032e164603eb04a09cbd50b463f7))
* **mobile:** stop auto-open pushing Check payments again on every resume ([32827d9](https://github.com/GrindingHZ/budgetForJapan/commit/32827d989bc5b664c27d75571ec02d80b487a53d))
* **mobile:** stop Payment apps, Notification log and onboarding writing state after they close ([609c6ac](https://github.com/GrindingHZ/budgetForJapan/commit/609c6acaf0b7dda9d5b4203bef03a79c64f1328f))
* **mobile:** stop the notification shade from auto-opening Check payments over the current screen ([8522ebd](https://github.com/GrindingHZ/budgetForJapan/commit/8522ebd4b4d1c37990d21b2f4afa9861a60669b1))
* **mobile:** title inbox notifications by type and never show one twice ([3a634e9](https://github.com/GrindingHZ/budgetForJapan/commit/3a634e9910e483a8cb258cdbcf82e5161c7f8cba))
* **sync:** delay the first background sync run by one period ([3cfb2e9](https://github.com/GrindingHZ/budgetForJapan/commit/3cfb2e9ebc73b217c7aeb9d7e2028b56af4e6280))


### Refactoring

* **auth:** sign in with email codes only ([087ce1d](https://github.com/GrindingHZ/budgetForJapan/commit/087ce1d6266800c4e768cc6a73b4c43e15f7dfad))
* rename the app from Saku to BoLui ([6065e29](https://github.com/GrindingHZ/budgetForJapan/commit/6065e29dc0e88875dd651d5a547b1a8620f66a6c))

## [0.1.2](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.1.1...mobile-v0.1.2) (2026-12-03)


### Bug fixes

* **mobile:** always try the Google sign-up transfer and show why sign-in failed ([0b3dd49](https://github.com/GrindingHZ/budgetForJapan/commit/0b3dd493bb1937bd592437d0181e23844376da1d))

## [0.1.1](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.1.0...mobile-v0.1.1) (2026-12-02)


### Bug fixes

* **mobile:** complete first-time Google sign-up by transferring to a sign-up ([311e2ba](https://github.com/GrindingHZ/budgetForJapan/commit/311e2ba38d4c42c86924ce98942ae9f92dd5bb07))
