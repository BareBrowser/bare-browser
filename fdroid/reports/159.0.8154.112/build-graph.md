## Flagged files and the chrome_public_apk build graph

169 scandelete rules cover 66110 flagged files that the build does not read.

| category | read by build | size | not read | size |
|---|---:|---:|---:|---:|
| test | 0 | 0 B | 62607 | 951.3 MB |
| other | 10 | 38.7 MB | 3503 | 9.9 GB |
| toolchain | 50 | 1.1 GB | 4564 | 5.1 GB |
| java | 179 | 57.0 MB | 182 | 122.1 MB |
| nonfree | 1 | 10.4 KB | 122 | 3.6 MB |

### Test/other files the build reads (need a decision)

| directory | count | size | kinds |
|---|---:|---:|---|
| `components/language` | 3 | 18.0 KB | binary 3 |
| `base/android` | 2 | 19.9 KB | DexClassLoader 2 |
| `(top level)` | 1 | 452 B | dependency file without lock 1 |
| `third_party/devtools-frontend/src` | 1 | 15.2 MB | binary 1 |
| `third_party/gperf/cipd` | 1 | 481.5 KB | binary 1 |
| `third_party/rust/chromium_crates_io` | 1 | 1.0 KB | binary 1 |
| `third_party/typescript/linux-amd64` | 1 | 23.0 MB | binary 1 |
