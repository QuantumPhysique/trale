<div align="center">
    <img src=".github/readme_header.png" alt="trale, a body weight diary: gyms closed, so we built trale" />
    <a href="https://www.gnu.org/licenses/agpl-3.0"><img src="https://img.shields.io/badge/License-AGPL%20v3-blue.svg" alt="License: AGPLv3+" /></a>
    <a href="https://github.com/QuantumPhysique/trale/releases"><img src="https://img.shields.io/github/release/QuantumPhysique/trale.svg" alt="Latest release" /></a>
    <a href="https://hosted.weblate.org/engage/trale/"><img src="https://hosted.weblate.org/widget/trale/localizations/svg-badge.svg" alt="Translation status" /></a>
    <a href="https://f-droid.org/packages/de.quantumphysique.trale"><img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fgithub.com%2Fkitswas%2Ffdroid-metrics-dashboard%2Fraw%2Frefs%2Fheads%2Fmain%2Fprocessed%2Ftotal%2Fde.quantumphysique.trale.json&query=%24.total_downloads&logo=fdroid&label=Downloads%20(all%20time)" alt="F-Droid downloads (all time)" /></a>
    <a href="https://f-droid.org/packages/de.quantumphysique.trale"><img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fgithub.com%2Fkitswas%2Ffdroid-metrics-dashboard%2Fraw%2Frefs%2Fheads%2Fmain%2Fprocessed%2Fmonthly%2Fde.quantumphysique.trale.json&query=%24.total_downloads&logo=fdroid&label=Downloads%20last%20month" alt="F-Droid downloads last month" /></a>
</div>

# trale

**A private weight diary for Android. Free, without ads, and made with love by two physicists.**

When the gyms closed in the 2020 lockdown, the kilos came. We looked for an app to keep an eye on our weight, but everything we tried was either full of ads or looked like a tax form. So we built our own, and learned Flutter on the way.

It turned out to be a problem we really like. Your weight jumps up and down every day, and most of that is just water and food. trale finds the trend behind it and estimates when you will reach your goal.

<div align="center">
    <img width="250" src="fastlane/metadata/android/en-US/images/phoneScreenshots/1.png" />
    <img width="250" src="fastlane/metadata/android/en-US/images/phoneScreenshots/2.png" />
    <img width="250" src="fastlane/metadata/android/en-US/images/phoneScreenshots/3.png" />
</div>

## Get trale

[<img src="https://fdroid.gitlab.io/artwork/badge/get-it-on.png" alt="Get it on F-Droid" height="80">](https://f-droid.org/packages/de.quantumphysique.trale)
[<img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" height="80">](https://play.google.com/store/apps/details?id=de.quantumphysique.trale)
[<img src="https://accrescent.app/badges/get-it-on.png" alt="Get it on Accrescent" height="80">](https://accrescent.app/app/de.quantumphysique.trale)
[<img alt="Get it on openapk.net" src="https://www.openapk.net/images/openapk-badge.png" height="80">](https://www.openapk.net/trale/de.quantumphysique.trale/)
[<img alt="Get it on androidfreeware.net" src="https://www.androidfreeware.net/images/androidfreeware-badge.png" height="80">](https://www.androidfreeware.net/get-trale-apk.html)
[<img src="https://github.com/user-attachments/assets/713d71c5-3dec-4ec4-a3f2-8d28d025a9c6" alt="Get it on Obtainium" height="80">](http://apps.obtainium.imranr.dev/redirect.html?r=obtainium://app/%7B%22id%22%3A%22de.quantumphysique.trale%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2FQuantumPhysique%2Ftrale%22%2C%22author%22%3A%22QuantumPhysique%22%2C%22name%22%3A%22trale%22%2C%22additionalSettings%22%3A%22%7B%5C%22includePrereleases%5C%22%3Afalse%7D%22%7D)

Or download the APK from the [latest release](https://github.com/QuantumPhysique/trale/releases/latest).

trale needs Android 8.0 or newer. Every build is signed with the same key, so you can switch between stores without losing your data.

## What trale does

- It doesn't panic about **birthday cake**. The scale jumps the next morning, your trend hardly moves. trale learns from your measurements how much your weight swings from day to day. The AI model behind it is our own work, based on published research, and it runs on your phone.
- It keeps an eye on **your goal**: lose, gain or just hold your weight, with a target date if you like.
- It tells you **how sure it is**. The scientific chart shows the range in which about 95 of 100 measurements should land.
- Lots of **statistics**, from your monthly trend to your BMI. You choose which ones you see on the home screen.
- **Reminders** that stay quiet if you have already logged your weight that day.
- **Health Connect** sync, CSV import (for example from openScale) and JSON backups.
- Many colour **themes**, Material You and dark mode. In kg, lb or st, on phones, foldables and tablets.
- More than **20 languages**, thanks to our volunteers on Weblate.

## Can I trust you with my weight?

You don't have to. trale has no internet permission, so it couldn't send us your weight even if we wanted it to. There is no account, no tracking and no ads. Only reminders and Health Connect ask for a permission, and both are optional. If you want to check: all the code is here, [copylefted](LICENSE) under the AGPLv3+.

There is no company and no investor behind trale either. It's the two of us, our free time, and a lot of people who send us bug reports, ideas and translations.

## Join us

- **Found a bug?** Please open an [issue](https://github.com/QuantumPhysique/trale/issues).
- **Got an idea or a question?** Start a [discussion](https://github.com/QuantumPhysique/trale/discussions).
- **Your language is missing?** Help us translate on [Hosted Weblate](https://hosted.weblate.org/engage/trale/).
- **You like trale?** Share it with your friends :) A star or a [coffee](https://ko-fi.com/quantumphysique) makes us happy too.

We do this in our free time, so an answer sometimes takes a few days.

<a href="https://hosted.weblate.org/engage/trale/">
<img src="https://hosted.weblate.org/widget/trale/horizontal-auto.svg" alt="Translation status per language" />
</a>

## FAQ

##### Will trale stay gratis?
trale is gratis with all features in every store, and on F-Droid it always will be.

##### AI? Really?
Yes, but no chatbot. It is a model of how body weight behaves, and it learns from your measurements how much yours swings. It runs completely on your phone.

##### Could you please add feature X?
Maybe! We try to keep trale simple, because every extra feature makes an app a bit harder to use. Tell us about your idea in a [discussion](https://github.com/QuantumPhysique/trale/discussions), or open a pull request.

##### Why can't I set a lower target weight?
Anorexia is a serious disease, and social media is full of bad examples. We don't want trale to add to that. So it accepts no target weight below 50 kg / 110 lb / 7.9 st. Once you enter your height, the limit is a BMI of 18.5 instead.

##### Is trale medical advice?
No. We are physicists, not doctors. trale is a diary and not a medical device, and its trend and forecast are only estimates. Please talk to a doctor before you set out to lose or gain a lot of weight.

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install) and an Android device or emulator.

```bash
git clone https://github.com/QuantumPhysique/trale.git
cd trale/app
flutter pub get --enforce-lockfile
make generate
make run
```

Pull requests are welcome. Commits follow [Conventional Commits](https://www.conventionalcommits.org/).

## Contributors

A big thank you to everyone who has helped so far!

<a href="https://github.com/QuantumPhysique/trale/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=QuantumPhysique/trale" />
</a>

Made with [contrib.rocks](https://contrib.rocks).

## License

trale is licensed under the [GNU AGPLv3+](LICENSE). See also our [privacy policy](docs/privacy_policy.html).
