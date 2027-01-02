# The demo

One project, two games: a package exported from "Android Demo" or "Windows Demo" has the feature `demo`, and `demo/demo.gd` says what is in it.

| Part | In the demo | In the full game |
|---|---|---|
| Rojan | the western valley and the way to the Militia Outpost (`Demo.LAND`); the first mission | the whole country, all missions |
| What Remains | chapter 1, The Road Home | twelve chapters, side stories, legends, four endings |
| History | the Emir of Rawanduz | all built chapters |
| Co-op, clans | no | yes |

Build: `tools/export.sh "Android Demo" OUT.apk`, `tools/export.sh "Windows Demo" OUT.exe`.
Tests: `tests/unit/test_zz_demo.gd` (`Demo.forced = 1` makes any run a demo).

Before it is public: a person plays it on a phone, somebody who reads Kurdish well reads its words, and somebody who knows Rawanduz's history looks at that chapter.
