# Changelog

## [2.1.0](https://github.com/halifox/monitor_toolbox/compare/v2.0.0...v2.1.0) (2026-12-24)


### Features

* **windows:** expand monitor controls and desktop automation ([89a6096](https://github.com/halifox/monitor_toolbox/commit/89a609626b66cd143a0646abdd49745a4b190617))

## [2.0.0](https://github.com/halifox/monitor_toolbox/compare/1.0.0...v2.0.0) (2026-12-24)


### ⚠ BREAKING CHANGES

* **windows:** Remove the macOS project and preview backend. Monitor Toolbox now supports Windows only.

### Features

* added DDC/CI support for Windows monitors ([8f9693d](https://github.com/halifox/monitor_toolbox/commit/8f9693d22890b628127390dd1da37f40ed2e43fa))
* added internationalization support ([dc78bc8](https://github.com/halifox/monitor_toolbox/commit/dc78bc831ea98cc2381ba565e3b308cee44f386b))
* **api:** added state management and refactor UI components ([a52aaaf](https://github.com/halifox/monitor_toolbox/commit/a52aaaf530b39e2ca3ff01c93c8d4fa1310790fb))
* **api:** updated documentation and UI for DDC/CI capabilities ([374f068](https://github.com/halifox/monitor_toolbox/commit/374f06836abe4386d68aebe9a8ed230711189f4e))
* **controls:** show per-feature write results and isolate factory reset paths ([701b38f](https://github.com/halifox/monitor_toolbox/commit/701b38f3e88e5ebf12aa31411b7525908a5dc289))
* **ddc:** add explicit scalar VCP diagnostic operations ([296d3fc](https://github.com/halifox/monitor_toolbox/commit/296d3fc4c44796c2cd6273e6f669a3c3a664ac68))
* **ddc:** assemble fragmented table VCP replies ([f89efc9](https://github.com/halifox/monitor_toolbox/commit/f89efc965a202d4f7b96fa613ea26c06b58b4096))
* **ddc:** distinguish confirmed writes from mismatches and lost replies ([811d81f](https://github.com/halifox/monitor_toolbox/commit/811d81f1abdd1b8c2cca73bb67c9c13eced96a68))
* **ddc:** encode and decode raw DDC/CI frames ([d3c3a18](https://github.com/halifox/monitor_toolbox/commit/d3c3a18c3a2987fab164aebe423a2efec8bfde96))
* **ddc:** show advertised VCP control codes ([d7d244e](https://github.com/halifox/monitor_toolbox/commit/d7d244e66c6e9c03de62bf6648428fbd9aa59718))
* **ddc:** show current monitor timing reports ([6e35bd7](https://github.com/halifox/monitor_toolbox/commit/6e35bd774ae193acb9968226f93a19a0dea06bb0))
* **diagnostics:** isolate drafts and record explicit VCP requests ([6a76fbb](https://github.com/halifox/monitor_toolbox/commit/6a76fbb676dc4fbced95d96d84406aa1122cfc62))
* **diagnostics:** validate drafts live and offer explicit readback ([9f4b1ff](https://github.com/halifox/monitor_toolbox/commit/9f4b1ff2c8622cc80bddc9cbeb790c8561e0f038))
* **info:** separate display identities and link searchable capabilities to diagnostics ([612de7a](https://github.com/halifox/monitor_toolbox/commit/612de7aab3f76c1ca87055d9e3339be1dc606e59))
* **ui:** add adaptive monitor list and detail panes ([02f01fd](https://github.com/halifox/monitor_toolbox/commit/02f01fdb89932525197e425c1cfded485892c8d5))
* **ui:** add an advanced VCP diagnostics panel ([5a8c574](https://github.com/halifox/monitor_toolbox/commit/5a8c574e3afe098e97f86c02adab3f4e6d057088))
* **ui:** add display actions and keyboard-accessible task navigation ([6365a64](https://github.com/halifox/monitor_toolbox/commit/6365a640b18dfa10491ca81a0f5836e5b69850d6))
* **ui:** confirm risky commands and expose write feedback and Windows save ([3c137cc](https://github.com/halifox/monitor_toolbox/commit/3c137cca2a2f9e5db09def6e8069a40a1cd5c754))
* **ui:** migrate the display workspace and diagnostics to Material 3 Expressive ([4fde91f](https://github.com/halifox/monitor_toolbox/commit/4fde91f70ca9d25102bb20d5b5a4aca70c43fcac))
* **ui:** migrate the Windows workspace to Fluent UI ([a414409](https://github.com/halifox/monitor_toolbox/commit/a41440999cd53f31f0589a3e74bdca5c1aa42f86))
* **ui:** organize device identity and controls into expressive surfaces ([6204385](https://github.com/halifox/monitor_toolbox/commit/62043853c7c1ea5ce977e8ad53bc9fe5bfb72233))
* **ui:** organize monitor controls into five task-oriented pages ([81fcd4a](https://github.com/halifox/monitor_toolbox/commit/81fcd4a550966708a0a9f0165f53dbe69e04adef))
* **ui:** organize monitor details into controls information and diagnostics tabs ([b876a6f](https://github.com/halifox/monitor_toolbox/commit/b876a6f4bae32f5f780472a98895525eb7f919ea))
* **ui:** separate display switching from adaptive Expressive rail, bar and tab navigation ([bd42e61](https://github.com/halifox/monitor_toolbox/commit/bd42e611c956b855df6e0e4e0405a6a0d7ce3f23))
* updated project structure and rename components ([0a130f7](https://github.com/halifox/monitor_toolbox/commit/0a130f7a1e6b5f18ffff47b3263097e5f6473c94))
* **windows:** add per-monitor controls and VCP developer modes ([d4274d5](https://github.com/halifox/monitor_toolbox/commit/d4274d5d18deea92661e468257233e7d98ab4bc1))
* **windows:** added Windows support for Flutter project ([f0f19be](https://github.com/halifox/monitor_toolbox/commit/f0f19bea05e94651e7bb90326e5f3f9016fb3536))
* **windows:** identify the selected logical display with a temporary overlay ([1d5dbda](https://github.com/halifox/monitor_toolbox/commit/1d5dbda86091342370f4f1bfb36952891e96149e))
* **workspace:** rescan displays and add refresh and keyboard navigation ([879d434](https://github.com/halifox/monitor_toolbox/commit/879d4342aaf58d00b9a5508d36440b2055bf20f0))


### Bug Fixes

* **controls:** coalesce keyboard adjustments and test limited capability recovery ([40066c6](https://github.com/halifox/monitor_toolbox/commit/40066c682160f68b793557e519a9f54bef2e9f0e))
* **ddc:** cancel queued mutations when a display session ends ([96e0b0c](https://github.com/halifox/monitor_toolbox/commit/96e0b0cdfe3fea666bb67f988a9ace61d11dfdb2))
* **ddc:** enforce MCCS scalar access rules ([8d67adf](https://github.com/halifox/monitor_toolbox/commit/8d67adf8789c7a103b791e850d3aeee38f0f22aa))
* **ddc:** reject undefined scalar features and extend regression coverage ([5ee9e12](https://github.com/halifox/monitor_toolbox/commit/5ee9e12ebdc8b18c0f0aedb4287af7817833a7ba))
* **ddc:** report write failures and refresh monitor values ([0b91ebb](https://github.com/halifox/monitor_toolbox/commit/0b91ebbf22726ac268eb1cca9971f83d8ae26028))
* **ddc:** serialize monitor requests and defer feature probes ([18f18fb](https://github.com/halifox/monitor_toolbox/commit/18f18fb6a2b25f74e339a6d2a47b80d5cf0d3a45))
* migrate to standalone Material UI APIs ([42b9455](https://github.com/halifox/monitor_toolbox/commit/42b94558623d906225d0d5cf3a7f2d671e8846af))
* show an empty state when no compatible monitors are found ([ca302c9](https://github.com/halifox/monitor_toolbox/commit/ca302c96ee35ff1fb5283bafa1f4f5c98aad8a8a))
* **ui:** close default control editor layout ([81c4892](https://github.com/halifox/monitor_toolbox/commit/81c489221f619fafd6b5f1274440500cbe6295a0))
* **ui:** fit control labels and navigation at 320 logical pixels ([92fea49](https://github.com/halifox/monitor_toolbox/commit/92fea4944493df2676d12bde1bf6039a468304b3))
* **ui:** keep monitor controls usable in narrow detail panes ([c77103d](https://github.com/halifox/monitor_toolbox/commit/c77103d4e891dcef5f638cb01a0839601ae932f5))
* **ui:** label cached input state and verify logical and physical targets ([83b1eaa](https://github.com/halifox/monitor_toolbox/commit/83b1eaafedefbc53700cc2a5dd5b70f296270424))
* **ui:** preserve advanced field structure ([fdff075](https://github.com/halifox/monitor_toolbox/commit/fdff07502c9cc4f01da4e9c9cccfedab5edb283e))
* **ui:** remove letter prefixes from probe and force mode labels ([6a6f809](https://github.com/halifox/monitor_toolbox/commit/6a6f8095205a1edbf3f772da7b705df96243b93e))
* **ui:** restore control editor closure ([15cfdc6](https://github.com/halifox/monitor_toolbox/commit/15cfdc6e8395de5da45b1a469c8f0b576b898a3d))
* **ui:** submit the latest expressive slider draft once on pointer release ([f9266f3](https://github.com/halifox/monitor_toolbox/commit/f9266f32f398c2a2de99adcc60034de2d204274c))
* **windows:** align installer filename with the application name ([aa7ee54](https://github.com/halifox/monitor_toolbox/commit/aa7ee54e57a6d9d9ec70a180d354b38fb8351d99))
* **windows:** complete SetupAPI interface lookup before reading full EDID data ([c746601](https://github.com/halifox/monitor_toolbox/commit/c746601de10facd131595c6d3add77c2f8a95233))
* **windows:** distinguish the active display mode from raw DDC timing reports ([ce330b5](https://github.com/halifox/monitor_toolbox/commit/ce330b561c9734b5b73fa936b64155e7dc9cee8e))
* **windows:** release physical monitor handles on provider disposal ([34ecbcb](https://github.com/halifox/monitor_toolbox/commit/34ecbcb457dfb375302e5e11abe9874baaacc836))
* **windows:** resolve EDID through the monitor device interface ([824fc83](https://github.com/halifox/monitor_toolbox/commit/824fc83ed0cd530091ccb4fdd94fedd5fee11ef0))
* **windows:** updated application name and version references ([18931a3](https://github.com/halifox/monitor_toolbox/commit/18931a32d4d7e9558bb48aba26724de399f9d3df))
