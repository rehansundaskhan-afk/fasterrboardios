# Fasterboard for iPhone (keyboard only)

Custom keyboard (Swift / UIKit). `App/` is only the tiny container app that iOS requires.

## Get an .ipa without a Mac (browser only)

1. Create a free GitHub repository and upload everything in this folder (the `.github/workflows/build-ipa.yml`
   file must be at that exact path).
2. Open the repository's Actions tab, choose "Build unsigned IPA", press Run workflow.
3. When it finishes, download `Fasterboard-unsigned-ipa` from the run page.
4. The IPA is unsigned. Apple requires it to be signed with your Apple ID or developer account before it will install.

## Build on a Mac instead

`brew install xcodegen`, `xcodegen generate`, open `Fasterboard.xcodeproj`, choose your Team for both targets, run.

## Using it

Settings > Fasterboard > Keyboards > turn on Fasterboard. In any app hold the globe key and pick it.
Tap the ••• button above the keys: Auto Alpha and Auto Numbers, each with an on/off switch and ‹ › arrows for the limit.

iOS cannot tap another app's Send button, so Fasterboard presses Return when the limit is reached.
