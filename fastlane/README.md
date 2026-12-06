# Release lanes

Store builds are made and uploaded by hand from a machine that has the
credentials. CI only checks that the app builds.

```bash
bundle install
bundle exec fastlane test             # analyze and tests
bundle exec fastlane android build    # signed .aab
bundle exec fastlane android internal # .aab to the internal track, as a draft
bundle exec fastlane ios build        # signed .ipa
bundle exec fastlane ios beta         # .ipa to TestFlight
```

Every build needs `.env` with the Supabase project (see `.env.example`); a
build without it would be the offline demo. The build number is the number
of commits, or `BUILD_NUMBER` if set.

## Credentials

None of these are in the repository, and none should be.

| What | Where |
| --- | --- |
| Android upload key | `android/key.properties` pointing to a `.jks` outside the repo ([example](../android/key.properties.example)) |
| Play Console service account | JSON file outside the repo; path in `PLAY_STORE_JSON_KEY` |
| App Store Connect API key | `.p8` file outside the repo; `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH` |
| iOS signing | Automatic signing in Xcode with the team set in the project |

The first Play Store upload has to be done in the Play Console by hand;
after that the `internal` lane works.
