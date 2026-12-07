# Changelog

## [0.7.2](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.7.1...mobile-v0.7.2) (2026-12-07)


### Bug fixes

* **mobile:** guide a hand-installed app through Android's notification lock, step by step ([a01a573](https://github.com/GrindingHZ/budgetForJapan/commit/a01a573051b81b156bc4d89ff2a7badd7da22276))

## [0.7.1](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.7.0...mobile-v0.7.1) (2026-12-06)


### Bug fixes

* **capture:** a shop's spending template keeps no category, so one shop's is not suggested for all ([afa670d](https://github.com/GrindingHZ/budgetForJapan/commit/afa670d1f4a06cb951c7dc409c77abf623e51518))
* **mobile:** name ILMU alongside Anthropic in the privacy and consent text ([673f573](https://github.com/GrindingHZ/budgetForJapan/commit/673f573c78013eaeaa07666299b3eab63ae23818))

## [0.7.0](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.6.0...mobile-v0.7.0) (2026-12-05)


### Features

* **mobile:** show the Home hero as a label and figure with a tap hint, amounts only on Plan donuts ([c2e8ad4](https://github.com/GrindingHZ/budgetForJapan/commit/c2e8ad48c4744ba81ac8df337659cf861fdf3d52))


### Bug fixes

* **mobile:** centre the logo by its visual weight on the launcher icon, splash and tiles ([5733c81](https://github.com/GrindingHZ/budgetForJapan/commit/5733c813a762e6f15d3f5f79bc31bc4946db09e2))
* **mobile:** give the Plan donut figures their own lines so they don't run together ([7fe6f48](https://github.com/GrindingHZ/budgetForJapan/commit/7fe6f48bff68ad4bcf175a76200d2191306249a1))
* **mobile:** set the Activity filter before opening it from Plan so it never shows unfiltered ([e3d35eb](https://github.com/GrindingHZ/budgetForJapan/commit/e3d35ebe3c3ffe1df3c607b6bd084222467ac777))

## [0.6.0](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.5.0...mobile-v0.6.0) (2026-12-05)


### Features

* **capture:** add schema 4 with learned templates, promotion channels and feedback ([0278249](https://github.com/GrindingHZ/budgetForJapan/commit/0278249e62b996b01f5febf76a7136fb1cfe3211))
* **capture:** hold unread cards, show Unchecked and queue template feedback ([7329064](https://github.com/GrindingHZ/budgetForJapan/commit/73290645e2ac335235bb38b9fa25bc6b1a2b3d99))
* **capture:** match learned templates before the regex rules ([400a5ce](https://github.com/GrindingHZ/budgetForJapan/commit/400a5ce16c9487cc1e75d97e9d9e137887f27b5d))
* **capture:** port notification skeletons to Dart with the shared vectors ([a7f3f3a](https://github.com/GrindingHZ/budgetForJapan/commit/a7f3f3ac0b3e0e888d8b8c4048e51e71f4428fca))
* **capture:** record the notification channel and a not-a-payment disposition ([028288b](https://github.com/GrindingHZ/budgetForJapan/commit/028288bbac0e5bc25504738cfcade403c61d9ce2))
* **capture:** sync templates and drop sure non-payments in the AI reading ([d4acf99](https://github.com/GrindingHZ/budgetForJapan/commit/d4acf997c2878a5cacf4166f6e09d5b295a501fb))
* **insights:** drop the intro, source tags and written date ([8f484cf](https://github.com/GrindingHZ/budgetForJapan/commit/8f484cf53ae21e16019ada56d91438f80124098d))
* **mobile:** add donut ring, split donut and tap hint components ([cdb1ec1](https://github.com/GrindingHZ/budgetForJapan/commit/cdb1ec18e736aa01a347d74ecf7f2e401b34da91))
* **mobile:** add the generateMyInsight client call to the insights repository ([e8e3745](https://github.com/GrindingHZ/budgetForJapan/commit/e8e37459dbf274923b9a3a7f6e62f6693f0694b7))
* **mobile:** Back and a lowered keyboard close Activity search, scrolling drops the keyboard, pull to sync ([2683de9](https://github.com/GrindingHZ/budgetForJapan/commit/2683de9ce1f88dfa2bd61c26f7216eb930dd7021))
* **mobile:** drop the payment count card and the default chart peak line ([8c6925c](https://github.com/GrindingHZ/budgetForJapan/commit/8c6925cd3dc46bf6724e97e12cfd0473156e89ab))
* **mobile:** open Activity filtered to one category and month by link ([9387538](https://github.com/GrindingHZ/budgetForJapan/commit/93875380c7bfd2d2574ccdab9aeb3955e8f7a369))
* **mobile:** pull to refresh on Home also syncs when signed in ([4429761](https://github.com/GrindingHZ/budgetForJapan/commit/442976129dbb5aaf5c857a9553ffd8342d40f339))
* **mobile:** put the + in the same spot on Home and Activity with one Add payment button ([080378e](https://github.com/GrindingHZ/budgetForJapan/commit/080378e3d24b1ebf726e5df179820e7e5b5da251))
* **mobile:** show the Plan as donut rings and give Home one chart per figure with a switch hint ([1c724c6](https://github.com/GrindingHZ/budgetForJapan/commit/1c724c61ad1cd4be4961ad902891c8e7e345cb15))
* **mobile:** tapping the open tab scrolls its list to the top, or goes back to the tab's root ([997a042](https://github.com/GrindingHZ/budgetForJapan/commit/997a042bb0aee6cd9aae9c9f3f9159cbdc7e2325))
* **mobile:** write AI insights after Fill and from a Generate insights action in Developer options ([d1b3c57](https://github.com/GrindingHZ/budgetForJapan/commit/d1b3c57f09d53caa17d3cef923c4a5526e1d401c))
* **social:** crop post photos to 4:5 or 1.91:1 and profile photos to a circle before upload ([8ed02e5](https://github.com/GrindingHZ/budgetForJapan/commit/8ed02e535c177f48dffd912f91e0f59b75ddf520))
* **social:** drop the leaderboard gap line and the month-so-far hint ([e9212ba](https://github.com/GrindingHZ/budgetForJapan/commit/e9212badf90d7145a0a7887517d9bb66153f78eb))
* **social:** hold an avatar to see the profile photo big ([9a5ef1c](https://github.com/GrindingHZ/budgetForJapan/commit/9a5ef1ccabc6e0dda80d89551d6fd81c1fa867be))
* **social:** open post photos full screen and show them at their own shape ([993a0ec](https://github.com/GrindingHZ/budgetForJapan/commit/993a0ec3fbd5eb9c74715dfb26b93a316036fa06))


### Bug fixes

* **capture:** use the server's templates response schema name ([936fb54](https://github.com/GrindingHZ/budgetForJapan/commit/936fb5476174fec6847bf3d44dfd959913b2c18c))
* **mobile:** focus Activity search from Home also when Activity was open before ([2386e12](https://github.com/GrindingHZ/budgetForJapan/commit/2386e126ba9cfc4a79b786051876ba1adf75b5be))
* **mobile:** start Activity at the top when the month, filter or search changes ([95c74fe](https://github.com/GrindingHZ/budgetForJapan/commit/95c74fe2430050b60491cfe5791542208450c534))

## [0.5.0](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.4.0...mobile-v0.5.0) (2026-12-04)


### Features

* **mobile:** add a blocking progress screen with a spinner or bar to the design system ([d017ba5](https://github.com/GrindingHZ/budgetForJapan/commit/d017ba52870150d72045b9746a4afa2906b8633f))
* **mobile:** add Delete all data, Fill 2026 and Add waiting payments to Developer options ([25a8288](https://github.com/GrindingHZ/budgetForJapan/commit/25a82883e563ca4355281723011dec17bd636eec))
* **mobile:** fill sample data for the whole of 2026, the last 3 months or the last month ([2605a67](https://github.com/GrindingHZ/budgetForJapan/commit/2605a67e78223d85f8fbb274470cdbbc6e732763))
* **mobile:** sample data of a Sunway student: a 2026 of payments and 100 waiting notifications ([1f3e207](https://github.com/GrindingHZ/budgetForJapan/commit/1f3e207dfa5e00bc7d4124a984254d748d7e402f))
* **mobile:** say what a busy button is doing beside its spinner ([ea49ecc](https://github.com/GrindingHZ/budgetForJapan/commit/ea49ecc9e3d7e7d1ea3a448243c6cbf1d4ab55e1))
* **mobile:** swipe Check payments like Slack Catch up, the action showing on a tilting card ([0f9249c](https://github.com/GrindingHZ/budgetForJapan/commit/0f9249ce510282060309d61f12e5ce68c7d3260f))
* **sync:** hold sync runs while a task runs alone, then sync once after it ([011db93](https://github.com/GrindingHZ/budgetForJapan/commit/011db93b4b3a1e3b4dcf47dff60d68cfed7c2efd))


### Bug fixes

* **capture:** read card-app amounts written as 42.00 MYR and the shop right after them ([63a635e](https://github.com/GrindingHZ/budgetForJapan/commit/63a635e49d6818fd3f8871a18df36a0676007336))
* **mobile:** keep one Undo in Check payments, at the top right ([78661d7](https://github.com/GrindingHZ/budgetForJapan/commit/78661d7d60d2feb9b05eb8ab99401d2546129304))

## [0.4.0](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.3.0...mobile-v0.4.0) (2026-12-03)


### Features

* **mobile:** add My posts under Me and a profile photo you can change, shown on every avatar ([481ee40](https://github.com/GrindingHZ/budgetForJapan/commit/481ee40f7c0ee7027e6b4adf2ab57f962a80e9f8))
* **mobile:** hide empty 0% buckets, a zero Left and unchanged categories ([0aad7b1](https://github.com/GrindingHZ/budgetForJapan/commit/0aad7b1eaaab48d57485a0f9741ce5865d10b985))
* **mobile:** label past months by name and the current one as 1 Dec – Now ([48c51bb](https://github.com/GrindingHZ/budgetForJapan/commit/48c51bbefff6f3c37b24dd102a7cd90578f8036d))
* **mobile:** open search ready to type from Home and drop focus on a tap outside ([47af240](https://github.com/GrindingHZ/budgetForJapan/commit/47af2400330770532b9f6ec3cf9868c87e4faf48))
* **mobile:** pick a month with data from a grid in Plan and Activity ([92f67f6](https://github.com/GrindingHZ/budgetForJapan/commit/92f67f6630215d20300ba835b63d8610aa1f8a45))
* **mobile:** react with emoji, keeping the words for screen readers ([83eb820](https://github.com/GrindingHZ/budgetForJapan/commit/83eb8200d2faf03bb452af0a36b10a06874cb7ac))
* **mobile:** show bucket status and share as separate parts instead of dotted text ([9467be3](https://github.com/GrindingHZ/budgetForJapan/commit/9467be3aeae65ca65b3066b526bed8ac08cab8a5))
* **mobile:** show friends' photos in From friends on Home ([2287c34](https://github.com/GrindingHZ/budgetForJapan/commit/2287c344d57519302806f2ad778fce8befb34bef))
* **mobile:** show the newest posts from friends at the bottom of Home with See all ([692b837](https://github.com/GrindingHZ/budgetForJapan/commit/692b8371237cd93a65c6859f1927c1e80fc2c7d2))
* **mobile:** show your live posts atop the feed with time left, and older ones in an Archive on Me ([dd5c6b3](https://github.com/GrindingHZ/budgetForJapan/commit/dd5c6b385d3a98a31fbec4235cef7d2c3cedfccf))
* **mobile:** switch Home between left to spend and spent with a named two-way pill ([6ea040a](https://github.com/GrindingHZ/budgetForJapan/commit/6ea040af925af9febc9dcaef2fd047e56c84beca))


### Bug fixes

* **mobile:** leave my own posts out of From friends on Home ([8007949](https://github.com/GrindingHZ/budgetForJapan/commit/80079493d5a52f81102257d8b540c13a3d6efd42))
* **mobile:** report a failed photo upload as such, not as a missing post ([e63127b](https://github.com/GrindingHZ/budgetForJapan/commit/e63127b994ca541fd118e69cfd07d9da3e0f6489))

## [0.3.0](https://github.com/GrindingHZ/budgetForJapan/compare/mobile-v0.2.0...mobile-v0.3.0) (2026-12-03)


### Features

* **insights:** compare months with six-month spending columns and stats rows ([4bbf6f0](https://github.com/GrindingHZ/budgetForJapan/commit/4bbf6f0deaff22daa436d3781933864e8666d071))
* **mobile:** activity as a transaction history with month summary, day totals, solid filter chips and illustrated empty states ([f9f7fb8](https://github.com/GrindingHZ/budgetForJapan/commit/f9f7fb8703b1156746200443cf169904e4539dc3))
* **mobile:** add a spend allowance rule and comparison and limit lines to the stepped chart ([e0f8718](https://github.com/GrindingHZ/budgetForJapan/commit/e0f8718c205cb7859828e941389172ccac87029d))
* **mobile:** add CDS illustrations recoloured green for empty states and promo cards ([ca3d29d](https://github.com/GrindingHZ/budgetForJapan/commit/ca3d29dce2fc48c9b128c82460722d5b9d1d53df))
* **mobile:** add column, meter and segmented bar charts and a change label ([9fec764](https://github.com/GrindingHZ/budgetForJapan/commit/9fec76480e43c650c8987e9b860b3e6b5684e980))
* **mobile:** add payment as a send screen with rows for shop, category, note and date above the pad ([98e4c21](https://github.com/GrindingHZ/budgetForJapan/commit/98e4c21301fc014849a4f9b18f1964d3b33e3594))
* **mobile:** check card hierarchy with an AI suggestion pill and an illustrated all caught up state ([4576f41](https://github.com/GrindingHZ/budgetForJapan/commit/4576f419b8e9d005731092e79783614e58a05ea5))
* **mobile:** daily spending columns under the Activity month summary ([1a7c28d](https://github.com/GrindingHZ/budgetForJapan/commit/1a7c28da0f3478de6cf55639a78c024a49a6dc22))
* **mobile:** draw Home spending as an honest step chart over the whole period ([2b88d49](https://github.com/GrindingHZ/budgetForJapan/commit/2b88d4998d1e068846f6e327ea2c7c9c7fbe4073))
* **mobile:** glide the island's selected circle between tabs ([7074d4d](https://github.com/GrindingHZ/budgetForJapan/commit/7074d4d4bd9ddff320a862cf6445145d5412aa4a))
* **mobile:** group notification settings and show the update illustration ([b1978ec](https://github.com/GrindingHZ/budgetForJapan/commit/b1978ec09cf3efa41e3cdeb037ba0b73ff8f50c1))
* **mobile:** illustrate social and system empty and error states ([275dcec](https://github.com/GrindingHZ/budgetForJapan/commit/275dcec210a3ae2084d0e3a9c54591d6d744e31d))
* **mobile:** illustrated onboarding, sign-in and consent flow screens ([e1b95db](https://github.com/GrindingHZ/budgetForJapan/commit/e1b95dbd68e676f14ba69650c371d2bebc8c1598))
* **mobile:** lead Home with what's left to spend against last month and the limit, checks in the island ([ac86d12](https://github.com/GrindingHZ/budgetForJapan/commit/ac86d12571930286581bca8bdfaf7ae8d4305032))
* **mobile:** lead Me with an Insights card, then Settings, with Sign out as a neutral row ([ee483fa](https://github.com/GrindingHZ/budgetForJapan/commit/ee483fa03a04b31cd93b39e429a543f8fd7213eb))
* **mobile:** make Me a profile hub and give Check for updates a full layout ([3769d76](https://github.com/GrindingHZ/budgetForJapan/commit/3769d76462709f873bff9fe9ee3be5aa10f85d0d))
* **mobile:** navigation as a floating island that grows a live waiting status ([4644cd9](https://github.com/GrindingHZ/budgetForJapan/commit/4644cd9193bb7eaef74595ace0c2dcf4f03d1ae6))
* **mobile:** new BoLui mark, a lowercase b whose bowl is an empty coin ([145d1fa](https://github.com/GrindingHZ/budgetForJapan/commit/145d1fa78d40d92d9d5dea1bb707c55b421b1a0c))
* **mobile:** payment detail with a hero amount, detail rows and how often you paid the shop this month ([dc0ac5c](https://github.com/GrindingHZ/budgetForJapan/commit/dc0ac5c8f59d46047a2d5336d01a1e7ba02cfdb6))
* **mobile:** rank the leaderboard as bars with my gap to the person above ([73af0be](https://github.com/GrindingHZ/budgetForJapan/commit/73af0be7a5124348c3528e7757ac13b1afb2f550))
* **mobile:** settings as plain rows with Sign out, the version and user id at the end ([38a8d1b](https://github.com/GrindingHZ/budgetForJapan/commit/38a8d1b96d129a7d66bc4afe1490c3741c3ea81f))
* **mobile:** show off-scale plan percentages as more than your income and label people as From or Paid to ([56101b4](https://github.com/GrindingHZ/budgetForJapan/commit/56101b4ec17d21c6befc38386c12559d8006a23a))
* **mobile:** show Plan as what's left, an income split bar, bucket meters and ranked category bars ([8828fc8](https://github.com/GrindingHZ/budgetForJapan/commit/8828fc817c6c10b0660352806740e63069555b3f))
* **mobile:** show the column, meter and segmented bar charts in the design system gallery ([1d714e8](https://github.com/GrindingHZ/budgetForJapan/commit/1d714e859d41cc248aa87562aaa57ff810ae2d8a))
* **mobile:** show the illustrations and the island's live status in the design system gallery ([dad8ac2](https://github.com/GrindingHZ/budgetForJapan/commit/dad8ac2297c3f0c77e37714a13b651b760020915))
* **mobile:** slide pages in with parallax and swipe back from anywhere on the page ([07285e6](https://github.com/GrindingHZ/budgetForJapan/commit/07285e6144d7106ad786e2264de0c3725cd2ff40))
* **mobile:** slide the Home and Plan hero figures when they switch and fade the chart between ranges ([a354823](https://github.com/GrindingHZ/budgetForJapan/commit/a35482338d52bb40b63c7a5ffd3dfadd619bec1c))
* **mobile:** slide the segmented pill between tabs and ease sheets open and closed ([f966ef5](https://github.com/GrindingHZ/budgetForJapan/commit/f966ef5f181b3443f8f3dec1e97adbeedce9dde3))


### Bug fixes

* **capture:** log only chosen apps and show saved or dropped cards in the notification log ([4ae69e1](https://github.com/GrindingHZ/budgetForJapan/commit/4ae69e1bf9783b4ddd77b6e4c4129cd45816039a))
* **insights:** refresh the insights list when a month is read again and on resume ([d13ac82](https://github.com/GrindingHZ/budgetForJapan/commit/d13ac82764dced4962df9ec1a9b113ba9497464e))
* **mobile:** base the Home limit on last month's income until this month's passes it ([1ed3966](https://github.com/GrindingHZ/budgetForJapan/commit/1ed3966ca4d8690aec7182168da02e485e42707d))
* **mobile:** end an abandoned sign-in and start each code request on a clean Clerk client ([276d5ec](https://github.com/GrindingHZ/budgetForJapan/commit/276d5ec4ef1516d9b865888a3e4f0ba5d441e6e6))
* **mobile:** go Home on Back, confirm discarding a typed payment and keep sheets and toasts off the actions ([ff629c6](https://github.com/GrindingHZ/budgetForJapan/commit/ff629c66ae2325a0bd7617bc2dfe73acb2e369b1))
* **mobile:** measure Home's buckets against the same income as the Home limit ([a9237ae](https://github.com/GrindingHZ/budgetForJapan/commit/a9237aee4833518db946aa0da5417c5bb7a230cd))
* **mobile:** polish Me sections, share preview, month chips and chart scrubbing from the device pass ([5f511f6](https://github.com/GrindingHZ/budgetForJapan/commit/5f511f6ea5913519523c8da82df37b93d9ee4b8a))
* **mobile:** polish money format, wording, plan display and layout from the device pass ([c0b40b3](https://github.com/GrindingHZ/budgetForJapan/commit/c0b40b34ace8f506f0893d7ce0c12e748fe72ac8))
* **mobile:** read tracking status again on resume and when the shell returns after onboarding ([907910d](https://github.com/GrindingHZ/budgetForJapan/commit/907910d80be993563aef78d249a5cf9eb0b5f875))
* **mobile:** remember every own post's payment from the feed, not only the last ([4577f66](https://github.com/GrindingHZ/budgetForJapan/commit/4577f66056079c1b2e42b6bb0349920ddd30968c))
* **mobile:** show a negative plan leftover as over by the same amount and flag off-scale percentages ([edc0e36](https://github.com/GrindingHZ/budgetForJapan/commit/edc0e3611defb777119193cfa0d5e83ff54a60d6))
* **social:** offer leaderboard months only from the month the group was made ([14b22b5](https://github.com/GrindingHZ/budgetForJapan/commit/14b22b5f9a9173030934683593705cf1d4b6433f))
* **sync:** reset sync cursors when the signed-in account changes ([83bfbfe](https://github.com/GrindingHZ/budgetForJapan/commit/83bfbfe3841a2812072ae5cfd5cba9c5ebafe997))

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
